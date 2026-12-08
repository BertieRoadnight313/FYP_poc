# ==============================================================================
# File: R_Scripts/generate_charts.R
# Project: Multimodal Financial Analytics (WIP Proof-of-Concept)
# Purpose: Generate presentation-ready EDA visualizations from processed
#          market features and save high-resolution PNGs to outputs/charts/.
# Note: Developed with AI assistance for academic proof-of-concept guidance.
# ==============================================================================

suppressPackageStartupMessages({
  library(tidyverse)
  library(lubridate)
})

# Shared clean presentation theme for WIP slides
theme_wip_slide <- function(base_size = 12) {
  ggplot2::theme_minimal(base_size = base_size) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", size = rel(1.25), margin = ggplot2::margin(b = 4)),
      plot.subtitle = ggplot2::element_text(color = "grey35", size = rel(0.95), margin = ggplot2::margin(b = 10)),
      plot.caption = ggplot2::element_text(color = "grey45", size = rel(0.8), hjust = 0, margin = ggplot2::margin(t = 10)),
      strip.text = ggplot2::element_text(face = "bold", size = rel(1.05)),
      panel.grid.minor = ggplot2::element_blank(),
      legend.position = "top",
      legend.title = ggplot2::element_text(face = "bold")
    )
}

load_processed_panel <- function(path = file.path("data", "processed", "market_features.csv")) {
  if (!file.exists(path)) {
    stop(paste0("Processed dataset not found: ", path, ". Run Step 2 first."), call. = FALSE)
  }
  
  readr::read_csv(path, show_col_types = FALSE) %>%
    mutate(
      Date = lubridate::as_date(Date),
      Ticker = factor(Ticker, levels = c("AAPL", "NVDA"))
    ) %>%
    arrange(Ticker, Date)
}

# 1. Closing Price + 20-day & 50-day SMA
plot_price_sma <- function(df) {
  price_long <- df %>%
    select(Date, Ticker, Close, sma_20, sma_50) %>%
    pivot_longer(
      cols = c(Close, sma_20, sma_50),
      names_to = "Series",
      values_to = "Price"
    ) %>%
    filter(!is.na(Price)) %>%
    mutate(
      Series = recode(
        Series,
        "Close" = "Close Price",
        "sma_20" = "20-Day SMA",
        "sma_50" = "50-Day SMA"
      ),
      Series = factor(Series, levels = c("Close Price", "20-Day SMA", "50-Day SMA"))
    )
  
  ggplot(price_long, aes(x = Date, y = Price, color = Series, linewidth = Series)) +
    geom_line(alpha = 0.9) +
    facet_wrap(~Ticker, scales = "free_y", ncol = 1) +
    scale_color_manual(values = c(
      "Close Price" = "#1B263B",
      "20-Day SMA" = "#0077B6",
      "50-Day SMA" = "#E07A5F"
    )) +
    scale_linewidth_manual(values = c(
      "Close Price" = 0.7,
      "20-Day SMA" = 0.85,
      "50-Day SMA" = 0.95
    )) +
    scale_y_continuous(labels = scales::dollar_format()) +
    labs(
      title = "Closing Price vs. 20-Day and 50-Day Moving Averages",
      subtitle = "Trend structure and short- vs. medium-term momentum across benchmark equities",
      x = NULL,
      y = "Price (USD)",
      color = NULL,
      linewidth = NULL,
      caption = "Source: yfinance daily OHLCV via Step 2 preprocessing pipeline."
    ) +
    theme_wip_slide()
}

# 2. 14-Day RSI with Overbought (70) and Oversold (30) Thresholds
plot_rsi <- function(df) {
  rsi_df <- df %>% filter(!is.na(rsi_14))
  
  ggplot(rsi_df, aes(x = Date, y = rsi_14, color = Ticker)) +
    geom_hline(yintercept = 70, linetype = "dashed", color = "#C1121F", linewidth = 0.7) +
    geom_hline(yintercept = 30, linetype = "dashed", color = "#2A9D8F", linewidth = 0.7) +
    annotate("text", x = min(rsi_df$Date), y = 72.5, label = "Overbought (70)", hjust = 0, size = 3.2, color = "#C1121F") +
    annotate("text", x = min(rsi_df$Date), y = 25.5, label = "Oversold (30)", hjust = 0, size = 3.2, color = "#2A9D8F") +
    geom_line(linewidth = 0.7, alpha = 0.9) +
    facet_wrap(~Ticker, ncol = 1) +
    scale_color_manual(values = c("AAPL" = "#0077B6", "NVDA" = "#E07A5F")) +
    scale_y_continuous(limits = c(0, 100), breaks = seq(0, 100, by = 20)) +
    labs(
      title = "14-Day Relative Strength Index (RSI)",
      subtitle = "Momentum oscillator with standard 70 (overbought) and 30 (oversold) regime thresholds",
      x = NULL,
      y = "RSI (0–100)",
      caption = "Source: yfinance daily close prices; RSI computed with 14-period lookback."
    ) +
    theme_wip_slide() +
    theme(legend.position = "none")
}

