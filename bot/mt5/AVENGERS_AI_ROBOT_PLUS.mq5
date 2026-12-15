//+------------------------------------------------------------------+
//| AVENGERS AI ROBOT+ - MT5 multi-symbol scanner foundation         |
//| Scanner only: this starter does NOT place or modify orders.       |
//+------------------------------------------------------------------+
#property strict
#property version "0.1.0"
#property description "Multi-broker MT5 symbol scanner; demo-first, no execution."

input bool InpScanMarketWatch = true;
input int InpTimerSeconds = 10;
input int InpMaxSymbolsPerPass = 500;

int OnInit()
{
   EventSetTimer(MathMax(1, InpTimerSeconds));
   Print("AVENGERS AI ROBOT+ scanner started. Account currency: ",
         AccountInfoString(ACCOUNT_CURRENCY), " | Broker: ",
         AccountInfoString(ACCOUNT_SERVER));
   ScanSymbols();
   return INIT_SUCCEEDED;
}
void OnDeinit(const int reason) { EventKillTimer(); }
void OnTick() { /* Keep tick handler lightweight. */ }
void OnTimer() { ScanSymbols(); }

void ScanSymbols()
{
   int total = InpScanMarketWatch ? SymbolsTotal(true) : SymbolsTotal(false);
   int limit = (int)MathMin(total, InpMaxSymbolsPerPass);
   Print("Scanning ", limit, " of ", total, " terminal symbols.");
   for(int i=0; i<limit; i++)
   {
      string symbol = SymbolName(i, InpScanMarketWatch);
      if(symbol == "") continue;
      long mode=0, digits=0;
      double point=0, tick_size=0, tick_value=0, vmin=0, vstep=0, vmax=0, bid=0, ask=0;
      bool ok = SymbolInfoInteger(symbol,SYMBOL_TRADE_MODE,mode)
         && SymbolInfoInteger(symbol,SYMBOL_DIGITS,digits)
         && SymbolInfoDouble(symbol,SYMBOL_POINT,point)
         && SymbolInfoDouble(symbol,SYMBOL_TRADE_TICK_SIZE,tick_size)
         && SymbolInfoDouble(symbol,SYMBOL_TRADE_TICK_VALUE,tick_value)
         && SymbolInfoDouble(symbol,SYMBOL_VOLUME_MIN,vmin)
         && SymbolInfoDouble(symbol,SYMBOL_VOLUME_STEP,vstep)
         && SymbolInfoDouble(symbol,SYMBOL_VOLUME_MAX,vmax)
         && SymbolInfoDouble(symbol,SYMBOL_BID,bid)
         && SymbolInfoDouble(symbol,SYMBOL_ASK,ask);
      if(!ok) { Print("SKIP: metadata unavailable for ",symbol); continue; }
      double spread_pts = point>0 ? (ask-bid)/point : 0;
      PrintFormat("SYMBOL=%s mode=%d digits=%d spread_pts=%.1f tick_size=%.8f "
                  "tick_value=%.5f min_lot=%.4f lot_step=%.4f max_lot=%.4f "
                  "account_ccy=%s", symbol,(int)mode,(int)digits,spread_pts,
                  tick_size,tick_value,vmin,vstep,vmax,
                  AccountInfoString(ACCOUNT_CURRENCY));
   }
   Print("Scan complete. No orders were sent.");
}
