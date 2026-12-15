//+------------------------------------------------------------------+
//| AVENGERS AI ROBOT+ - Multi-broker MT5 Expert Advisor              |
//| Multi-symbol trend-confirmed EMA + RSI + ADX + ATR strategy.     |
//| Broker-permission based. No martingale or loss-recovery grid.    |
//+------------------------------------------------------------------+
#property strict
#property version   "2.300"
#property description "Multi-broker multi-symbol MT5 EA with trend filters and account-currency-aware risk sizing."

#include <Trade/Trade.mqh>

CTrade trade;

input bool            InpEnableNewTrades       = true;
input ENUM_TIMEFRAMES InpSignalTimeframe       = PERIOD_M1;
input ENUM_TIMEFRAMES InpTrendTimeframe        = PERIOD_M5;
input int             InpScanIntervalMilliseconds = 250;
input int             InpSymbolsPerScan        = 8; // Round-robin batch each timer tick.
input int             InpMaxSymbols            = 0; // 0 = all symbols published by broker
input ulong           InpMagicNumber           = 26121501;
input double          InpRiskPercent           = 0.25;
input double          InpMaxPortfolioRiskPercent = 1.00;
input double          InpMinFreeMarginReservePercent = 50.0;
input int             InpMaxOpenPositions      = 5;
input int             InpMaxDeviationPoints    = 20;
input int             InpFastEMA               = 20;
input int             InpSlowEMA               = 50;
input int             InpRSIPeriod             = 14;
input int             InpATRPeriod             = 14;
input int             InpADXPeriod             = 14;
input double          InpMinimumADX            = 18.0;
input double          InpATRStopMultiplier     = 1.5;
input double          InpRewardRisk            = 2.0;
input double          InpMaxSpreadToATR        = 0.15;

string   g_symbols[];
datetime g_last_bar[];
int      g_scan_index = 0;
int      g_last_scanned_count = 0;
int      g_full_scan_cycles = 0;
datetime g_last_scan_time = 0;

//+------------------------------------------------------------------+
int OnInit()
{
   if(InpRiskPercent <= 0.0 || InpRiskPercent > 1.0 ||
      InpATRStopMultiplier <= 0.0 || InpRewardRisk <= 0.0 ||
      InpMinimumADX < 0.0 || InpMinimumADX > 100.0 ||
      InpMaxSpreadToATR <= 0.0 || InpMaxOpenPositions < 1 ||
      InpMaxPortfolioRiskPercent <= 0.0 || InpMaxPortfolioRiskPercent > 5.0 ||
      InpMinFreeMarginReservePercent < 0.0 || InpMinFreeMarginReservePercent >= 100.0 ||
      InpScanIntervalMilliseconds < 100 || InpSymbolsPerScan < 1 || InpFastEMA < 2 ||
      InpSlowEMA <= InpFastEMA || InpRSIPeriod < 2 ||
      InpATRPeriod < 2 || InpADXPeriod < 2)
   {
      Print("Invalid risk/strategy inputs. Check settings.");
      return INIT_PARAMETERS_INCORRECT;
   }

   trade.SetExpertMagicNumber(InpMagicNumber);
   trade.SetDeviationInPoints(InpMaxDeviationPoints);
   EventSetMillisecondTimer((uint)MathMax(100, InpScanIntervalMilliseconds));

   Print("AVENGERS AI ROBOT+ v2.300 started. Broker=", AccountInfoString(ACCOUNT_SERVER),
         " | Account currency=", AccountInfoString(ACCOUNT_CURRENCY),
         " | Account mode=", (int)AccountInfoInteger(ACCOUNT_TRADE_MODE),
         " | Risk/trade=", DoubleToString(InpRiskPercent, 2), "%",
         " | Signal=", EnumToString(InpSignalTimeframe),
         " | Trend=", EnumToString(InpTrendTimeframe),
         " | Scan=", InpScanIntervalMilliseconds, "ms");

   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   EventKillTimer();
   Comment("");
   Print("AVENGERS AI ROBOT+ stopped. Reason=", reason);
}

void OnTick()
{
   // Intentionally light. Scanning is timer-driven; SL/TP are held at broker.
}

void OnTimer()
{
   ScanAndTradeBatch();
}

