install.packages(c("tidyverse", "TTR", "lubridate"))

# ==============================================================================
# File: scripts/preprocess_eda.R
# Project: Multimodal Financial Analytics (WIP Proof-of-Concept)
# Purpose: Load raw yfinance CSVs, audit data quality, compute technical
#          indicators and binary directional target, and save processed data.
# Note: Developed with AI assistance for academic proof-of-concept guidance.
# ==============================================================================

suppressPackageStartupMessages({
  library(tidyverse)
  library(TTR)
  library(lubridate)
})

# ------------------------------------------------------------------------------
# 1. Helper Function: Load & Audit a Single Raw Ticker CSV
# ------------------------------------------------------------------------------
load_and_audit_ticker <- function(file_path, expected_ticker = NULL) {
  if (!file.exists(file_path)) {
    stop(paste0("Raw data file not found: ", file_path), call. = FALSE)
  }
  
  raw_df <- readr::read_csv(file_path, show_col_types = FALSE)
  
  # Ensure Ticker column exists even if a single-ticker CSV omitted it
  if (!"Ticker" %in% names(raw_df)) {
    if (is.null(expected_ticker)) {
      stop("Missing 'Ticker' column and no expected_ticker provided.", call. = FALSE)
    }
    raw_df$Ticker <- expected_ticker
  }
  
  # Audit missing values and duplicate dates before cleaning
  na_counts <- colSums(is.na(raw_df))
  dup_dates <- sum(duplicated(raw_df$Date))
  
  message(sprintf(
    "[AUDIT] %s | Rows: %d | Dup Dates: %d | Total NAs: %d",
    basename(file_path), nrow(raw_df), dup_dates, sum(na_counts)
  ))
  
  cleaned_df <- raw_df %>%
    mutate(
      Date = lubridate::as_date(Date),
      Ticker = as.character(Ticker),
      across(c(Open, High, Low, Close), as.numeric),
      Volume = as.numeric(Volume)
    ) %>%
    filter(!is.na(Date), !is.na(Close)) %>%
    distinct(Date, Ticker, .keep_all = TRUE) %>%
    arrange(Date)
  
  return(cleaned_df)
}

# ------------------------------------------------------------------------------
# 2. Helper Function: Engineer Technical Indicators & ML Target per Ticker
# ------------------------------------------------------------------------------
engineer_features <- function(df) {
  # Defensive check: ensure chronological order before lag/lead/rolling ops
  df <- df %>% arrange(Date)
  
  # Compute MACD components cleanly (returns matrix with 'macd' and 'signal')
  macd_mat <- TTR::MACD(df$Close, nFast = 12, nSlow = 26, nSig = 9, maType = "EMA")
  macd_line <- as.numeric(macd_mat[, "macd"])
  macd_signal <- as.numeric(macd_mat[, "signal"])
  
  df_feat <- df %>%
    mutate(
      # Daily percentage return: (Close_t - Close_{t-1}) / Close_{t-1}
      daily_return_pct = (Close / dplyr::lag(Close) - 1) * 100,
      
      # Simple Moving Averages (20-day and 50-day)
      sma_20 = TTR::SMA(Close, n = 20),
      sma_50 = TTR::SMA(Close, n = 50),
      
      # Relative Strength Index (14-day)
      rsi_14 = TTR::RSI(Close, n = 14),
      
      # MACD Line, Signal Line, and Histogram
      macd_line = macd_line,
      macd_signal = macd_signal,
      macd_hist = macd_line - macd_signal,
      
      # Next-day close and binary directional target:
      # 1 if Next-Day Close > Today's Close, else 0 (NA on final row)
      next_close = dplyr::lead(Close, n = 1),
      Target = dplyr::if_else(
        is.na(next_close),
        NA_integer_,
        dplyr::if_else(next_close > Close, 1L, 0L)
      )
    )
  
  return(df_feat)
}

# ------------------------------------------------------------------------------
# 3. Main Pipeline Execution
# ------------------------------------------------------------------------------
main <- function() {
  raw_dir <- file.path("data", "raw")
  processed_dir <- file.path("data", "processed")
  dir.create(processed_dir, recursive = TRUE, showWarnings = FALSE)
  
  tickers <- c("AAPL", "NVDA")
  processed_list <- list()
  
  for (tkr in tickers) {
    raw_file <- file.path(raw_dir, paste0(tolower(tkr), "_daily_raw.csv"))
    audited <- load_and_audit_ticker(raw_file, expected_ticker = tkr)
    featured <- engineer_features(audited)
    
    # Save individual processed ticker dataset for convenience
    out_ticker_path <- file.path(processed_dir, paste0(tolower(tkr), "_processed.csv"))
    readr::write_csv(featured, out_ticker_path)
    
    # Summarize indicator warm-up NAs (e.g., first 49 rows for 50-day SMA)
    message(sprintf(
      "[OK] %s processed -> %s | Non-NA SMA_50: %d | Non-NA Target rows: %d",
      tkr,
      out_ticker_path,
      sum(!is.na(featured$sma_50)),
      sum(!is.na(featured$Target))
    ))
    
    processed_list[[tkr]] <- featured
  }
  
  # Combine into a single tidy panel dataset for multi-ticker EDA & modeling
  combined_df <- dplyr::bind_rows(processed_list) %>%
    arrange(Ticker, Date)
  
  combined_path <- file.path(processed_dir, "market_features.csv")
  readr::write_csv(combined_df, combined_path)
  message(sprintf("[DONE] Saved combined panel dataset (%d rows) -> %s", nrow(combined_df), combined_path))
}

main() 
