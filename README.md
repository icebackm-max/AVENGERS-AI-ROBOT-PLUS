# AVENGERS AI ROBOT+

A multi-symbol MetaTrader 5 Expert Advisor project. The EA is designed to read the connected broker's symbol specifications and account currency at runtime. Compatibility is limited to MT5 brokers and symbols whose data and trading permissions are provided by the broker.

## Current EA release

Source: `bot/mt5/AVENGERS_AI_ROBOT_PLUS.mq5`  
Version: `2.100` (reviewed source; MetaEditor compilation and Strategy Tester validation are still required).

### Signal logic
- Evaluates completed M5 candles; no intrabar/random tick entries.
- Requires M15 EMA 20/50 alignment for higher-timeframe direction.
- Requires M5 EMA 20/50 alignment and a pullback/reclaim condition.
- Requires RSI confirmation.
- Uses ADX strength plus +DI/-DI direction confirmation.
- Uses ATR for stop distance and a spread-to-ATR filter.
- Scans symbols published by the connected MT5 broker (broker naming, data availability and trade permissions still apply).
- Checks symbol trade mode, account/terminal/EA permissions, volume minimum/step/maximum, stop distance, free margin and trade-server result codes.
- Uses tick-size-aware price rounding and account-currency-aware `OrderCalcProfit` risk sizing.
- Does not use martingale, grid recovery, averaging down or loss-chasing.

### Risk settings and limitations
- Default risk is 0.25% of equity per trade; max concurrent positions is 2.
- The session/daily drawdown shutdown was removed as requested. This means the EA can continue opening trades after losses while its other entry conditions remain true. Stop-losses and per-trade sizing remain, but they do not guarantee the planned loss amount during gaps, slippage, execution failures or market closure.
- No strategy can know future direction with certainty or guarantee profit. The indicator conditions are evidence filters, not a prediction guarantee or trained AI model.
- The same generic technical strategy is not automatically validated for every asset class. Synthetic indices, crypto, shares, metals and unusual CFDs require separate parameter and out-of-sample testing.
- The EA scans all symbols listed by the connected MT5 broker, but unavailable history, disabled symbols, unsupported contract specifications or missing quotes can cause symbols to be skipped.
- MT5 only. MT4, cTrader and proprietary broker platforms require separate adapters.
- This repository source has not been compiled by MetaEditor in this environment. The latest MQL5 changes require local compilation and Strategy Tester validation before any live use.

## Install and compile
1. Open MT5 → File → Open Data Folder.
2. Open `MQL5/Experts` and copy `AVENGERS_AI_ROBOT_PLUS.mq5` there.
3. Open MetaEditor, open the file, and press F7.
4. Resolve every compiler error and review every warning before attaching it.
5. Run Strategy Tester using real ticks where available, realistic spreads/commissions/swaps and multiple market regimes.
6. Forward-test on demo before deciding whether to enable live trading.

## Backend API
The Python FastAPI service is a research scoring API only. Its score is not a win probability and is not connected to the EA's order execution. Run locally from `bot/backend`:
```powershell
py -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn app.main:app --host 127.0.0.1 --port 8000
```
Tests:
```powershell
$env:PYTHONPATH = "."
pytest -q
```

## Render
The Render static site hosts the MQ5 download page. The MT5 EA itself runs inside an MT5 terminal on a Windows PC or Windows VPS; it does not run on Render. The optional Python API is separate from order execution.

## Security
Never commit broker passwords, investor passwords, API keys or account credentials. Sign in to your broker directly inside MT5.