//+------------------------------------------------------------------+
bool TradingEnvironmentAllowed()
{
   if(!TerminalInfoInteger(TERMINAL_CONNECTED)) return false;
   if(!TerminalInfoInteger(TERMINAL_TRADE_ALLOWED)) return false;
   if(!MQLInfoInteger(MQL_TRADE_ALLOWED)) return false;
   if(!AccountInfoInteger(ACCOUNT_TRADE_ALLOWED)) return false;
   if(!AccountInfoInteger(ACCOUNT_TRADE_EXPERT)) return false;

   return true;
}

int FindSymbolSlot(const string symbol)
{
   for(int i=0; i<ArraySize(g_symbols); i++)
      if(g_symbols[i] == symbol) return i;

   int n = ArraySize(g_symbols);
   if(ArrayResize(g_symbols, n+1) != n+1) return -1;
   if(ArrayResize(g_last_bar, n+1) != n+1) return -1;
   g_symbols[n] = symbol;
   g_last_bar[n] = 0;
   return n;
}

int CountOurPositions()
{
   int count = 0;
   for(int i=PositionsTotal()-1; i>=0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0) continue;
      if((ulong)PositionGetInteger(POSITION_MAGIC) == InpMagicNumber)
         count++;
   }
   return count;
}

bool HasOurPositionOnSymbol(const string symbol)
{
   for(int i=PositionsTotal()-1; i>=0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0) continue;
      if(PositionGetString(POSITION_SYMBOL) == symbol &&
         (ulong)PositionGetInteger(POSITION_MAGIC) == InpMagicNumber)
         return true;
   }
   return false;
}

int VolumeDigits(const double step)
{
   for(int d=0; d<=8; d++)
      if(MathAbs(step - NormalizeDouble(step, d)) < 0.000000001) return d;
   return 2;
}

double NormalizePriceToTick(const string symbol, const double price, const bool round_up)
{
   double tick_size = 0.0;
   long digits = 0;
   if(!SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_SIZE, tick_size) || tick_size <= 0.0)
      tick_size = SymbolInfoDouble(symbol, SYMBOL_POINT);
   if(tick_size <= 0.0) return price;
   SymbolInfoInteger(symbol, SYMBOL_DIGITS, digits);
   double units = price / tick_size;
   double rounded = round_up ? MathCeil(units - 1e-9) : MathFloor(units + 1e-9);
   return NormalizeDouble(rounded * tick_size, (int)digits);
}

double CurrentPortfolioRiskMoney()
{
   double total_risk = 0.0;
   for(int i=PositionsTotal()-1; i>=0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0) continue;
      if((ulong)PositionGetInteger(POSITION_MAGIC) != InpMagicNumber) continue;
      string symbol = PositionGetString(POSITION_SYMBOL);
      double volume = PositionGetDouble(POSITION_VOLUME);
      double open_price = PositionGetDouble(POSITION_PRICE_OPEN);
      double sl = PositionGetDouble(POSITION_SL);
      if(sl <= 0.0) return -1.0;
      ENUM_POSITION_TYPE ptype = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
      ENUM_ORDER_TYPE position_type = (ptype == POSITION_TYPE_BUY) ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
      double result = 0.0;
      if(!OrderCalcProfit(position_type, symbol, volume, open_price, sl, result)) return -1.0;
      if(result < 0.0) total_risk += MathAbs(result);
   }
   return total_risk;
}

