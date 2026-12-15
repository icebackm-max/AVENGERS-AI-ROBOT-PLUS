# AVENGERS AI ROBOT+

Multi-symbol MetaTrader 5 Expert Advisor project.

## Release 2.300 — fast scalping scan
- Lightweight initialization prints the started status immediately.
- Millisecond timer default: 250 ms.
- Round-robin scan batch: 8 broker-listed symbols per timer event.
- Signal timeframe: M1; higher-timeframe direction confirmation: M5.
- Only completed M1 candles are used for entries; timer frequency does not cause repeated/random entries.
- EMA 20/50 trend alignment, RSI confirmation, ADX strength and +DI/-DI direction filter.
- ATR stop distance and spread-to-ATR entry filter.
- Broker/account permissions control whether orders can be sent.
- All symbols published by the connected MT5 terminal are scanned in batches; actual scan cycle duration depends on symbol count, history availability, terminal load and broker response.
- Account currency and contract specifications are read dynamically. Risk sizing uses OrderCalcProfit.
- No martingale, grid recovery, averaging down or loss-chasing.

## Risk and validation
- Default per-trade risk: 0.25% of equity; maximum open positions: 5 (configurable).
- Combined planned stop-loss risk for this EA is capped at 1.00% of equity by default. New positions use only the remaining portfolio risk budget.
- New entries are blocked if an existing EA position has no stop loss or its risk cannot be calculated.
- A 50% free-margin reserve is retained by default after a proposed order; broker/account limits still take precedence.
- The prior session drawdown entry shutdown is removed as requested. This permits continued entries after losses; it does not restore equity or guarantee that stop-losses execute at the planned price.
- No strategy can know future market direction with certainty or guarantee profits. The indicator logic is a rules-based filter, not a trained AI model.
- This is an MT5 EA, not a universal broker-platform bot. MT4, cTrader and proprietary platforms need separate implementations.
- Generic settings are not proven across every instrument. Synthetic indices, metals, FX, shares, crypto and CFDs require separate testing.
- The EA source must be compiled in MetaEditor (F7); this environment cannot run the MetaEditor compiler. Fix all compiler errors and warnings before live use.
- Backtest with realistic tick data, spread, commission, swaps and slippage; then forward-test on demo.

## Install
1. MT5 → File → Open Data Folder.
2. Copy the MQ5 file into MQL5/Experts.
3. Open MetaEditor and compile with F7.
4. Attach to a chart and enable Algo Trading only after validating the compiled EA.

## Render
Render hosts the website and MQ5 download only. The EA runs in a desktop MT5 terminal or a Windows VPS, not on Render.