# 3. Distribution of Daily Returns (Volatility Comparison)
plot_returns_dist <- function(df) {
  ret_df <- df %>% filter(!is.na(daily_return_pct))
  
  # Compute per-ticker mean and standard deviation for slide talking points
  vol_stats <- ret_df %>%
    group_by(Ticker) %>%
    summarise(
      mean_ret = mean(daily_return_pct),
      sd_ret = sd(daily_return_pct),
      .groups = "drop"
    )
  
  ggplot(ret_df, aes(x = daily_return_pct, fill = Ticker, color = Ticker)) +
    geom_histogram(aes(y = after_stat(density)), bins = 55, alpha = 0.35, position = "identity") +
    geom_density(linewidth = 1.0, fill = NA) +
    geom_vline(xintercept = 0, linetype = "dotted", color = "grey30", linewidth = 0.7) +
    facet_wrap(~Ticker, ncol = 1) +
    scale_fill_manual(values = c("AAPL" = "#0077B6", "NVDA" = "#E07A5F")) +
    scale_color_manual(values = c("AAPL" = "#0077B6", "NVDA" = "#E07A5F")) +
    scale_x_continuous(labels = function(x) paste0(x, "%")) +
    labs(
      title = "Daily Return Distribution & Volatility Profile",
      subtitle = "Histogram density and kernel curve showing return dispersion and tail behavior",
      x = "Daily Percentage Return (%)",
      y = "Density",
      caption = sprintf(
        "Daily return std dev (volatility): %s = %.2f%% | %s = %.2f%%",
        vol_stats$Ticker[1], vol_stats$sd_ret[1],
        vol_stats$Ticker[2], vol_stats$sd_ret[2]
      )
    ) +
    theme_wip_slide() +
    theme(legend.position = "none")
}

# 4. Binary Target Class Balance (Up vs. Down Days)
plot_target_balance <- function(df) {
  target_df <- df %>%
    filter(!is.na(Target)) %>%
    mutate(
      Direction = factor(
        if_else(Target == 1L, "Up (Next Close > Today)", "Down / Flat (Next Close <= Today)"),
        levels = c("Down / Flat (Next Close <= Today)", "Up (Next Close > Today)")
      )
    ) %>%
    count(Ticker, Direction, name = "Days") %>%
    group_by(Ticker) %>%
    mutate(
      Pct = Days / sum(Days) * 100,
      Label = sprintf("%d (%.1f%%)", Days, Pct)
    ) %>%
    ungroup()
  
  ggplot(target_df, aes(x = Direction, y = Days, fill = Direction)) +
    geom_col(width = 0.58, alpha = 0.9) +
    geom_text(aes(label = Label), vjust = -0.4, size = 3.5, fontface = "bold") +
    facet_wrap(~Ticker) +
    scale_fill_manual(values = c(
      "Down / Flat (Next Close <= Today)" = "#8D99AE",
      "Up (Next Close > Today)" = "#2A9D8F"
    )) +
    scale_y_continuous(expand = expansion(mult = c(0, 0.15))) +
    labs(
      title = "Binary Target Class Balance: Next-Day Price Direction",
      subtitle = "Checking baseline class proportions before training directional ML classifiers",
      x = NULL,
      y = "Number of Trading Days",
      caption = "Target = 1 if next trading day's Close > current Close, else 0 (excludes final day)."
    ) +
    theme_wip_slide() +
    theme(
      legend.position = "none",
      axis.text.x = element_text(size = 9.5)
    )
}

main <- function() {
  out_dir <- file.path("outputs", "charts")
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  
  panel_df <- load_processed_panel()
  
  charts <- list(
    "01_price_sma_overlay.png" = list(plot = plot_price_sma(panel_df), w = 9, h = 6.5),
    "02_rsi_14_momentum.png" = list(plot = plot_rsi(panel_df), w = 9, h = 6),
    "03_daily_returns_volatility.png" = list(plot = plot_returns_dist(panel_df), w = 9, h = 6),
    "04_target_class_balance.png" = list(plot = plot_target_balance(panel_df), w = 8.5, h = 5.2)
  )
  
  for (fname in names(charts)) {
    spec <- charts[[fname]]
    out_path <- file.path(out_dir, fname)
    ggplot2::ggsave(
      filename = out_path,
      plot = spec$plot,
      width = spec$w,
      height = spec$h,
      dpi = 300,
      bg = "white"
    )
    message(sprintf("[SAVED] %s", out_path))
  }
}

main()