double CalculateVolume(const string symbol, ENUM_ORDER_TYPE order_type,
                       const double entry, const double stop_loss)
{
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   double current_risk = CurrentPortfolioRiskMoney();
   if(equity <= 0.0 || current_risk < 0.0) return 0.0;
   double per_trade_budget = equity * InpRiskPercent / 100.0;
   double portfolio_budget = equity * InpMaxPortfolioRiskPercent / 100.0 - current_risk;
   double risk_money = MathMin(per_trade_budget, portfolio_budget);
   if(risk_money <= 0.0) return 0.0;

   double one_lot_result = 0.0;
   if(!OrderCalcProfit(order_type, symbol, 1.0, entry, stop_loss, one_lot_result))
   {
      Print("SKIP ", symbol, ": OrderCalcProfit failed. Error=", GetLastError());
      return 0.0;
   }

   double loss_per_lot = MathAbs(one_lot_result);
   if(loss_per_lot <= 0.0) return 0.0;

   double min_vol=0.0, max_vol=0.0, step=0.0;
   if(!SymbolInfoDouble(symbol, SYMBOL_VOLUME_MIN, min_vol) ||
      !SymbolInfoDouble(symbol, SYMBOL_VOLUME_MAX, max_vol) ||
      !SymbolInfoDouble(symbol, SYMBOL_VOLUME_STEP, step) || step <= 0.0)
      return 0.0;

   double raw = risk_money / loss_per_lot;
   double volume = MathFloor(raw / step + 1e-9) * step;
   volume = NormalizeDouble(volume, VolumeDigits(step));

   if(volume < min_vol)
   {
      Print("SKIP ", symbol, ": broker minimum lot ", DoubleToString(min_vol, 4),
            " exceeds risk budget. Calculated size=", DoubleToString(raw, 6),
            " | account currency=", AccountInfoString(ACCOUNT_CURRENCY));
      return 0.0;
   }

   volume = MathMin(volume, max_vol);
   return volume;
}

//+------------------------------------------------------------------+
bool BuildSignal(const string symbol, ENUM_ORDER_TYPE &order_type,
                 double &atr_value, bool &data_ready)
{
   data_ready = false;
   int fast_handle = iMA(symbol, InpSignalTimeframe, InpFastEMA, 0, MODE_EMA, PRICE_CLOSE);
   int slow_handle = iMA(symbol, InpSignalTimeframe, InpSlowEMA, 0, MODE_EMA, PRICE_CLOSE);
   int rsi_handle  = iRSI(symbol, InpSignalTimeframe, InpRSIPeriod, PRICE_CLOSE);
   int atr_handle  = iATR(symbol, InpSignalTimeframe, InpATRPeriod);
   int adx_handle  = iADX(symbol, InpSignalTimeframe, InpADXPeriod);
   int trend_fast_handle = iMA(symbol, InpTrendTimeframe, InpFastEMA, 0, MODE_EMA, PRICE_CLOSE);
   int trend_slow_handle = iMA(symbol, InpTrendTimeframe, InpSlowEMA, 0, MODE_EMA, PRICE_CLOSE);

   if(fast_handle == INVALID_HANDLE || slow_handle == INVALID_HANDLE ||
      rsi_handle == INVALID_HANDLE || atr_handle == INVALID_HANDLE ||
      adx_handle == INVALID_HANDLE || trend_fast_handle == INVALID_HANDLE ||
      trend_slow_handle == INVALID_HANDLE)
   {
      if(fast_handle != INVALID_HANDLE) IndicatorRelease(fast_handle);
      if(slow_handle != INVALID_HANDLE) IndicatorRelease(slow_handle);
      if(rsi_handle  != INVALID_HANDLE) IndicatorRelease(rsi_handle);
      if(atr_handle  != INVALID_HANDLE) IndicatorRelease(atr_handle);
      if(adx_handle  != INVALID_HANDLE) IndicatorRelease(adx_handle);
      if(trend_fast_handle != INVALID_HANDLE) IndicatorRelease(trend_fast_handle);
      if(trend_slow_handle != INVALID_HANDLE) IndicatorRelease(trend_slow_handle);
      return false;
   }

   double fast[3], slow[3], rsi[3], atr[3], adx[1], plus_di[1], minus_di[1];
   double trend_fast[1], trend_slow[1];
   MqlRates rates[3];

   bool copied = (CopyBuffer(fast_handle, 0, 1, 3, fast) == 3 &&
                  CopyBuffer(slow_handle, 0, 1, 3, slow) == 3 &&
                  CopyBuffer(rsi_handle,  0, 1, 3, rsi)  == 3 &&
                  CopyBuffer(atr_handle,  0, 1, 3, atr)  == 3 &&
                  CopyBuffer(adx_handle, 0, 1, 1, adx) == 1 &&
                  CopyBuffer(adx_handle, 1, 1, 1, plus_di) == 1 &&
                  CopyBuffer(adx_handle, 2, 1, 1, minus_di) == 1 &&
                  CopyBuffer(trend_fast_handle, 0, 1, 1, trend_fast) == 1 &&
                  CopyBuffer(trend_slow_handle, 0, 1, 1, trend_slow) == 1 &&
                  CopyRates(symbol, InpSignalTimeframe, 1, 3, rates) == 3);

   IndicatorRelease(fast_handle);
   IndicatorRelease(slow_handle);
   IndicatorRelease(rsi_handle);
   IndicatorRelease(atr_handle);
   IndicatorRelease(adx_handle);
   IndicatorRelease(trend_fast_handle);
   IndicatorRelease(trend_slow_handle);

   if(!copied) return false;
   data_ready = true;
   if(adx[0] < InpMinimumADX) return false;

   // CopyBuffer/CopyRates place the oldest copied bar at index 0;
   // index 2 is the latest fully closed candle (shift 1).
   int prev = 1;
   int curr = 2;
   atr_value = atr[curr];
   if(atr_value <= 0.0) return false;

   bool higher_tf_bull = (trend_fast[0] > trend_slow[0]);
   bool higher_tf_bear = (trend_fast[0] < trend_slow[0]);

   bool bullish_pullback = (higher_tf_bull && plus_di[0] > minus_di[0] &&
                            fast[curr] > slow[curr] &&
                            rates[prev].close <= fast[prev] &&
                            rates[curr].close > fast[curr] &&
                            rsi[curr] >= 52.0 && rsi[curr] <= 68.0);

   bool bearish_pullback = (higher_tf_bear && minus_di[0] > plus_di[0] &&
                            fast[curr] < slow[curr] &&
                            rates[prev].close >= fast[prev] &&
                            rates[curr].close < fast[curr] &&
                            rsi[curr] >= 32.0 && rsi[curr] <= 48.0);

   if(bullish_pullback) { order_type = ORDER_TYPE_BUY; return true; }
   if(bearish_pullback) { order_type = ORDER_TYPE_SELL; return true; }
   return false;
}

