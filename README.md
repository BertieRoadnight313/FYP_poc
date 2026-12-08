Multimodal Financial Analytics — WIP Proof-of-Concept

Project Title: Multimodal Financial Analytics: Integrating Classical Machine Learning Time-Series Models with Large Language Model Sentiment Analysis for Stock Movement Prediction

Stage: Work in Progress (WIP) Proof-of-Concept — Market Data Ingestion & Exploratory Data Analysis (EDA)

Overview

This proof-of-concept demonstrates the foundational financial data pipeline for a final-year BSc Computing dissertation project. It focuses on reproducible market data ingestion, technical indicator feature engineering, and exploratory visual analysis across two benchmark equities (AAPL and NVDA) prior to introducing classical machine learning classifiers and LLM-based financial news sentiment features.

Repository Structure

Proof_of_Concept/
├── .gitignore
├── README.md
├── data/
│   ├── raw/                  # Cached daily OHLCV CSVs fetched via yfinance
│   └── processed/            # Cleaned datasets + engineered technical features
├── Python_Scripts/
│   └── fetch_data.py         # Historical OHLCV ingestion & local caching
├── R_Scripts/
│   ├── EDA_poc.R             # Data auditing, technical indicators & ML target creation
│   └── generate_charts_poc.R # High-resolution ggplot2 EDA charts for slides
└── outputs/
    └── charts/               # Exported 300 DPI PNG visualizations


Tech Stack & Dependencies

Python (Data Ingestion)

Python 3.10+

yfinance — historical daily OHLCV market data retrieval

pandas — tabular normalization and CSV export

Install Python dependencies:

pip install yfinance pandas


R (Preprocessing, Feature Engineering & EDA)

R 4.x

tidyverse (dplyr, ggplot2, readr, tidyr)

TTR — technical indicators (SMA, RSI, MACD)

lubridate — date parsing and time-series ordering

Install R dependencies:

install.packages(c("tidyverse", "TTR", "lubridate"))


How to Run the Pipeline

Fetch & Cache Raw Market Data (Python)

Downloads ~3 years of daily OHLCV data for AAPL and NVDA into data/raw/:

python Python_Scripts/fetch_data.py


Preprocess & Engineer Technical Features (R)

Audits missing values/duplicates, computes daily returns, 20/50-day SMAs, 14-day RSI, MACD, and a binary next-day directional target (Target), saving outputs to data/processed/:

Rscript R_Scripts/EDA_poc.R


Generate Presentation Charts (R)

Produces four 300 DPI PNG plots in outputs/charts/:

Rscript R_Scripts/generate_charts_poc.R


Generated EDA Outputs

01_price_sma_overlay.png — Closing price overlaid with 20-day and 50-day Simple Moving Averages.

02_rsi_14_momentum.png — 14-day Relative Strength Index with overbought (70) and oversold (30) thresholds.

03_daily_returns_volatility.png — Daily percentage return distribution and volatility comparison (AAPL vs. NVDA).

04_target_class_balance.png — Next-day directional Target class balance (Up vs. Down / Flat).

Planned Next Steps

Chronological train/validation/test splitting (preventing time-series lookahead leakage) for baseline ML classification models.

Financial news ingestion and FinBERT / LLM sentiment scoring aligned by trading date.

Multimodal feature fusion and comparative evaluation against price-only baselines.

AI Assistance Disclosure

Portions of the code structure, R visualization templates, and documentation in this proof-of-concept were developed with AI assistance for academic prototyping guidance.