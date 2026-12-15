# AVENGERS AI ROBOT+

A multi-broker, multi-symbol MT5 trading project. The first trading profile targets **Weltrade Pro**. The current EA is a demo-only automatic-trading baseline, not a production-validated system.

## Current MT5 EA
File: `bot/mt5/AVENGERS_AI_ROBOT_PLUS.mq5`

The EA currently:
- Scans symbols visible in MT5 Market Watch.
- Uses a closed-candle M5 EMA 20/50 pullback with RSI confirmation.
- Uses ATR-based stop-loss and a configurable reward/risk target.
- Sizes positions using `OrderCalcProfit`, so risk is calculated in the connected account's deposit currency (USD, ZAR, cents or other currencies supported by the broker).
- Checks spread relative to ATR, broker minimum lot/step, stop distance and free margin.
- Limits concurrent positions and prevents duplicate positions per symbol/magic number.
- Uses a session peak-equity emergency halt for new entries.
- Does not use martingale, grid recovery or loss-chasing.

**Demo-only is ON by default.** If MT5 does not identify the connected account as DEMO, the EA will not open new positions. It attaches stop-loss and take-profit to every entry. Existing positions retain broker-side SL/TP if the EA stops.

## Important current limitations
- This is a first executable strategy baseline, not a proven profitable robot or a guarantee of market direction.
- The session drawdown guard tracks peak equity since the EA started; restarting the EA resets that in-memory peak.
- Strategy validation, broker-specific spread tuning, news/session filters, slippage testing, SyntX-specific strategy research, and full trade-management logic remain to be implemented.
- The current signal is generic and must not be assumed suitable for every instrument. Test a small selected Market Watch set first, then expand.
- The EA has not been compiled in MetaEditor in this development environment. Compile it in your MT5 MetaEditor and inspect the compiler output before running it.
- Live trading must remain disabled until extensive demo forward-testing and independent review are complete.

## Run the backend locally (Windows PowerShell)
```powershell
cd bot/backend
py -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn app.main:app --host 127.0.0.1 --port 8000 --reload
```
Open `http://127.0.0.1:8000/health`.

Run backend tests:
```powershell
$env:PYTHONPATH = "."
pytest
```

## Install EA in MT5
1. Open MT5 and choose **File → Open Data Folder**.
2. Open `MQL5\Experts\` and create a folder named `AVENGERS AI ROBOT PLUS`.
3. Copy `bot/mt5/AVENGERS_AI_ROBOT_PLUS.mq5` into that folder.
4. Open MetaEditor, open the file, and press F7 to compile.
5. Log in to a **Weltrade Pro demo account** first.
6. Attach the EA to one chart. Enable Algo Trading only after checking the inputs and compiler output.
7. Start with a small Market Watch list and watch the Experts and Journal tabs.

Default risk is 0.25% per trade and max concurrent positions is 2. If the broker's minimum volume exceeds the calculated risk budget, the EA skips the trade. Do not increase risk to force trades on a small balance.

## Broker and platform compatibility
This first adapter is for MetaTrader 5. It reads the connected account currency and symbol contract properties at runtime. It is designed to be adapted to other MT5 brokers, but broker execution rules and symbol specifications must be tested separately. MT4, cTrader and proprietary APIs require separate integrations.

Weltrade SyntX must have its own strategy and validation profile. Do not attach the Pro Forex/CFD strategy to synthetic instruments without separate testing.

## Render
The included `render.yaml` is for the analysis API, not the MT5 trading terminal. Keep MT5 running on a Windows PC or Windows VPS. Do not put a synchronous cloud request on every price tick.

## Secrets
Never commit broker passwords, investor passwords, API keys, or account credentials. Log in to the broker directly in MT5 and keep service secrets in hosting environment variables.