//+------------------------------------------------------------------+
void EvaluateSymbol(const string symbol)
{
   if(!SymbolSelect(symbol, true)) return;

   long trade_mode = 0;
   if(!SymbolInfoInteger(symbol, SYMBOL_TRADE_MODE, trade_mode)) return;
   if(trade_mode == SYMBOL_TRADE_MODE_DISABLED ||
      trade_mode == SYMBOL_TRADE_MODE_CLOSEONLY) return;

   int slot = FindSymbolSlot(symbol);
   if(slot < 0) return;
   datetime latest_closed_bar = iTime(symbol, InpSignalTimeframe, 1);
   if(latest_closed_bar <= 0 || latest_closed_bar == g_last_bar[slot]) return;

   ENUM_ORDER_TYPE order_type;
   double atr = 0.0;
   bool data_ready = false;
   bool has_signal = BuildSignal(symbol, order_type, atr, data_ready);
   if(!data_ready) return; // Retry next scan if broker history is still loading.
   g_last_bar[slot] = latest_closed_bar; // Evaluate each completed signal candle only once.
   if(!has_signal) return;
   if(!InpEnableNewTrades) return;
   if(!TradingEnvironmentAllowed()) return;
   if(order_type == ORDER_TYPE_BUY && trade_mode == SYMBOL_TRADE_MODE_SHORTONLY) return;
   if(order_type == ORDER_TYPE_SELL && trade_mode == SYMBOL_TRADE_MODE_LONGONLY) return;

   if(HasOurPositionOnSymbol(symbol)) return;
   if(CountOurPositions() >= InpMaxOpenPositions) return;

   MqlTick tick;
   if(!SymbolInfoTick(symbol, tick) || tick.ask <= 0.0 || tick.bid <= 0.0) return;

   double point=0.0;
   long digits=0, stops_level=0;
   if(!SymbolInfoDouble(symbol, SYMBOL_POINT, point) || point <= 0.0 ||
      !SymbolInfoInteger(symbol, SYMBOL_DIGITS, digits) ||
      !SymbolInfoInteger(symbol, SYMBOL_TRADE_STOPS_LEVEL, stops_level)) return;

   double spread = tick.ask - tick.bid;
   if(spread > atr * InpMaxSpreadToATR)
   {
      Print("SKIP ", symbol, ": spread exceeds ATR filter.");
      return;
   }

   double entry = (order_type == ORDER_TYPE_BUY) ? tick.ask : tick.bid;
   double stop_distance = MathMax(atr * InpATRStopMultiplier,
                                  (stops_level + 2) * point);
   double sl = (order_type == ORDER_TYPE_BUY) ? entry - stop_distance : entry + stop_distance;
   double tp = (order_type == ORDER_TYPE_BUY) ? entry + stop_distance * InpRewardRisk
                                              : entry - stop_distance * InpRewardRisk;
   if(order_type == ORDER_TYPE_BUY)
   {
      sl = NormalizePriceToTick(symbol, sl, false);
      tp = NormalizePriceToTick(symbol, tp, true);
   }
   else
   {
      sl = NormalizePriceToTick(symbol, sl, true);
      tp = NormalizePriceToTick(symbol, tp, false);
   }

   double volume = CalculateVolume(symbol, order_type, entry, sl);
   if(volume <= 0.0) return;

   double margin = 0.0;
   if(!OrderCalcMargin(order_type, symbol, volume, entry, margin))
   {
      Print("SKIP ", symbol, ": margin calculation failed.");
      return;
   }
   double free_margin = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
   double margin_reserve = free_margin * InpMinFreeMarginReservePercent / 100.0;
   if(margin > free_margin - margin_reserve)
   {
      Print("SKIP ", symbol, ": insufficient free margin after reserve.");
      return;
   }

   trade.SetTypeFillingBySymbol(symbol);
   bool sent = false;
   if(order_type == ORDER_TYPE_BUY)
      sent = trade.Buy(volume, symbol, 0.0, sl, tp, "AVENGERS AI ROBOT+");
   else
      sent = trade.Sell(volume, symbol, 0.0, sl, tp, "AVENGERS AI ROBOT+");

   uint retcode = trade.ResultRetcode();
   bool accepted = sent && (retcode == TRADE_RETCODE_DONE ||
                            retcode == TRADE_RETCODE_PLACED ||
                            retcode == TRADE_RETCODE_DONE_PARTIAL);
   if(!accepted)
   {
      Print("ORDER FAILED ", symbol, " bool=", sent, " retcode=", retcode,
            " | ", trade.ResultRetcodeDescription());
      return;
   }

   Print("ORDER SENT ", (order_type == ORDER_TYPE_BUY ? "BUY " : "SELL "),
         symbol, " volume=", DoubleToString(volume, 4),
         " SL=", DoubleToString(sl, (int)digits),
         " TP=", DoubleToString(tp, (int)digits),
         " account_currency=", AccountInfoString(ACCOUNT_CURRENCY),
         " | retcode=", trade.ResultRetcodeDescription());
}

