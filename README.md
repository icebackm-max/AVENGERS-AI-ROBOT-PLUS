# AVENGERS AI ROBOT+

A multi-broker, multi-symbol trading research platform, beginning with Weltrade MT5 Pro and a separate SyntX research profile.

## What is in this first commit
- MT5 Expert Advisor scanner: discovers symbols in the connected terminal and logs each instrument's broker-provided contract specifications.
- FastAPI backend: health endpoint and a transparent market-snapshot scoring baseline.
- Backend unit tests and GitHub Actions test workflow.
- Render deployment blueprint for the API.

## Supported connection design
The first adapter targets **MetaTrader 5**. It reads the connected broker server, account currency and available terminal symbols at runtime. It is designed to support MT5 brokers with broker-specific symbol names and contract specifications.

It does not mean every broker or platform is automatically supported. MT4, cTrader and proprietary broker APIs need separate adapters. SyntX instruments are treated as a separate synthetic-market profile; Forex assumptions must not be copied blindly.

## Currency support
No USD-only or ZAR-only account assumption is built in. The MT5 terminal supplies the account currency and symbol tick-value information. Position sizing must use those live contract specifications and the account's actual deposit currency. A trade must be skipped if the broker's minimum lot would exceed the risk budget.

## Safety and current limitations
- The EA in this initial version is **scanner-only** and sends no orders.
- Demo testing comes first.
- No martingale, grid recovery, or loss chasing.
- Future execution requires a validated stop loss, spread/slippage checks, volume-step checks, margin checks and local emergency risk controls.
- Cloud analysis must not block per-tick EA execution. The EA remains the final authority.
- The API's score is a research score, not a trained AI prediction or win probability.
- No system can guarantee profits or zero losses.

## Run the backend locally (Windows PowerShell)
```powershell
cd bot/backend
py -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn app.main:app --host 127.0.0.1 --port 8000 --reload
```
Then open `http://127.0.0.1:8000/health`.

Run tests:
```powershell
$env:PYTHONPATH = "."
pytest
```

## Install the MT5 scanner
Copy `bot/mt5/AVENGERS_AI_ROBOT_PLUS.mq5` into the MT5 data folder under `MQL5\Experts\AVENGERS AI ROBOT PLUS\`. Open it in MetaEditor, compile it, and attach it to a **demo** chart. The EA logs symbol specifications and does not trade.

## Render
The included `render.yaml` defines a small always-on web service. A sleeping free service is not suitable for time-sensitive scalping. Keep MT5 execution on a Windows machine/VPS with the terminal running; do not rely on a cloud API round trip for every tick.

## Never commit secrets
Do not put broker passwords, investor passwords, API keys, or account credentials in GitHub. Store service secrets in hosting environment variables and log into the broker directly in the MT5 terminal.
