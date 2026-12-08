"""
File: scripts/fetch_data.py
Project: Multimodal Financial Analytics (WIP Proof-of-Concept)
Purpose: Fetch historical daily OHLCV data for benchmark tickers and cache locally as CSVs.
Note: Developed with AI assistance for academic proof-of-concept guidance.
"""

from pathlib import Path
import time
import pandas as pd
import yfinance as yf


def fetch_ticker_ohlcv(
    ticker: str,
    period: str = "3y",
    interval: str = "1d",
    max_retries: int = 3,
    retry_backoff_sec: float = 2.0,
) -> pd.DataFrame:
    """
    Download historical OHLCV data for a single equity ticker with basic retry logic.

    Parameters
    ----------
    ticker : str
        Equity ticker symbol (e.g., 'AAPL', 'NVDA').
    period : str
        Lookback window supported by yfinance (e.g., '2y', '3y').
    interval : str
        Sampling frequency ('1d' for daily bars).
    max_retries : int
        Number of download attempts before raising an error.
    retry_backoff_sec : float
        Base wait time between failed attempts (multiplied by attempt index).

    Returns
    -------
    pd.DataFrame
        Cleaned daily OHLCV table with a standardized 'Date' column.
    """
    last_error: Exception | None = None

    for attempt in range(1, max_retries + 1):
        try:
            # auto_adjust=False keeps raw 'Close' alongside 'Adj Close' when available
            df = yf.download(
                tickers=ticker,
                period=period,
                interval=interval,
                auto_adjust=False,
                progress=False,
            )

            if df is None or df.empty:
                raise ValueError(f"No market data returned for ticker '{ticker}'.")

            # Newer yfinance versions can return MultiIndex columns (Price, Ticker)
            if isinstance(df.columns, pd.MultiIndex):
                df.columns = df.columns.get_level_values(0)

            # Move DatetimeIndex into an explicit column for clean CSV serialization
            df = df.reset_index()

            # Normalize date column name ('Date' or 'Datetime')
            if "Datetime" in df.columns and "Date" not in df.columns:
                df = df.rename(columns={"Datetime": "Date"})

            # Keep core OHLCV columns needed for downstream technical analysis
            expected_cols = ["Date", "Open", "High", "Low", "Close", "Volume"]
            available_cols = [col for col in expected_cols if col in df.columns]
            df = df[available_cols].copy()

            # Sort chronologically and drop rows missing core price/volume values
            df["Date"] = pd.to_datetime(df["Date"]).dt.tz_localize(None)
            df = df.sort_values("Date").drop_duplicates(subset=["Date"])
            df = df.dropna(subset=["Open", "High", "Low", "Close", "Volume"])

            # Ensure Volume is stored as an integer where possible
            df["Volume"] = df["Volume"].astype("int64")

            # Add Ticker identifier for multi-asset panels
            df.insert(1, "Ticker", ticker)

            return df.reset_index(drop=True)

        except Exception as exc:
            last_error = exc
            if attempt < max_retries:
                sleep_time = retry_backoff_sec * attempt
                print(
                    f"[WARN] Attempt {attempt}/{max_retries} failed for {ticker}: {exc}. "
                    f"Retrying in {sleep_time:.1f}s..."
                )
                time.sleep(sleep_time)

    raise RuntimeError(
        f"Failed to fetch data for '{ticker}' after {max_retries} attempts."
    ) from last_error


def main() -> None:
    """Run batch ingestion for benchmark tickers and save raw CSV files."""
    tickers = ["AAPL", "NVDA"]
    period = "3y"
    polite_delay_sec = 1.5

    # Resolve paths relative to repository root (parent of 'scripts/')
    project_root = Path(__file__).resolve().parent.parent
    raw_output_dir = project_root / "data" / "raw"
    raw_output_dir.mkdir(parents=True, exist_ok=True)

    for idx, ticker in enumerate(tickers):
        print(f"[INFO] Fetching {period} daily data for {ticker}...")
        try:
            ohlcv_df = fetch_ticker_ohlcv(ticker=ticker, period=period, interval="1d")
            output_path = raw_output_dir / f"{ticker.lower()}_daily_raw.csv"
            ohlcv_df.to_csv(output_path, index=False)
            print(
                f"[OK] Saved {len(ohlcv_df)} rows ({ohlcv_df['Date'].min().date()} to "
                f"{ohlcv_df['Date'].max().date()}) -> {output_path}"
            )
        except Exception as exc:
            print(f"[ERROR] Could not process {ticker}: {exc}")

        # Polite pause between ticker calls to reduce rate-limit risk
        if idx < len(tickers) - 1:
            time.sleep(polite_delay_sec)


if __name__ == "__main__":
    main()