//+------------------------------------------------------------------+
void ScanAndTradeBatch()
{
   int total = SymbolsTotal(false); // All symbols published by the connected broker.
   int limit = (InpMaxSymbols <= 0) ? total : (int)MathMin(total, InpMaxSymbols);
   if(limit <= 0) return;
   if(g_scan_index >= limit) g_scan_index = 0;

   int batch = (int)MathMin(InpSymbolsPerScan, limit);
   int scanned = 0;
   for(int n=0; n<batch; n++)
   {
      int index = g_scan_index;
      string symbol = SymbolName(index, false);
      g_scan_index++;
      if(g_scan_index >= limit)
      {
         g_scan_index = 0;
         g_full_scan_cycles++;
      }
      if(symbol == "") continue;
      EvaluateSymbol(symbol);
      scanned++;
   }
   g_last_scanned_count = scanned;
   g_last_scan_time = TimeCurrent();

   string status = (InpEnableNewTrades && TradingEnvironmentAllowed()) ? "TRADING PERMISSION ON" : "ANALYSIS ONLY - TRADING SWITCH/PERMISSION OFF";
   Comment("AVENGERS AI ROBOT+ v2.300\n",
           "Status: ", status, "\n",
           "Broker: ", AccountInfoString(ACCOUNT_SERVER), " | Currency: ", AccountInfoString(ACCOUNT_CURRENCY), "\n",
           "Symbols available: ", limit, " | Last batch: ", g_last_scanned_count, "\n",
           "Scan interval: ", InpScanIntervalMilliseconds, " ms | Full cycles: ", g_full_scan_cycles, "\n",
           "Signal: ", EnumToString(InpSignalTimeframe), " | Direction: ", EnumToString(InpTrendTimeframe), "\n",
           "Last scan: ", TimeToString(g_last_scan_time, TIME_SECONDS));
}
//+------------------------------------------------------------------+
