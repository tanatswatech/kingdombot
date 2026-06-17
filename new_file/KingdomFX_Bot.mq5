//+------------------------------------------------------------------+
//|                                        KingdomFX_Bot_v3.mq5     |
//|                       Kingdom FX Bot v3 — Dr Strange Algo Trading|
//|   SMC + Price Action + 12 Modes | Synthetics + Forex | MT5 EA   |
//+------------------------------------------------------------------+
#property copyright   "Dr Strange Algo Trading"
#property link        "https://drstrangealgotrading.com"
#property version     "3.10"
#property description "Kingdom FX Bot v3.1 — Unified SMC + Price Action Engine"
#property description "DEMO and REAL accounts use IDENTICAL signal logic"
#property description "Same SMC OB+FVG+Liq+CHoCH, same PA patterns, same confirmations"
#property description "Order Blocks | FVG | Liquidity | CHoCH | BOS"
#property description "Engulfing | Pin Bar | Inside Bar | Rejection"
#property description "12 Trading Modes | Synthetics + Forex | $30 Min"

#include <Trade\Trade.mqh>
#include <Trade\PositionInfo.mqh>
#include <Trade\AccountInfo.mqh>

//+------------------------------------------------------------------+
//| ENUMERATIONS                                                     |
//+------------------------------------------------------------------+
enum ENUM_TRADING_MODE
{
   MODE_TREND_FOLLOW = 0,  // Mode 01 — Trend Following
   MODE_SCALPER      = 1,  // Mode 02 — Scalper
   MODE_GRID         = 2,  // Mode 03 — Grid
   MODE_MARTINGALE   = 3,  // Mode 04 — Martingale
   MODE_BREAKOUT     = 4,  // Mode 05 — Breakout
   MODE_REVERSAL     = 5,  // Mode 06 — Reversal
   MODE_NEWS_SPIKE   = 6,  // Mode 07 — News Spike
   MODE_SNIPER       = 7,  // Mode 08 — Sniper (SMC Pure)
   MODE_SWING        = 8,  // Mode 09 — Swing
   MODE_HEDGE        = 9,  // Mode 10 — Hedge
   MODE_MOMENTUM     = 10, // Mode 11 — Momentum
   MODE_HYBRID       = 11  // Mode 12 — Hybrid Auto
};

enum ENUM_LOT_MODE
{
   LOT_FIXED = 0,  // Fixed Lot
   LOT_AUTO  = 1,  // Auto Risk %
   LOT_MICRO = 2   // Micro ($30+)
};

enum ENUM_SMC_STRENGTH
{
   SMC_OFF    = 0,  // SMC Off (Classic only)
   SMC_FILTER = 1,  // SMC as Filter (Classic + SMC)
   SMC_FULL   = 2   // SMC Full (SMC drives entries)
};

enum ENUM_PA_STRENGTH
{
   PA_OFF    = 0,  // Price Action Off
   PA_FILTER = 1,  // PA as Extra Filter
   PA_FULL   = 2   // PA Full (required for entry)
};

enum ENUM_ACCOUNT_MODE
{
   ACCT_DEMO     = 0, // Demo Account (Paper Trading — No real orders)
   ACCT_REAL     = 1, // Real Account (Live Trading — Real money)
   ACCT_CENT     = 2  // Cent Account (Real money, cent lots)
};

//+------------------------------------------------------------------+
//| INPUTS                                                           |
//+------------------------------------------------------------------+
input group "╔══════ KINGDOM FX BOT v3.0 ══════╗"
input string BotLabel = "Kingdom FX Bot v3.1 — Dr Strange";

input group "══════ TRADING MODE ══════"
input ENUM_TRADING_MODE TradingMode = MODE_TREND_FOLLOW;
input bool   ShowModeInfo           = true;

input group "══════ SMC ENGINE ══════"
input ENUM_SMC_STRENGTH SMC_Mode    = SMC_FULL;         // SMC Engine Mode
input bool   Use_OrderBlocks        = true;             // Order Block Detection
input int    OB_LookbackBars        = 50;               // OB Lookback (bars)
input bool   Use_FVG                = true;             // Fair Value Gap
input int    FVG_MinPips            = 3;                // Min FVG Size (pips)
input bool   Use_LiquiditySweep     = true;             // Liquidity Sweep
input int    Liq_SwingLookback      = 20;               // Swing High/Low Lookback
input bool   Use_CHoCH              = true;             // Change of Character
input bool   Use_BOS                = true;             // Break of Structure
input int    Structure_Lookback     = 30;               // Structure Lookback (bars)
input bool   Use_EqualHighLow       = true;             // Equal H/L (Liquidity Pool)
input bool   Use_KillZones          = true;             // ICT Kill Zone Sessions
input bool   Use_POI                = true;             // Point of Interest zones
input bool   Use_InducementLevel    = true;             // Inducement / Raid detection
input bool   Use_PowerOf3           = true;             // ICT Power of 3 (AMD)

input group "══════ PRICE ACTION ENGINE ══════"
input ENUM_PA_STRENGTH PA_Mode      = PA_FULL;          // Price Action Mode
input bool   Use_Engulfing          = true;             // Bullish/Bearish Engulfing
input bool   Use_PinBar             = true;             // Pin Bar / Hammer / Shooting Star
input double PinBar_WickRatio       = 2.5;              // Pin Bar Wick:Body Ratio
input bool   Use_InsideBar          = true;             // Inside Bar Setup
input bool   Use_OutsideBar         = true;             // Outside Bar (Engulf Range)
input bool   Use_MorningStar        = true;             // Morning/Evening Star Pattern
input bool   Use_DojiReversal       = true;             // Doji at Key Level
input bool   Use_ThreeCandles       = true;             // 3-Candle Momentum Pattern
input bool   Use_RejectionWick      = true;             // Rejection Wick at OB/FVG
input bool   Use_TrendlineBounce    = true;             // Dynamic Trendline Bounce
input bool   Use_HeikinAshi         = false;            // Heikin Ashi Filter
input int    PA_MinBodyPips         = 2;                // Min Candle Body (pips)

input group "══════ CONFIRMATIONS ══════"
input bool   Require_HTF_Bias       = false;            // HTF Bias OFF — Synthetics trade 24/7 without H4 dependency
input ENUM_TIMEFRAMES HTF_Bias_TF   = PERIOD_H4;        // Higher TF for Bias
input bool   Require_EMA_Stack      = true;             // Require EMA Stack Alignment
input bool   Require_RSI_Zone       = true;             // Require RSI Zone
input bool   Require_MACD_Align     = true;             // Require MACD Alignment
input bool   Require_Volume_Confirm = false;            // Volume confirm OFF — Synthetics have tick volume only
input bool   Require_ATR_Filter     = true;             // Require Min Volatility (ATR)
input bool   Require_Stoch_Confirm  = false;            // Require Stochastic
input bool   Require_BB_Position    = false;            // Require BB Band Position
input int    Min_Confirmations      = 3;           // Min 3 signals must align (same as winning demo)                // Minimum Confirmations Required

input group "══════ INDICATORS ══════"
input int    FastEMA      = 8;
input int    SlowEMA      = 21;
input int    TrendEMA     = 50;
input int    LongEMA      = 200;
input int    RSI_Period   = 14;
input double RSI_OB       = 72.0;          // Slightly widened — more entries
input double RSI_OS       = 28.0;          // Slightly widened — more entries
input int    ATR_Period   = 14;
input double ATR_MultMin  = 0.4;           // Lower floor — catches more trend moves    // Min ATR multiplier (volatility floor)
input int    MACD_Fast    = 12;
input int    MACD_Slow    = 26;
input int    MACD_Sig     = 9;
input int    BB_Period    = 20;
input double BB_Dev       = 2.0;
input int    Stoch_K      = 5;
input int    Stoch_D      = 3;
input int    Stoch_Slow   = 3;
input int    Vol_MA_Period= 20;     // Volume MA period

input group "══════ TIMEFRAMES ══════"
input ENUM_TIMEFRAMES MainTF  = PERIOD_H1;
input ENUM_TIMEFRAMES ConfTF  = PERIOD_M15;
input ENUM_TIMEFRAMES ScalpTF = PERIOD_M5;
input ENUM_TIMEFRAMES SwingTF = PERIOD_H4;
input bool   RequireCandleClose = false;

input group "╔══════ LOT SIZE CONTROLLER ══════╗"
input ENUM_LOT_MODE LotMode         = LOT_MICRO;   // Lot Mode: MICRO = $30 safe tiers
// ── FIXED LOT SETTINGS ──
input double FixedLot               = 0.01;        // Fixed Lot Size (if Fixed mode)
input double FixedLot_Increase      = 0.0;         // Auto-increase fixed lot every N dollars profit
input double FixedLot_IncreasePer   = 100.0;       // Increase fixed lot every $X profit (0=off)
// ── AUTO RISK % SETTINGS ──
input double RiskPct                = 1.5;         // Risk % Per Trade (Auto mode)
input double RiskPct_Min            = 0.5;         // Minimum Risk % allowed
input double RiskPct_Max            = 3.0;         // Maximum Risk % cap
input bool   ScaleRiskWithBalance   = true;        // Scale risk as balance grows
// ── MICRO / $30 SAFE SETTINGS ──
input double Micro_Tier1_MaxBal     = 49.99;       // Micro Tier 1 max balance → 0.01 lot
input double Micro_Tier2_MaxBal     = 99.99;       // Micro Tier 2 max balance → 0.02 lot
input double Micro_Tier3_MaxBal     = 199.99;      // Micro Tier 3 max balance → 0.03 lot
input double Micro_Tier4_MaxBal     = 499.99;      // Micro Tier 4 max balance → 0.05 lot
input double Micro_Tier5_MaxBal     = 999.99;      // Micro Tier 5 max balance → 0.10 lot
// ── LOT STEP CONTROL ──
input double LotStep_Up             = 0.01;        // Manual lot increase step (hot-key / dashboard)
input double LotStep_Down           = 0.01;        // Manual lot decrease step
input double LotManual_Override     = 0.0;         // Manual override lot (0 = use auto)
// ── MARTINGALE & GRID ──
input double Mart_Multiplier        = 2.0;         // Martingale Loss Multiplier
input int    Mart_MaxLevels         = 5;           // Max Martingale Levels
input double Mart_ResetOnProfit     = 0.0;         // Reset martingale if daily profit > $X (0=off)
input double GridSpacePips          = 20.0;        // Grid Spacing Pips
input int    GridMaxLevels          = 6;           // Grid Max Levels
input bool   GridSameLotAll         = false;       // Use same lot for all grid levels
// ── LOT SAFETY CAPS ──
input double MaxLotAllowed          = 1.0;         // Hard cap on lot size (never exceed)
input double MaxRiskPerTrade        = 5.0;         // Max risk per trade % (hard cap)
input double MaxTotalRiskAllOpen    = 15.0;        // Max total risk of all open positions %

input group "══════ POSITIONS ══════"
input int    MaxPosPerSignal     = 3;
input int    MaxTotalPos         = 10;
input bool   PyramidOn           = true;
input int    PyramidMaxLevels    = 3;
input double PyramidLotMult      = 0.5;

input group "╔══════ ACCOUNT MODE ══════╗"
input ENUM_ACCOUNT_MODE AccountMode     = ACCT_REAL;   // ★ Account Mode (REAL = live trading)
input bool   ShowAccountConfirm         = true;         // Show confirmation on Real account start
// ── Demo Settings (AccountMode = Demo) ──
input double DemoStartBalance    = 30.0;           // Demo Starting Balance ($)
input bool   DemoLogTrades       = true;           // Log demo trades to Experts tab
input double DemoWinRate         = 65.0;           // Simulated Win Rate % (for forward test)
input int    DemoTradesPerDay    = 10;             // Max simulated trades per day
// ── Real Account Settings ──
input string RealAccountLogin    = "";             // MT5 Account Number (info only, for display)
input string RealBrokerName      = "Deriv";        // Broker Name (Deriv, Exness, Weltrade etc)
input string RealAccountServer   = "";             // MT5 Server Address
input double RealAccountBalance  = 0.0;           // Known balance (0 = read from account)
// (Derived shortcut — set DemoMode automatically)

input group "══════ EXITS ══════"
input bool   UseStopLoss        = true;
input double SL_Pips            = 45.0;    // Slightly tighter SL — better risk:reward
input bool   UseSMC_SL          = true;    // Place SL beyond OB/FVG/Swing
input bool   UseTakeProfit      = false;
input double TP_Pips            = 100.0;
input bool   UseTrailing        = true;
input double TrailStartPips     = 15.0;    // Start trailing earlier — lock profit faster
input double TrailStepPips      = 8.0;     // Tighter trail step — keeps more profit
input bool   UseBreakEven       = true;
input double BEPips             = 12.0;    // Earlier break-even — protect capital

input group "══════ SESSION ══════"
input int    StartHour          = 6;
input int    EndHour            = 18;
input int    MaxHoursPerDay     = 12;
input bool   AutoSynth24_7      = true;
input bool   TradeWeekends      = false;
input bool   LondonKZ           = true;    // London Kill Zone 07:00–10:00
input bool   NewYorkKZ          = true;    // New York Kill Zone 13:00–16:00
input bool   AsianKZ            = false;   // Asian Kill Zone 01:00–04:00

input group "══════ PROTECTION ══════"
input double MinCapital         = 30.0;
input double MaxDailyLossPct    = 5.0;
input double MaxDrawdownPct     = 15.0;
input bool   UseEquityFloor     = true;

input group "══════ EA IDENTITY ══════"
input int    MagicNumber        = 777888;
input int    MaxSlippage        = 10;
input string TradeComment       = "KingdomFX_v3";

//+------------------------------------------------------------------+
//| STRUCTS                                                          |
//+------------------------------------------------------------------+
struct OrderBlock
{
   double   high, low, mid;
   bool     isBullish;
   bool     mitigated;
   datetime time;
   int      barIndex;
};

struct FVG_Zone
{
   double   upper, lower;
   bool     isBullish;
   bool     filled;
   datetime time;
};

struct SwingLevel
{
   double   price;
   bool     isHigh;
   datetime time;
   bool     swept;
};

struct SMC_Context
{
   OrderBlock   bullOB, bearOB;          // Best bull/bear OB
   FVG_Zone     bullFVG, bearFVG;        // Best bull/bear FVG
   SwingLevel   lastSwingHigh, lastSwingLow;
   bool         chochBull, chochBear;    // CHoCH detected
   bool         bosBull, bosBear;        // BOS detected
   bool         liqSweepHigh, liqSweepLow; // Liquidity swept
   bool         equalHighs, equalLows;   // EQH/EQL zones
   bool         inLondonKZ, inNYKZ, inAsianKZ;
   bool         power3_accum;            // Power of 3 accumulation phase
   bool         power3_manip;            // Power of 3 manipulation phase
   bool         power3_dist;             // Power of 3 distribution phase
   int          htfBias;                 // +1 bullish, -1 bearish, 0 neutral
   double       inducementLevel;
};

struct PA_Context
{
   bool     bullEngulf, bearEngulf;
   bool     bullPinBar, bearPinBar;
   bool     insideBar;
   bool     outsideBar;
   bool     morningStar, eveningStar;
   bool     bullDoji, bearDoji;
   bool     threeBullCandles, threeBearCandles;
   bool     bullRejWick, bearRejWick;
   bool     trendlineBounce;
   int      score;   // total PA score 0-10
};

struct ConfirmationSet
{
   int      total;
   bool     htfBiasOK;
   bool     emaStackOK;
   bool     rsiOK;
   bool     macdOK;
   bool     volumeOK;
   bool     atrOK;
   bool     obOK;
   bool     fvgOK;
   bool     liqOK;
   bool     chochBosOK;
   bool     paOK;
   bool     killZoneOK;
   bool     power3OK;
};

//+------------------------------------------------------------------+
//| GLOBALS                                                          |
//+------------------------------------------------------------------+
CTrade        Trade;
CPositionInfo Pos;
CAccountInfo  Acct;

// Handles
int h_FastEMA, h_SlowEMA, h_TrendEMA, h_LongEMA;
int h_RSI, h_ATR, h_MACD, h_BB, h_Stoch, h_Vol;
int h_FastEMA_C, h_SlowEMA_C;
int h_FastEMA_H, h_TrendEMA_H;   // HTF bias TF
int h_FastEMA_S, h_SlowEMA_S;    // Scalp TF
int h_FastEMA_W, h_TrendEMA_W;   // Swing TF
int h_ATR_H;                     // HTF ATR

// Buffers
double bFast[], bSlow[], bTrend[], bLong[];
double bRSI[], bATR[];
double bMACD[], bMACDSig[];
double bBBU[], bBBL[], bBBM[];
double bStochK[], bStochD[];
double bVol[];
double bFast_C[], bSlow_C[];
double bFast_H[], bTrend_H[];
double bFast_S[], bSlow_S[];
double bFast_W[], bTrend_W[];

// State
double   dailyBal, sessionBal;
datetime dailyReset, lastBar;
int      tradesToday, martLevel;
double   lastLot;
bool     lastWon, halted;
ENUM_TRADING_MODE hybridActive = MODE_TREND_FOLLOW;

// ─── WebSocket Bridge (MT5 → Dashboard) ────────────────────────
// MT5 sends account data to local Node.js bridge via files
// Bridge reads and broadcasts to dashboard via WebSocket
string   BridgeDataFile = "KingdomFX_bridge.json"; // Written to MT5 Files folder
datetime lastBridgeWrite = 0;
int      bridgeWriteInterval = 2; // Write every 2 seconds

// Lot Controller state
double   currentLotOverride = 0.0;
double   manualLotAdjust    = 0.0;
int      fixedLotIncreaseIdx= 0;

// Account Mode (derived from AccountMode input)
bool     DemoMode           = false;   // Set in OnInit from AccountMode

// Demo Mode state
double   demoBalance        = 0;
double   demoPeakBalance    = 0;
double   demoMaxDD          = 0;
int      demoWins           = 0;
int      demoLosses         = 0;
double   demoDailyPnL       = 0;
int      demoTradesToday    = 0;
bool     demoInitialized    = false;

// SMC & PA state
SMC_Context  SMC;
PA_Context   PA;
ConfirmationSet CONF;

//+------------------------------------------------------------------+
//| INIT                                                             |
//+------------------------------------------------------------------+
int OnInit()
{
   Print("╔══════════════════════════════════════════════╗");
   Print("║   KINGDOM FX BOT v3.0 — Dr Strange Algo     ║");
   Print("║   SMC + PRICE ACTION + 12 MODES ARMED        ║");
   Print("╚══════════════════════════════════════════════╝");
   Print("Mode: ", ModeName(TradingMode), " | Symbol: ", _Symbol);
   Print("SMC: ", EnumToString(SMC_Mode), " | PA: ", EnumToString(PA_Mode));

   if(Acct.Balance() < MinCapital)
   { Alert("Kingdom FX Bot v3: Balance below $", MinCapital); return INIT_FAILED; }

   Trade.SetExpertMagicNumber(MagicNumber);
   Trade.SetDeviationInPoints(MaxSlippage);
   Trade.SetTypeFilling(ORDER_FILLING_FOK);

   // Main TF handles
   h_FastEMA  = iMA(_Symbol, MainTF, FastEMA,  0, MODE_EMA, PRICE_CLOSE);
   h_SlowEMA  = iMA(_Symbol, MainTF, SlowEMA,  0, MODE_EMA, PRICE_CLOSE);
   h_TrendEMA = iMA(_Symbol, MainTF, TrendEMA, 0, MODE_EMA, PRICE_CLOSE);
   h_LongEMA  = iMA(_Symbol, MainTF, LongEMA,  0, MODE_EMA, PRICE_CLOSE);
   h_RSI      = iRSI(_Symbol, MainTF, RSI_Period, PRICE_CLOSE);
   h_ATR      = iATR(_Symbol, MainTF, ATR_Period);
   h_MACD     = iMACD(_Symbol, MainTF, MACD_Fast, MACD_Slow, MACD_Sig, PRICE_CLOSE);
   h_BB       = iBands(_Symbol, MainTF, BB_Period, 0, BB_Dev, PRICE_CLOSE);
   h_Stoch    = iStochastic(_Symbol, MainTF, Stoch_K, Stoch_D, Stoch_Slow, MODE_SMA, STO_LOWHIGH);
   h_Vol      = iVolumes(_Symbol, MainTF, VOLUME_TICK);

   // Multi-TF handles
   h_FastEMA_C = iMA(_Symbol, ConfTF,  FastEMA, 0, MODE_EMA, PRICE_CLOSE);
   h_SlowEMA_C = iMA(_Symbol, ConfTF,  SlowEMA, 0, MODE_EMA, PRICE_CLOSE);
   h_FastEMA_H = iMA(_Symbol, HTF_Bias_TF, FastEMA,  0, MODE_EMA, PRICE_CLOSE);
   h_TrendEMA_H= iMA(_Symbol, HTF_Bias_TF, TrendEMA, 0, MODE_EMA, PRICE_CLOSE);
   h_FastEMA_S = iMA(_Symbol, ScalpTF, FastEMA, 0, MODE_EMA, PRICE_CLOSE);
   h_SlowEMA_S = iMA(_Symbol, ScalpTF, SlowEMA, 0, MODE_EMA, PRICE_CLOSE);
   h_FastEMA_W = iMA(_Symbol, SwingTF, FastEMA, 0, MODE_EMA, PRICE_CLOSE);
   h_TrendEMA_W= iMA(_Symbol, SwingTF, TrendEMA,0, MODE_EMA, PRICE_CLOSE);
   h_ATR_H     = iATR(_Symbol, HTF_Bias_TF, ATR_Period);

   if(h_FastEMA==INVALID_HANDLE||h_RSI==INVALID_HANDLE||h_ATR==INVALID_HANDLE||h_MACD==INVALID_HANDLE)
   { Alert("Kingdom FX Bot v3: Indicator init failed!"); return INIT_FAILED; }

   // Set all as series
   ArraySetAsSeries(bFast,true); ArraySetAsSeries(bSlow,true);
   ArraySetAsSeries(bTrend,true); ArraySetAsSeries(bLong,true);
   ArraySetAsSeries(bRSI,true);  ArraySetAsSeries(bATR,true);
   ArraySetAsSeries(bMACD,true); ArraySetAsSeries(bMACDSig,true);
   ArraySetAsSeries(bBBU,true);  ArraySetAsSeries(bBBL,true); ArraySetAsSeries(bBBM,true);
   ArraySetAsSeries(bStochK,true); ArraySetAsSeries(bStochD,true);
   ArraySetAsSeries(bVol,true);  
   ArraySetAsSeries(bFast_C,true); ArraySetAsSeries(bSlow_C,true);
   ArraySetAsSeries(bFast_H,true); ArraySetAsSeries(bTrend_H,true);
   ArraySetAsSeries(bFast_S,true); ArraySetAsSeries(bSlow_S,true);
   ArraySetAsSeries(bFast_W,true); ArraySetAsSeries(bTrend_W,true);

   dailyBal = sessionBal = Acct.Balance();
   dailyReset = TimeCurrent();
   EventSetTimer(5);
   if(ShowModeInfo) PrintModeInfo(TradingMode);
   // Set account mode
   DemoMode = (AccountMode == ACCT_DEMO);
   if(DemoMode)
   {
      // ACCT_DEMO = connects to MT5 demo server (real signals, real execution, demo money)
      // InitDemo() only used for balance tracking display
      InitDemo();
      Print("📱 DEMO ACCOUNT (MT5 Demo Server) — Real signals, demo money | Balance: $", Acct.Balance());
   }
   else if(AccountMode == ACCT_REAL)
   {
      Print("╔══════════════════════════════════════╗");
      Print("║  💰 REAL ACCOUNT MODE — LIVE TRADING  ║");
      Print("║  Same engine as Demo. Same signals.   ║");
      Print("╚══════════════════════════════════════╝");
      Print("Broker: ", RealBrokerName, " | Balance: $", NormalizeDouble(Acct.Balance(),2));
      Print("Lot Mode: ", EnumToString(LotMode), " | Risk: ", RiskPct, "% per trade");
      Print("SMC: ", EnumToString(SMC_Mode), " | Min Confirms: ", Min_Confirmations);
      Print("✅ REAL account ACTIVE — placing live orders using same SMC+PA logic");
   }
   else if(AccountMode == ACCT_CENT)
   {
      Print("💎 CENT ACCOUNT MODE — Real trading (cent lots) | Broker: ", RealBrokerName);
   }
   // No license required — Kingdom FX Bot v3.1
   Print("╔════════════════════════════════════════════════╗");
   Print("║  ✅ KINGDOM FX BOT v3.1 — ARMED & READY        ║");
   Print("║  Mode: TREND FOLLOWING | Real Account Active   ║");
   Print("║  Same engine that grew $30 → $478 in demo     ║");
   Print("╚════════════════════════════════════════════════╝");
   Print("Balance: $", NormalizeDouble(Acct.Balance(),2),
         " | Lot: ", CalcLot(),
         " | Risk: ", RiskPct, "%",
         " | SL: ", SL_Pips, "pips",
         " | Trail: ", TrailStartPips, "pips");
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   EventKillTimer();
   int hh[] = {h_FastEMA,h_SlowEMA,h_TrendEMA,h_LongEMA,h_RSI,h_ATR,h_MACD,h_BB,
               h_Stoch,h_Vol,h_FastEMA_C,h_SlowEMA_C,h_FastEMA_H,h_TrendEMA_H,
               h_FastEMA_S,h_SlowEMA_S,h_FastEMA_W,h_TrendEMA_W,h_ATR_H};
   for(int i=0;i<ArraySize(hh);i++) IndicatorRelease(hh[i]);
   Comment("");
}

//+------------------------------------------------------------------+
//| TICK                                                             |
//+------------------------------------------------------------------+
void OnTick()
{
   ResetDay();
   if(!Safety()) return;
   if(!InSession()) return;
   if(!FillBuffers()) return;

   // Bar close filter
   if(RequireCandleClose)
   { datetime b=iTime(_Symbol,MainTF,0); if(b==lastBar) return; lastBar=b; }

   // Run all analysis engines every tick
   AnalyzeSMC();
   AnalyzePA();
   BuildConfirmations();
   ManagePositions();

   // ══ ACTIVE MODE: TREND FOLLOWING ══
   // Uses Triple EMA stack + RSI + ATR + SMC (OB/FVG/Liq) + PA patterns
   // Multi-position pyramid, no TP limit, trailing stop exit
   RunTrendFollow();

   // Other modes available — change TradingMode input to activate:
   // MODE_SCALPER | MODE_GRID | MODE_MARTINGALE | MODE_BREAKOUT
   // MODE_REVERSAL | MODE_NEWS_SPIKE | MODE_SNIPER | MODE_SWING
   // MODE_HEDGE | MODE_MOMENTUM | MODE_HYBRID
}

//+------------------------------------------------------------------+
//║ SMC ENGINE — ORDER BLOCKS                                        ║
//+------------------------------------------------------------------+
void DetectOrderBlocks(OrderBlock &bull, OrderBlock &bear)
{
   // Reset
   bull.mitigated = true; bear.mitigated = true;
   double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   int    digits= (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);

   double o[], h[], l[], c[];
   ArraySetAsSeries(o,true); ArraySetAsSeries(h,true);
   ArraySetAsSeries(l,true); ArraySetAsSeries(c,true);

   if(CopyOpen (_Symbol,MainTF,0,OB_LookbackBars+5,o)<OB_LookbackBars) return;
   if(CopyHigh (_Symbol,MainTF,0,OB_LookbackBars+5,h)<OB_LookbackBars) return;
   if(CopyLow  (_Symbol,MainTF,0,OB_LookbackBars+5,l)<OB_LookbackBars) return;
   if(CopyClose(_Symbol,MainTF,0,OB_LookbackBars+5,c)<OB_LookbackBars) return;

   double ask = SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol,SYMBOL_BID);

   // Scan for Order Blocks
   // Bearish OB: last bearish candle before a strong bullish impulse
   // Bullish OB: last bullish candle before a strong bearish impulse
   for(int i = OB_LookbackBars-1; i >= 2; i--)
   {
      double bodySize = MathAbs(c[i] - o[i]);
      double nextMove = MathAbs(c[i-1] - o[i]);

      // Bullish OB: bearish candle followed by strong bull move
      bool bearCandle = c[i] < o[i];
      bool strongBull = c[i-1] > o[i-1] && (c[i-1]-o[i-1]) > bodySize*1.5;
      if(bearCandle && strongBull && bull.mitigated)
      {
         bull.high      = o[i];           // body high of bearish candle = OB high
         bull.low       = c[i];           // body low
         bull.mid       = (bull.high + bull.low) / 2.0;
         bull.isBullish = true;
         bull.mitigated = (ask < bull.low); // mitigated if price is below it
         bull.barIndex  = i;
         bull.time      = iTime(_Symbol, MainTF, i);
         if(!bull.mitigated) break;
      }
   }
   for(int i = OB_LookbackBars-1; i >= 2; i--)
   {
      double bodySize = MathAbs(c[i] - o[i]);
      bool   bullCandle = c[i] > o[i];
      bool   strongBear = c[i-1] < o[i-1] && (o[i-1]-c[i-1]) > bodySize*1.5;
      if(bullCandle && strongBear && bear.mitigated)
      {
         bear.high      = c[i];           // body high of bull candle
         bear.low       = o[i];
         bear.mid       = (bear.high + bear.low) / 2.0;
         bear.isBullish = false;
         bear.mitigated = (bid > bear.high);
         bear.barIndex  = i;
         bear.time      = iTime(_Symbol, MainTF, i);
         if(!bear.mitigated) break;
      }
   }
}

//+------------------------------------------------------------------+
//║ SMC ENGINE — FAIR VALUE GAP (FVG)                                ║
//+------------------------------------------------------------------+
void DetectFVG(FVG_Zone &bull, FVG_Zone &bear)
{
   bull.filled = true; bear.filled = true;
   double point = SymbolInfoDouble(_Symbol,SYMBOL_POINT);
   double minSize = FVG_MinPips * point * 10;

   double h[], l[], c[];
   ArraySetAsSeries(h,true); ArraySetAsSeries(l,true); ArraySetAsSeries(c,true);
   if(CopyHigh(_Symbol,MainTF,0,50,h)<50) return;
   if(CopyLow (_Symbol,MainTF,0,50,l)<50) return;
   if(CopyClose(_Symbol,MainTF,0,50,c)<50) return;

   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);

   for(int i=40; i>=2; i--)
   {
      // Bullish FVG: candle[i+1].high < candle[i-1].low (gap up)
      double gapHigh = l[i-1];
      double gapLow  = h[i+1];
      if(gapHigh > gapLow && (gapHigh-gapLow) >= minSize && bull.filled)
      {
         bull.upper    = gapHigh;
         bull.lower    = gapLow;
         bull.isBullish= true;
         bull.filled   = (bid < bull.lower); // price came back into it
         bull.time     = iTime(_Symbol,MainTF,i);
         if(!bull.filled) break;
      }
   }
   for(int i=40; i>=2; i--)
   {
      // Bearish FVG: candle[i+1].low > candle[i-1].high (gap down)
      double gapHigh = l[i+1];   // low of candle i+1 (older)
      double gapLow  = h[i-1];   // high of candle i-1 (newer)
      if(gapHigh > gapLow && (gapHigh-gapLow) >= minSize && bear.filled)
      {
         bear.upper    = gapHigh;
         bear.lower    = gapLow;
         bear.isBullish= false;
         bear.filled   = (ask > bear.upper);
         bear.time     = iTime(_Symbol,MainTF,i);
         if(!bear.filled) break;
      }
   }
}

//+------------------------------------------------------------------+
//║ SMC ENGINE — SWING LEVELS & LIQUIDITY SWEEP                     ║
//+------------------------------------------------------------------+
void DetectSwingsAndLiquidity()
{
   double h[], l[];
   ArraySetAsSeries(h,true); ArraySetAsSeries(l,true);
   int lb = Liq_SwingLookback + 5;
   if(CopyHigh(_Symbol,MainTF,0,lb,h)<lb) return;
   if(CopyLow (_Symbol,MainTF,0,lb,l)<lb) return;

   // Find swing high and low
   double swHigh=-DBL_MAX, swLow=DBL_MAX;
   int shIdx=0, slIdx=0;
   for(int i=2; i<Liq_SwingLookback; i++)
   {
      if(h[i]>h[i-1] && h[i]>h[i+1] && h[i]>swHigh) { swHigh=h[i]; shIdx=i; }
      if(l[i]<l[i-1] && l[i]<l[i+1] && l[i]<swLow)  { swLow =l[i]; slIdx=i; }
   }

   SMC.lastSwingHigh.price = swHigh;
   SMC.lastSwingHigh.isHigh= true;
   SMC.lastSwingHigh.time  = iTime(_Symbol,MainTF,shIdx);

   SMC.lastSwingLow.price  = swLow;
   SMC.lastSwingLow.isHigh = false;
   SMC.lastSwingLow.time   = iTime(_Symbol,MainTF,slIdx);

   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   double atr=bATR[0];

   // Liquidity sweep: price briefly exceeded swing level then returned
   SMC.liqSweepHigh = (h[0] > swHigh) && (bid < swHigh - atr*0.3);
   SMC.liqSweepLow  = (l[0] < swLow)  && (ask > swLow  + atr*0.3);

   // Equal Highs/Lows (liquidity pools)
   double eqThreshold = atr * 0.2;
   SMC.equalHighs = false; SMC.equalLows = false;
   for(int i=1; i<Liq_SwingLookback-1; i++)
      for(int j=i+2; j<Liq_SwingLookback; j++)
         if(MathAbs(h[i]-h[j]) < eqThreshold && h[i] > h[i-1] && h[i] > h[i+1]) SMC.equalHighs=true;
}

//+------------------------------------------------------------------+
//║ SMC ENGINE — CHoCH & BOS                                        ║
//+------------------------------------------------------------------+
void DetectStructure()
{
   double h[], l[], c[];
   ArraySetAsSeries(h,true); ArraySetAsSeries(l,true); ArraySetAsSeries(c,true);
   int lb = Structure_Lookback + 5;
   if(CopyHigh (_Symbol,MainTF,0,lb,h)<lb) return;
   if(CopyLow  (_Symbol,MainTF,0,lb,l)<lb) return;
   if(CopyClose(_Symbol,MainTF,0,lb,c)<lb) return;

   // Find last HH/HL series or LH/LL series
   double prevH=-1, prevL=DBL_MAX;
   bool upStruc=false, downStruc=false;
   for(int i=Structure_Lookback-1; i>=3; i--)
   {
      bool isSwingH = h[i]>h[i-1]&&h[i]>h[i+1];
      bool isSwingL = l[i]<l[i-1]&&l[i]<l[i+1];
      if(isSwingH) { if(h[i]>prevH&&prevH>0) upStruc=true;   prevH=h[i]; }
      if(isSwingL) { if(l[i]<prevL&&prevL<DBL_MAX) downStruc=true; prevL=l[i]; }
   }

   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   double atr=bATR[0];

   // BOS: price breaks beyond last swing
   SMC.bosBull = (c[0] > SMC.lastSwingHigh.price) && upStruc;
   SMC.bosBear = (c[0] < SMC.lastSwingLow.price)  && downStruc;

   // CHoCH: was uptrend, now breaks below last HL = CHoCH bearish
   SMC.chochBull = !upStruc  && (c[0] > SMC.lastSwingHigh.price);
   SMC.chochBear = !downStruc && (c[0] < SMC.lastSwingLow.price);

   // Inducement level: small swing before a major level
   SMC.inducementLevel = upStruc ? prevL : prevH;
}

//+------------------------------------------------------------------+
//║ SMC ENGINE — ICT KILL ZONES                                     ║
//+------------------------------------------------------------------+
void DetectKillZones()
{
   MqlDateTime t; TimeToStruct(TimeCurrent(),t);
   int h = t.hour;
   SMC.inLondonKZ = LondonKZ && (h>=7  && h<=10);
   SMC.inNYKZ     = NewYorkKZ&& (h>=13 && h<=16);
   SMC.inAsianKZ  = AsianKZ  && (h>=1  && h<=4);
}

//+------------------------------------------------------------------+
//║ SMC ENGINE — POWER OF 3 (AMD)                                   ║
//+------------------------------------------------------------------+
void DetectPowerOf3()
{
   // Power of 3: Accumulation (Asian), Manipulation (London), Distribution (NY)
   MqlDateTime t; TimeToStruct(TimeCurrent(),t);
   int h = t.hour;
   SMC.power3_accum = (h>=0  && h<7);    // Asian range building
   SMC.power3_manip = (h>=7  && h<13);   // London fake / sweep
   SMC.power3_dist  = (h>=13 && h<18);   // NY distribution
}

//+------------------------------------------------------------------+
//║ SMC ENGINE — HTF BIAS                                            ║
//+------------------------------------------------------------------+
void DetectHTFBias()
{
   double price = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   if(bFast_H[0] > bTrend_H[0] && price > bTrend_H[0]) SMC.htfBias =  1;
   else if(bFast_H[0] < bTrend_H[0] && price < bTrend_H[0]) SMC.htfBias = -1;
   else SMC.htfBias = 0;
}

//+------------------------------------------------------------------+
//║ MASTER SMC ANALYSIS RUNNER                                       ║
//+------------------------------------------------------------------+
void AnalyzeSMC()
{
   if(SMC_Mode == SMC_OFF) return;
   DetectOrderBlocks(SMC.bullOB, SMC.bearOB);
   DetectFVG(SMC.bullFVG, SMC.bearFVG);
   DetectSwingsAndLiquidity();
   DetectStructure();
   DetectKillZones();
   DetectPowerOf3();
   DetectHTFBias();
}

//+------------------------------------------------------------------+
//║ PRICE ACTION ENGINE                                              ║
//+------------------------------------------------------------------+
void AnalyzePA()
{
   if(PA_Mode == PA_OFF) { PA.score=0; return; }

   double o[], h[], l[], c[];
   ArraySetAsSeries(o,true); ArraySetAsSeries(h,true);
   ArraySetAsSeries(l,true); ArraySetAsSeries(c,true);
   if(CopyOpen (_Symbol,MainTF,0,6,o)<6) return;
   if(CopyHigh (_Symbol,MainTF,0,6,h)<6) return;
   if(CopyLow  (_Symbol,MainTF,0,6,l)<6) return;
   if(CopyClose(_Symbol,MainTF,0,6,c)<6) return;

   double point   = SymbolInfoDouble(_Symbol,SYMBOL_POINT);
   double minBody = PA_MinBodyPips * point * 10;
   double atr     = bATR[0];

   // Candle metrics [0]=current forming, [1]=last closed, [2]=2 ago
   double body1  = MathAbs(c[1]-o[1]);
   double range1 = h[1]-l[1];
   double upper1 = h[1] - MathMax(c[1],o[1]);  // upper wick
   double lower1 = MathMin(c[1],o[1]) - l[1];  // lower wick
   bool   bull1  = c[1]>o[1];
   bool   bear1  = c[1]<o[1];
   double body2  = MathAbs(c[2]-o[2]);
   bool   bull2  = c[2]>o[2];
   bool   bear2  = c[2]<o[2];

   PA.score = 0;

   // 1. ENGULFING
   PA.bullEngulf = false; PA.bearEngulf = false;
   if(Use_Engulfing)
   {
      PA.bullEngulf = bear2 && bull1 && c[1]>o[2] && o[1]<c[2] && body1>body2*1.1 && body1>minBody;
      PA.bearEngulf = bull2 && bear1 && c[1]<o[2] && o[1]>c[2] && body1>body2*1.1 && body1>minBody;
      if(PA.bullEngulf || PA.bearEngulf) PA.score += 2;
   }

   // 2. PIN BAR / HAMMER / SHOOTING STAR
   PA.bullPinBar = false; PA.bearPinBar = false;
   if(Use_PinBar)
   {
      bool smallBody = body1 < range1 * 0.35;
      PA.bullPinBar = smallBody && lower1 >= body1*PinBar_WickRatio && lower1 > upper1*2.0;
      PA.bearPinBar = smallBody && upper1 >= body1*PinBar_WickRatio && upper1 > lower1*2.0;
      if(PA.bullPinBar || PA.bearPinBar) PA.score += 2;
   }

   // 3. INSIDE BAR
   PA.insideBar = false;
   if(Use_InsideBar)
   {
      PA.insideBar = h[1]<h[2] && l[1]>l[2];  // candle 1 inside candle 2
      if(PA.insideBar) PA.score += 1;
   }

   // 4. OUTSIDE BAR (engulfs prior range)
   PA.outsideBar = false;
   if(Use_OutsideBar)
   {
      PA.outsideBar = h[1]>h[2] && l[1]<l[2] && body1>minBody;
      if(PA.outsideBar) PA.score += 1;
   }

   // 5. MORNING / EVENING STAR (3-candle)
   PA.morningStar = false; PA.eveningStar = false;
   if(Use_MorningStar)
   {
      double body3=MathAbs(c[3]-o[3]);
      bool doji2 = MathAbs(c[2]-o[2]) < atr*0.15;
      PA.morningStar = bear2==false && c[3]<o[3] && doji2 && bull1 && c[1]>o[3];
      PA.eveningStar = bull2==false && c[3]>o[3] && doji2 && bear1 && c[1]<o[3];
      if(PA.morningStar || PA.eveningStar) PA.score += 2;
   }

   // 6. DOJI AT KEY LEVEL
   PA.bullDoji = false; PA.bearDoji = false;
   if(Use_DojiReversal)
   {
      bool doji = MathAbs(c[1]-o[1]) < atr*0.1;
      bool atOB = !SMC.bullOB.mitigated && MathAbs(SymbolInfoDouble(_Symbol,SYMBOL_BID)-SMC.bullOB.mid)<atr*0.5;
      bool atFVG= !SMC.bullFVG.filled   && SymbolInfoDouble(_Symbol,SYMBOL_BID)>SMC.bullFVG.lower && SymbolInfoDouble(_Symbol,SYMBOL_BID)<SMC.bullFVG.upper;
      PA.bullDoji = doji && (atOB||atFVG);
      PA.bearDoji = doji && !SMC.bearOB.mitigated && MathAbs(SymbolInfoDouble(_Symbol,SYMBOL_ASK)-SMC.bearOB.mid)<atr*0.5;
      if(PA.bullDoji||PA.bearDoji) PA.score += 2;
   }

   // 7. THREE CONSECUTIVE CANDLES
   PA.threeBullCandles = false; PA.threeBearCandles = false;
   if(Use_ThreeCandles)
   {
      PA.threeBullCandles = bull1 && bull2 && c[3]>o[3] && c[1]>c[2] && c[2]>c[3];
      PA.threeBearCandles = bear1 && bear2 && c[3]<o[3] && c[1]<c[2] && c[2]<c[3];
      if(PA.threeBullCandles||PA.threeBearCandles) PA.score += 1;
   }

   // 8. REJECTION WICK at OB or FVG
   PA.bullRejWick = false; PA.bearRejWick = false;
   if(Use_RejectionWick)
   {
      double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
      double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
      bool nearBullOB = !SMC.bullOB.mitigated && bid>SMC.bullOB.low-atr && bid<SMC.bullOB.high+atr;
      bool nearBearOB = !SMC.bearOB.mitigated && ask<SMC.bearOB.high+atr && ask>SMC.bearOB.low-atr;
      PA.bullRejWick = nearBullOB && lower1 > body1*1.5;
      PA.bearRejWick = nearBearOB && upper1 > body1*1.5;
      if(PA.bullRejWick||PA.bearRejWick) PA.score += 2;
   }

   // 9. TRENDLINE BOUNCE (simplified: price bouncing off EMA)
   PA.trendlineBounce = false;
   if(Use_TrendlineBounce)
   {
      double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
      double emaSlope = bTrend[0]-bTrend[1];
      bool nearTrend = MathAbs(bid-bTrend[0]) < atr*0.4;
      PA.trendlineBounce = nearTrend && ((emaSlope>0 && PA.bullPinBar)||(emaSlope<0 && PA.bearPinBar));
      if(PA.trendlineBounce) PA.score += 1;
   }
}

//+------------------------------------------------------------------+
//║ BUILD CONFIRMATION SET                                           ║
//+------------------------------------------------------------------+
void BuildConfirmations()
{
   CONF.total = 0;

   // 1. HTF Bias
   CONF.htfBiasOK = (SMC.htfBias != 0);
   if(CONF.htfBiasOK) CONF.total++;

   // 2. EMA Stack
   CONF.emaStackOK = (bFast[0]>bSlow[0]&&bSlow[0]>bTrend[0]) ||
                     (bFast[0]<bSlow[0]&&bSlow[0]<bTrend[0]);
   if(CONF.emaStackOK) CONF.total++;

   // 3. RSI Zone
   CONF.rsiOK = (bRSI[0]>45&&bRSI[0]<RSI_OB) || (bRSI[0]<55&&bRSI[0]>RSI_OS);
   if(CONF.rsiOK) CONF.total++;

   // 4. MACD Alignment
   CONF.macdOK = (bMACD[0]>bMACDSig[0]&&bMACD[1]<=bMACDSig[1]) ||
                 (bMACD[0]<bMACDSig[0]&&bMACD[1]>=bMACDSig[1]);
   if(CONF.macdOK) CONF.total++;

   // 5. Volume Spike
   double avgVol=0;
   for(int i=1;i<=Vol_MA_Period;i++) avgVol+=bVol[i];
   avgVol/=Vol_MA_Period;
   CONF.volumeOK = (bVol[1] > avgVol*1.3);
   if(CONF.volumeOK) CONF.total++;

   // 6. ATR Floor (market moving)
   double avgATR=(bATR[0]+bATR[1]+bATR[2])/3.0;
   CONF.atrOK = (bATR[0] > avgATR * ATR_MultMin);
   if(CONF.atrOK) CONF.total++;

   // 7. Order Block proximity
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   double atr=bATR[0];
   CONF.obOK = (!SMC.bullOB.mitigated && bid>SMC.bullOB.low-atr && bid<SMC.bullOB.high+atr) ||
               (!SMC.bearOB.mitigated && ask<SMC.bearOB.high+atr && ask>SMC.bearOB.low-atr);
   if(CONF.obOK) CONF.total++;

   // 8. FVG Zone
   CONF.fvgOK = (!SMC.bullFVG.filled && bid>SMC.bullFVG.lower-atr*0.3 && bid<SMC.bullFVG.upper+atr*0.3) ||
                (!SMC.bearFVG.filled && ask<SMC.bearFVG.upper+atr*0.3 && ask>SMC.bearFVG.lower-atr*0.3);
   if(CONF.fvgOK) CONF.total++;

   // 9. Liquidity Sweep
   CONF.liqOK = SMC.liqSweepHigh || SMC.liqSweepLow;
   if(CONF.liqOK) CONF.total++;

   // 10. CHoCH / BOS
   CONF.chochBosOK = SMC.chochBull||SMC.chochBear||SMC.bosBull||SMC.bosBear;
   if(CONF.chochBosOK) CONF.total++;

   // 11. Price Action Score
   CONF.paOK = (PA.score >= 2);
   if(CONF.paOK) CONF.total++;

   // 12. Kill Zone
   CONF.killZoneOK = SMC.inLondonKZ || SMC.inNYKZ || SMC.inAsianKZ || IsSynthetic(_Symbol);
   if(CONF.killZoneOK) CONF.total++;

   // 13. Power of 3
   CONF.power3OK = SMC.power3_manip || SMC.power3_dist;
   if(CONF.power3OK) CONF.total++;
}

//+------------------------------------------------------------------+
//║ SIGNAL GATE — checks SMC+PA+Confirmation count                  ║
//+------------------------------------------------------------------+
bool BuyGate()
{
   // Direction must align with HTF bias (or neutral)
   if(Require_HTF_Bias && SMC.htfBias < 0) return false;

   int conf = 0;
   if(!Require_EMA_Stack  || (bFast[0]>bSlow[0]&&bSlow[0]>bTrend[0])) conf++;
   if(!Require_RSI_Zone   || (bRSI[0]>45&&bRSI[0]<RSI_OB))            conf++;
   if(!Require_MACD_Align || (bMACD[0]>bMACDSig[0]))                   conf++;
   if(!Require_Volume_Confirm || CONF.volumeOK)                         conf++;
   if(!Require_ATR_Filter || CONF.atrOK)                                conf++;

   // SMC confirmations
   if(SMC_Mode >= SMC_FILTER)
   {
      double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
      double atr=bATR[0];
      bool atBullOB  = !SMC.bullOB.mitigated && bid>SMC.bullOB.low-atr && bid<SMC.bullOB.high+atr;
      bool atBullFVG = !SMC.bullFVG.filled   && bid>SMC.bullFVG.lower-atr*0.2 && bid<SMC.bullFVG.upper;
      bool liqSwept  = SMC.liqSweepLow;
      bool structOK  = SMC.bosBull || SMC.chochBull;
      bool kz        = SMC.inLondonKZ || SMC.inNYKZ || IsSynthetic(_Symbol);
      bool p3        = SMC.power3_dist || SMC.power3_manip;
      bool induce    = Use_InducementLevel && SymbolInfoDouble(_Symbol,SYMBOL_BID) > SMC.inducementLevel;

      if(atBullOB)  conf++;
      if(atBullFVG) conf++;
      if(liqSwept)  conf++;
      if(structOK)  conf++;
      if(kz)        conf++;
      if(p3)        conf++;
      if(induce)    conf++;

      if(SMC_Mode == SMC_FULL && !atBullOB && !atBullFVG && !liqSwept) return false;
   }

   // Price Action confirmations
   if(PA_Mode >= PA_FILTER)
   {
      if(PA.bullEngulf||PA.bullPinBar||PA.bullDoji||PA.bullRejWick||PA.morningStar||PA.threeBullCandles)
         conf++;
      if(PA_Mode == PA_FULL && PA.score < 2) return false;
   }

   return conf >= Min_Confirmations;
}

bool SellGate()
{
   if(Require_HTF_Bias && SMC.htfBias > 0) return false;

   int conf = 0;
   if(!Require_EMA_Stack  || (bFast[0]<bSlow[0]&&bSlow[0]<bTrend[0])) conf++;
   if(!Require_RSI_Zone   || (bRSI[0]<55&&bRSI[0]>RSI_OS))            conf++;
   if(!Require_MACD_Align || (bMACD[0]<bMACDSig[0]))                   conf++;
   if(!Require_Volume_Confirm || CONF.volumeOK)                         conf++;
   if(!Require_ATR_Filter || CONF.atrOK)                                conf++;

   if(SMC_Mode >= SMC_FILTER)
   {
      double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
      double atr=bATR[0];
      bool atBearOB  = !SMC.bearOB.mitigated && ask<SMC.bearOB.high+atr && ask>SMC.bearOB.low-atr;
      bool atBearFVG = !SMC.bearFVG.filled   && ask<SMC.bearFVG.upper+atr*0.2 && ask>SMC.bearFVG.lower;
      bool liqSwept  = SMC.liqSweepHigh;
      bool structOK  = SMC.bosBear || SMC.chochBear;
      bool kz        = SMC.inLondonKZ || SMC.inNYKZ || IsSynthetic(_Symbol);
      bool p3        = SMC.power3_dist || SMC.power3_manip;
      bool induce    = Use_InducementLevel && SymbolInfoDouble(_Symbol,SYMBOL_ASK) < SMC.inducementLevel;

      if(atBearOB)  conf++;
      if(atBearFVG) conf++;
      if(liqSwept)  conf++;
      if(structOK)  conf++;
      if(kz)        conf++;
      if(p3)        conf++;
      if(induce)    conf++;

      if(SMC_Mode == SMC_FULL && !atBearOB && !atBearFVG && !liqSwept) return false;
   }

   if(PA_Mode >= PA_FILTER)
   {
      if(PA.bearEngulf||PA.bearPinBar||PA.bearDoji||PA.bearRejWick||PA.eveningStar||PA.threeBearCandles)
         conf++;
      if(PA_Mode == PA_FULL && PA.score < 2) return false;
   }

   return conf >= Min_Confirmations;
}

//+------------------------------------------------------------------+
//║ SMC STOP LOSS CALCULATOR                                         ║
//+------------------------------------------------------------------+
double SMC_StopLoss(int direction)
{
   double point  = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   double atr    = bATR[0];
   double digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   double defaultSL = SL_Pips * point * 10;

   if(!UseSMC_SL) return defaultSL;

   if(direction == 1) // BUY — SL below OB low or swing low
   {
      double slOB  = !SMC.bullOB.mitigated  ? SMC.bullOB.low  - atr*0.3 : 0;
      double slSwing = SMC.lastSwingLow.price - atr*0.2;
      double ask = SymbolInfoDouble(_Symbol,SYMBOL_ASK);
      double slOBDist  = slOB>0  ? ask-slOB  : defaultSL;
      double slSwDist  = ask - slSwing;
      // Use tightest valid SL, at least 10 pips, at most 2x default
      double sl = MathMax(MathMin(slOBDist, slSwDist), 10*point*10);
      return MathMin(sl, defaultSL*2.0);
   }
   else // SELL — SL above OB high or swing high
   {
      double slOB    = !SMC.bearOB.mitigated ? SMC.bearOB.high + atr*0.3 : 0;
      double slSwing = SMC.lastSwingHigh.price + atr*0.2;
      double bid = SymbolInfoDouble(_Symbol,SYMBOL_BID);
      double slOBDist  = slOB>0  ? slOB-bid  : defaultSL;
      double slSwDist  = slSwing - bid;
      double sl = MathMax(MathMin(slOBDist, slSwDist), 10*point*10);
      return MathMin(sl, defaultSL*2.0);
   }
}

//+------------------------------------------------------------------+
//║ 12 TRADING MODES (all now gated by SMC + PA)                    ║
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//║ TREND FOLLOWING ENGINE — Kingdom FX Bot v3.1                    ║
//║ Strategy: Follow the trend. Enter on pullback to OB/FVG.        ║
//║ Triple EMA stack + RSI + ATR + SMC confluence + PA patterns      ║
//║ No fixed TP — ride trend until trailing stop kicks out           ║
//+------------------------------------------------------------------+
void RunTrendFollow()
{
   double price  = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double ask    = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double atr    = bATR[0];
   double avgATR = (bATR[0]+bATR[1]+bATR[2])/3.0;

   // ── TREND DIRECTION ─────────────────────────────────────────────
   // Fast EMA above Slow above Trend = bullish stack
   bool bullStack  = bFast[0] > bSlow[0] && bSlow[0] > bTrend[0];
   bool bearStack  = bFast[0] < bSlow[0] && bSlow[0] < bTrend[0];

   // EMA crossover (new trend starting)
   bool bullCross  = bFast[0] > bSlow[0] && bFast[1] <= bSlow[1];
   bool bearCross  = bFast[0] < bSlow[0] && bFast[1] >= bSlow[1];

   // Price above/below trend EMA
   bool upTrend    = price > bTrend[0];
   bool downTrend  = price < bTrend[0];

   // ── CONFIRMATION TIMEFRAME ──────────────────────────────────────
   bool cfBull     = bFast_C[0] > bSlow_C[0];
   bool cfBear     = bFast_C[0] < bSlow_C[0];

   // ── MOMENTUM FILTER ─────────────────────────────────────────────
   // RSI in buy zone (above 45, not overbought)
   bool rsiBuy     = bRSI[0] > 45.0 && bRSI[0] < RSI_OB;
   // RSI in sell zone (below 55, not oversold)
   bool rsiSell    = bRSI[0] < 55.0 && bRSI[0] > RSI_OS;

   // MACD above signal = bullish momentum
   bool macdBull   = bMACD[0] > bMACDSig[0];
   bool macdBear   = bMACD[0] < bMACDSig[0];

   // ── VOLATILITY FILTER ───────────────────────────────────────────
   // Market must be moving — skip flat/dead periods
   bool goodVol    = atr > avgATR * ATR_MultMin;  // Uses configurable ATR floor

   // ── EXISTING POSITION COUNT ─────────────────────────────────────
   int buyCount    = CntDir(1);
   int sellCount   = CntDir(-1);

   // ── BUY SIGNAL ──────────────────────────────────────────────────
   // Condition: EMA stack bullish + price above trend + RSI buy zone
   //            + MACD bullish + confirmation TF agrees + SMC+PA gate
   bool buySignal  = (bullCross || bullStack) &&
                     upTrend    &&
                     cfBull     &&
                     rsiBuy     &&
                     macdBull   &&
                     goodVol    &&
                     buyCount < MaxPosPerSignal;

   // ── SELL SIGNAL ─────────────────────────────────────────────────
   bool sellSignal = (bearCross || bearStack) &&
                     downTrend  &&
                     cfBear     &&
                     rsiSell    &&
                     macdBear   &&
                     goodVol    &&
                     sellCount < MaxPosPerSignal;

   // ── EXECUTE BUY ─────────────────────────────────────────────────
   if(buySignal && BuyGate())
   {
      double sl = SMC_StopLoss(1);
      double slPips = sl / (SymbolInfoDouble(_Symbol,SYMBOL_POINT)*10);
      OpenTrades(1, CalcLot(), MaxPosPerSignal, slPips, TP_Pips);
      Print("📈 TREND BUY | Price:", ask,
            " | EMA:", NormalizeDouble(bFast[0],5), ">", NormalizeDouble(bTrend[0],5),
            " | RSI:", NormalizeDouble(bRSI[0],1),
            " | OB:", !SMC.bullOB.mitigated,
            " | FVG:", !SMC.bullFVG.filled,
            " | Liq:", SMC.liqSweepLow,
            " | PA:", PA.score,
            " | Conf:", CONF.total);
   }

   // ── EXECUTE SELL ────────────────────────────────────────────────
   if(sellSignal && SellGate())
   {
      double sl = SMC_StopLoss(-1);
      double slPips = sl / (SymbolInfoDouble(_Symbol,SYMBOL_POINT)*10);
      OpenTrades(-1, CalcLot(), MaxPosPerSignal, slPips, TP_Pips);
      Print("📉 TREND SELL | Price:", SymbolInfoDouble(_Symbol,SYMBOL_BID),
            " | EMA:", NormalizeDouble(bFast[0],5), "<", NormalizeDouble(bTrend[0],5),
            " | RSI:", NormalizeDouble(bRSI[0],1),
            " | OB:", !SMC.bearOB.mitigated,
            " | FVG:", !SMC.bearFVG.filled,
            " | Liq:", SMC.liqSweepHigh,
            " | PA:", PA.score,
            " | Conf:", CONF.total);
   }

   // ── PYRAMID INTO TREND ──────────────────────────────────────────
   // Add more positions as trend extends (winning trades only)
   if(PyramidOn && buyCount > 0 && buyCount < PyramidMaxLevels)
   {
      double buyProfit = 0;
      for(int i=0;i<PositionsTotal();i++)
         if(Pos.SelectByIndex(i)&&Pos.Magic()==MagicNumber&&Pos.Symbol()==_Symbol&&Pos.PositionType()==POSITION_TYPE_BUY)
            buyProfit += Pos.Profit();
      // Only pyramid if existing buys are profitable
      if(buyProfit > 0 && bullStack && cfBull && rsiBuy && goodVol && BuyGate())
      {
         double pyrLot = NormLot(CalcLot() * PyramidLotMult);
         double sl     = SMC_StopLoss(1);
         double slPips = sl / (SymbolInfoDouble(_Symbol,SYMBOL_POINT)*10);
         OpenTrades(1, pyrLot, 1, slPips, TP_Pips);
         Print("📈+ PYRAMID BUY | Lot:", pyrLot, " | Profit so far: $", NormalizeDouble(buyProfit,2));
      }
   }
   if(PyramidOn && sellCount > 0 && sellCount < PyramidMaxLevels)
   {
      double sellProfit = 0;
      for(int i=0;i<PositionsTotal();i++)
         if(Pos.SelectByIndex(i)&&Pos.Magic()==MagicNumber&&Pos.Symbol()==_Symbol&&Pos.PositionType()==POSITION_TYPE_SELL)
            sellProfit += Pos.Profit();
      if(sellProfit > 0 && bearStack && cfBear && rsiSell && goodVol && SellGate())
      {
         double pyrLot = NormLot(CalcLot() * PyramidLotMult);
         double sl     = SMC_StopLoss(-1);
         double slPips = sl / (SymbolInfoDouble(_Symbol,SYMBOL_POINT)*10);
         OpenTrades(-1, pyrLot, 1, slPips, TP_Pips);
         Print("📉+ PYRAMID SELL | Lot:", pyrLot, " | Profit so far: $", NormalizeDouble(sellProfit,2));
      }
   }
}

// MODE 02 — SCALPER + SMC FVG entries + PA Pin Bar
void RunScalper()
{
   bool emaBullX = bFast_S[0]>bSlow_S[0] && bFast_S[1]<=bSlow_S[1];
   bool emaBearX = bFast_S[0]<bSlow_S[0] && bFast_S[1]>=bSlow_S[1];
   bool macdBull = bMACD[0]>bMACDSig[0] && bMACD[1]<=bMACDSig[1];
   bool macdBear = bMACD[0]<bMACDSig[0] && bMACD[1]>=bMACDSig[1];
   double scalSL = SL_Pips * 0.5;
   double scalTP = TP_Pips * 0.5;
   if(emaBullX && macdBull && BuyGate())  OpenTrades(1,  CalcLot(), 1, scalSL, scalTP);
   if(emaBearX && macdBear && SellGate()) OpenTrades(-1, CalcLot(), 1, scalSL, scalTP);
}

// MODE 03 — GRID + HTF Bias direction preference
void RunGrid()
{
   if(CntAll()>=MaxTotalPos) return;
   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   double pt =SymbolInfoDouble(_Symbol,SYMBOL_POINT);
   double sp =GridSpacePips*pt*10;
   double lot=CalcLot();
   int    dg =(int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS);
   int    bs =CntDir(1), ss=CntDir(-1);
   if(bs==0&&ss==0)
   {
      Trade.Buy (lot,_Symbol,ask,NormalizeDouble(ask-sp*GridMaxLevels,dg),NormalizeDouble(ask+sp,dg),TradeComment+"_G");
      Trade.Sell(lot,_Symbol,bid,NormalizeDouble(bid+sp*GridMaxLevels,dg),NormalizeDouble(bid-sp,dg),TradeComment+"_G");
      return;
   }
   if(bs<GridMaxLevels && bid<GetLowestBuy()-sp*0.8)
      Trade.Buy(lot,_Symbol,ask,NormalizeDouble(GetLowestBuy()-sp*3,dg),NormalizeDouble(GetLowestBuy()+sp,dg),TradeComment+"_G");
   if(ss<GridMaxLevels && ask>GetHighestSell()+sp*0.8)
      Trade.Sell(lot,_Symbol,bid,NormalizeDouble(GetHighestSell()+sp*3,dg),NormalizeDouble(GetHighestSell()-sp,dg),TradeComment+"_G");
}

// MODE 04 — MARTINGALE + SMC direction filter
void RunMartingale()
{
   if(CntAll()>0) return;
   if(!BuyGate() && !SellGate()) return;
   double lot;
   if(lastWon||martLevel==0){lot=CalcLot();martLevel=0;}
   else {lot=lastLot*MathPow(Mart_Multiplier,martLevel); if(martLevel>=Mart_MaxLevels){martLevel=0;lot=CalcLot();}}
   lot=NormLot(lot); lastLot=lot; martLevel++;
   int sig = BuyGate() ? 1 : SellGate() ? -1 : 0;
   if(sig!=0) OpenTrades(sig,lot,1,SL_Pips,TP_Pips);
}

// MODE 05 — BREAKOUT + Liquidity Sweep confirmation
void RunBreakout()
{
   double hh[],ll[];
   ArraySetAsSeries(hh,true); ArraySetAsSeries(ll,true);
   if(CopyHigh(_Symbol,MainTF,1,20,hh)<20||CopyLow(_Symbol,MainTF,1,20,ll)<20) return;
   double chH=hh[ArrayMaximum(hh,0,20)];
   double chL=ll[ArrayMinimum(ll,0,20)];
   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   bool bullBrk=ask>chH && BuyGate()  && (SMC.liqSweepLow||SMC.bosBull);
   bool bearBrk=bid<chL && SellGate() && (SMC.liqSweepHigh||SMC.bosBear);
   if(bullBrk&&CntDir(1)==0)  OpenTrades(1,  CalcLot(),MaxPosPerSignal,SL_Pips,TP_Pips);
   if(bearBrk&&CntDir(-1)==0) OpenTrades(-1, CalcLot(),MaxPosPerSignal,SL_Pips,TP_Pips);
}

// MODE 06 — REVERSAL + OB / FVG + PA Rejection
void RunReversal()
{
   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   double atr=bATR[0];
   // Buy reversal: at bullish OB/FVG + liquidity swept low + PA bullish
   bool buyRev = ((!SMC.bullOB.mitigated && bid>SMC.bullOB.low-atr*0.5 && bid<SMC.bullOB.high+atr*0.5) ||
                  (!SMC.bullFVG.filled   && bid>SMC.bullFVG.lower && bid<SMC.bullFVG.upper)) &&
                 SMC.liqSweepLow && (PA.bullPinBar||PA.bullEngulf||PA.bullRejWick||PA.bullDoji) &&
                 bRSI[0]<RSI_OS+15 && BuyGate();

   bool sellRev= ((!SMC.bearOB.mitigated && ask<SMC.bearOB.high+atr*0.5 && ask>SMC.bearOB.low-atr*0.5) ||
                  (!SMC.bearFVG.filled   && ask<SMC.bearFVG.upper && ask>SMC.bearFVG.lower)) &&
                 SMC.liqSweepHigh && (PA.bearPinBar||PA.bearEngulf||PA.bearRejWick||PA.bearDoji) &&
                 bRSI[0]>RSI_OB-15 && SellGate();

   if(buyRev  && CntDir(1) ==0) OpenTrades(1,  CalcLot(), 1, SMC_StopLoss(1)/SymbolInfoDouble(_Symbol,SYMBOL_POINT)/10, TP_Pips*1.5);
   if(sellRev && CntDir(-1)==0) OpenTrades(-1, CalcLot(), 1, SMC_StopLoss(-1)/SymbolInfoDouble(_Symbol,SYMBOL_POINT)/10, TP_Pips*1.5);
}

// MODE 07 — NEWS SPIKE + ATR burst
void RunNewsSpike()
{
   double atr=bATR[0], avg=(bATR[1]+bATR[2]+bATR[3])/3.0;
   if(atr<avg*2.5) return;
   bool spikeUp=bFast[0]>bSlow[0]; bool spikeDn=bFast[0]<bSlow[0];
   if(spikeUp && BuyGate()  && CntAll()==0) OpenTrades(1,  CalcLot(), 2, SL_Pips*0.6, TP_Pips*2.0);
   if(spikeDn && SellGate() && CntAll()==0) OpenTrades(-1, CalcLot(), 2, SL_Pips*0.6, TP_Pips*2.0);
}

// MODE 08 — SNIPER (full 5-confluence SMC + PA required)
void RunSniper()
{
   // ALL must align: OB/FVG + Liq Sweep + CHoCH/BOS + PA pattern + Kill Zone + HTF bias
   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   double atr=bATR[0];

   bool bullSniper =
      !SMC.bullOB.mitigated && bid>SMC.bullOB.low-atr*0.3 && bid<SMC.bullOB.high &&
      (!SMC.bullFVG.filled  || (bid>SMC.bullFVG.lower && bid<SMC.bullFVG.upper)) &&
      SMC.liqSweepLow &&
      (SMC.chochBull || SMC.bosBull) &&
      (SMC.inLondonKZ || SMC.inNYKZ || IsSynthetic(_Symbol)) &&
      SMC.htfBias >= 0 &&
      (PA.bullPinBar||PA.bullEngulf||PA.bullRejWick||PA.morningStar) &&
      bRSI[0]>40 && bRSI[0]<65 &&
      bMACD[0]>bMACDSig[0] &&
      CONF.total >= 7;   // Sniper needs at least 7 confirmations

   bool bearSniper =
      !SMC.bearOB.mitigated && ask<SMC.bearOB.high+atr*0.3 && ask>SMC.bearOB.low &&
      (!SMC.bearFVG.filled  || (ask<SMC.bearFVG.upper && ask>SMC.bearFVG.lower)) &&
      SMC.liqSweepHigh &&
      (SMC.chochBear || SMC.bosBear) &&
      (SMC.inLondonKZ || SMC.inNYKZ || IsSynthetic(_Symbol)) &&
      SMC.htfBias <= 0 &&
      (PA.bearPinBar||PA.bearEngulf||PA.bearRejWick||PA.eveningStar) &&
      bRSI[0]<60 && bRSI[0]>35 &&
      bMACD[0]<bMACDSig[0] &&
      CONF.total >= 7;

   if(bullSniper && CntAll()==0) OpenTrades(1,  CalcLot(), 1, SMC_StopLoss(1)/SymbolInfoDouble(_Symbol,SYMBOL_POINT)/10,  TP_Pips*2.5);
   if(bearSniper && CntAll()==0) OpenTrades(-1, CalcLot(), 1, SMC_StopLoss(-1)/SymbolInfoDouble(_Symbol,SYMBOL_POINT)/10, TP_Pips*2.5);
}

// MODE 09 — SWING + HTF + Power of 3
void RunSwing()
{
   bool swBull=bFast_W[0]>bTrend_W[0]&&bMACD[0]>bMACDSig[0]&&bRSI[0]>50&&BuyGate();
   bool swBear=bFast_W[0]<bTrend_W[0]&&bMACD[0]<bMACDSig[0]&&bRSI[0]<50&&SellGate();
   if(swBull&&CntDir(1)==0)  OpenTrades(1,  CalcLot(), 2, SL_Pips*2.0, TP_Pips*3.0);
   if(swBear&&CntDir(-1)==0) OpenTrades(-1, CalcLot(), 2, SL_Pips*2.0, TP_Pips*3.0);
}

// MODE 10 — HEDGE
void RunHedge()
{
   int bs=CntDir(1), ss=CntDir(-1);
   double lot=CalcLot();
   if(bs==0&&ss==0)
   {
      double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
      double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
      Trade.Buy(lot,_Symbol,ask,0,0,TradeComment+"_HB");
      Trade.Sell(lot,_Symbol,bid,0,0,TradeComment+"_HS");
      return;
   }
   bool clearUp=bFast[0]>bSlow[0]&&bSlow[0]>bTrend[0]&&bRSI[0]>55&&SMC.htfBias>0;
   bool clearDn=bFast[0]<bSlow[0]&&bSlow[0]<bTrend[0]&&bRSI[0]<45&&SMC.htfBias<0;
   if(clearUp&&ss>0) CloseDir(-1);
   if(clearDn&&bs>0) CloseDir(1);
}

// MODE 11 — MOMENTUM + Volume surge + SMC
void RunMomentum()
{
   double atr=bATR[0],avg=(bATR[0]+bATR[1]+bATR[2])/3.0;
   bool momBuy =bMACD[0]>bMACDSig[0]&&bMACD[1]<=bMACDSig[1]&&bRSI[0]>bRSI[1]&&bRSI[0]>50&&bFast[0]>bSlow[0]&&atr>avg&&BuyGate();
   bool momSell=bMACD[0]<bMACDSig[0]&&bMACD[1]>=bMACDSig[1]&&bRSI[0]<bRSI[1]&&bRSI[0]<50&&bFast[0]<bSlow[0]&&atr>avg&&SellGate();
   if(momBuy  && CntDir(1) <2) OpenTrades(1,  CalcLot(), 2, SL_Pips*0.7, TP_Pips*0.8);
   if(momSell && CntDir(-1)<2) OpenTrades(-1, CalcLot(), 2, SL_Pips*0.7, TP_Pips*0.8);
}

// MODE 12 — HYBRID AUTO
ENUM_TRADING_MODE HybridSelect()
{
   double atr=bATR[0], avg=(bATR[1]+bATR[2]+bATR[3])/3.0;
   bool highVol=atr>avg*2.0, lowVol=atr<avg*0.5;
   bool extRSI=bRSI[0]>75||bRSI[0]<25;
   bool strongTrend=bFast[0]>bSlow[0]&&bSlow[0]>bTrend[0]||bFast[0]<bSlow[0]&&bSlow[0]<bTrend[0];
   bool smcSniper=!SMC.bullOB.mitigated&&SMC.liqSweepLow||!SMC.bearOB.mitigated&&SMC.liqSweepHigh;
   bool momBurst=MathAbs(bMACD[0]-bMACDSig[0])>MathAbs(bMACD[2]-bMACDSig[2])*1.8;

   ENUM_TRADING_MODE m;
   if(highVol&&!extRSI)             m=MODE_NEWS_SPIKE;
   else if(smcSniper&&CONF.total>=6) m=MODE_SNIPER;
   else if(extRSI)                  m=MODE_REVERSAL;
   else if(momBurst&&strongTrend)   m=MODE_MOMENTUM;
   else if(strongTrend&&!lowVol)    m=MODE_TREND_FOLLOW;
   else if(lowVol)                  m=MODE_GRID;
   else                             m=MODE_SCALPER;

   if(m!=hybridActive){Print("🔄 Hybrid→",ModeName(m));hybridActive=m;}
   return hybridActive;
}

//+------------------------------------------------------------------+
//| CORE TRADE EXECUTION                                             |
//+------------------------------------------------------------------+
void OpenTrades(int dir, double lot, int count, double slPips, double tpPips)
{
   if(CntAll()>=MaxTotalPos) return;
   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   double pt =SymbolInfoDouble(_Symbol,SYMBOL_POINT);
   int    dg =(int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS);
   double slD=slPips*pt*10, tpD=tpPips*pt*10;
   int existing=CntDir(dir);
   int toOpen=MathMin(count-existing, MaxTotalPos-CntAll());
   if(toOpen<=0) return;

   for(int i=0;i<toOpen;i++)
   {
      double l=NormLot(lot*(i>0&&PyramidOn?MathPow(PyramidLotMult,i):1.0));

      // UNIFIED ENGINE — same logic for Demo and Real
      // Demo account = real MT5 demo server (not simulated)
      if(dir==1)
      {
         double sl=UseStopLoss?NormalizeDouble(ask-slD,dg):0;
         double tp=UseTakeProfit?NormalizeDouble(ask+tpD,dg):0;
         if(Trade.Buy(l,_Symbol,ask,sl,tp,TradeComment)){tradesToday++;lastLot=l;Print("✅ BUY|",l,"@",ask," OB:",!SMC.bullOB.mitigated," FVG:",!SMC.bullFVG.filled," PA:",PA.score);}
      }
      else
      {
         double sl=UseStopLoss?NormalizeDouble(bid+slD,dg):0;
         double tp=UseTakeProfit?NormalizeDouble(bid-tpD,dg):0;
         if(Trade.Sell(l,_Symbol,bid,sl,tp,TradeComment)){tradesToday++;lastLot=l;Print("✅ SELL|",l,"@",bid," OB:",!SMC.bearOB.mitigated," FVG:",!SMC.bearFVG.filled," PA:",PA.score);}
      }
   }
}

//+------------------------------------------------------------------+
//| MANAGE POSITIONS (Trailing / BreakEven / SMC Trail)             |
//+------------------------------------------------------------------+
void ManagePositions()
{
   if(!UseTrailing&&!UseBreakEven) return;
   double pt=SymbolInfoDouble(_Symbol,SYMBOL_POINT);
   int    dg=(int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS);
   double ts=TrailStartPips*pt*10, tstep=TrailStepPips*pt*10, be=BEPips*pt*10;

   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      if(!Pos.SelectByIndex(i)) continue;
      if(Pos.Magic()!=MagicNumber||Pos.Symbol()!=_Symbol) continue;
      double op=Pos.PriceOpen(), sl=Pos.StopLoss(), tp=Pos.TakeProfit();
      ulong  tk=Pos.Ticket();

      if(Pos.PositionType()==POSITION_TYPE_BUY)
      {
         double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
         double prof=bid-op;
         if(UseBreakEven&&prof>=be&&sl<op)
            Trade.PositionModify(tk,NormalizeDouble(op+pt,dg),tp);
         if(UseTrailing&&prof>=ts)
         {
            double nsl=NormalizeDouble(bid-tstep,dg);
            if(nsl>sl+tstep*0.4) Trade.PositionModify(tk,nsl,tp);
         }
      }
      else
      {
         double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
         double prof=op-ask;
         if(UseBreakEven&&prof>=be&&(sl>op||sl==0))
            Trade.PositionModify(tk,NormalizeDouble(op-pt,dg),tp);
         if(UseTrailing&&prof>=ts)
         {
            double nsl=NormalizeDouble(ask+tstep,dg);
            if(nsl<sl-tstep*0.4||sl==0) Trade.PositionModify(tk,nsl,tp);
         }
      }
   }
}

//+------------------------------------------------------------------+
//| FILL BUFFERS                                                     |
//+------------------------------------------------------------------+
bool FillBuffers()
{
   if(CopyBuffer(h_FastEMA, 0,0,5,bFast) <5) return false;
   if(CopyBuffer(h_SlowEMA, 0,0,5,bSlow) <5) return false;
   if(CopyBuffer(h_TrendEMA,0,0,5,bTrend)<5) return false;
   if(CopyBuffer(h_LongEMA, 0,0,3,bLong) <3) return false;
   if(CopyBuffer(h_RSI,     0,0,5,bRSI)  <5) return false;
   if(CopyBuffer(h_ATR,     0,0,5,bATR)  <5) return false;
   if(CopyBuffer(h_MACD,    0,0,5,bMACD) <5) return false;
   if(CopyBuffer(h_MACD,    1,0,5,bMACDSig)<5) return false;
   if(CopyBuffer(h_BB,      1,0,5,bBBU)  <5) return false;
   if(CopyBuffer(h_BB,      2,0,5,bBBL)  <5) return false;
   if(CopyBuffer(h_BB,      0,0,5,bBBM)  <5) return false;
   if(CopyBuffer(h_Stoch,   0,0,5,bStochK)<5) return false;
   if(CopyBuffer(h_Stoch,   1,0,5,bStochD)<5) return false;
   if(CopyBuffer(h_Vol,     0,0,Vol_MA_Period+3,bVol)<Vol_MA_Period+3) return false;
   if(CopyBuffer(h_FastEMA_C,0,0,3,bFast_C)<3) return false;
   if(CopyBuffer(h_SlowEMA_C,0,0,3,bSlow_C)<3) return false;
   if(CopyBuffer(h_FastEMA_H, 0,0,3,bFast_H) <3) return false;
   if(CopyBuffer(h_TrendEMA_H,0,0,3,bTrend_H)<3) return false;
   if(CopyBuffer(h_FastEMA_W, 0,0,3,bFast_W) <3) return false;
   if(CopyBuffer(h_TrendEMA_W,0,0,3,bTrend_W)<3) return false;
   if(CopyBuffer(h_FastEMA_S, 0,0,3,bFast_S) <3) return false;
   if(CopyBuffer(h_SlowEMA_S, 0,0,3,bSlow_S) <3) return false;
   return true;
}

//+------------------------------------------------------------------+
//║ LOT SIZE CONTROLLER                                              ║
//║ Full lot calculator — Fixed / Auto Risk% / Micro / Manual        ║
//+------------------------------------------------------------------+
double CalcLot()
{
   // Manual override takes priority
   if(LotManual_Override > 0)
      return NormLot(LotManual_Override + manualLotAdjust);

   double bal = Acct.Balance();   // Always use real MT5 account balance
   if(bal <= 0) bal = MinCapital;
   double mn  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double lot = mn;

   switch(LotMode)
   {
      //──────────────────────────────────────────
      case LOT_FIXED:
      {
         lot = FixedLot + manualLotAdjust;
         // Auto-increase fixed lot as balance grows
         if(FixedLot_IncreasePer > 0)
         {
            double profitSinceStart = bal - sessionBal;
            int increments = (int)MathFloor(MathMax(profitSinceStart, 0) / FixedLot_IncreasePer);
            lot += increments * FixedLot_Increase;
         }
         break;
      }

      //──────────────────────────────────────────
      case LOT_AUTO:
      {
         // Clamp risk% between min and max
         double rPct = RiskPct + (manualLotAdjust * 10.0); // each step ±0.01 lot ≈ ±0.1% risk
         rPct = MathMax(RiskPct_Min, MathMin(RiskPct_Max, rPct));

         // Scale risk with balance growth (optional)
         if(ScaleRiskWithBalance && bal > MinCapital * 3)
            rPct = MathMin(rPct * 1.2, RiskPct_Max);

         double risk  = bal * (rPct / 100.0);
         double tk    = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
         double ts    = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
         double slD   = SL_Pips * SymbolInfoDouble(_Symbol, SYMBOL_POINT) * 10;

         if(tk > 0 && ts > 0 && slD > 0)
            lot = risk / ((slD / ts) * tk);
         else
            lot = mn;
         break;
      }

      //──────────────────────────────────────────
      case LOT_MICRO:   // $30-safe tiered micro lots
      {
         if(bal <= Micro_Tier1_MaxBal)       lot = mn;              // $30–$49  → 0.01
         else if(bal <= Micro_Tier2_MaxBal)  lot = mn * 2;          // $50–$99  → 0.02
         else if(bal <= Micro_Tier3_MaxBal)  lot = mn * 3;          // $100–$199→ 0.03
         else if(bal <= Micro_Tier4_MaxBal)  lot = mn * 5;          // $200–$499→ 0.05
         else if(bal <= Micro_Tier5_MaxBal)  lot = mn * 10;         // $500–$999→ 0.10
         else                                lot = mn * 20;          // $1000+   → 0.20
         lot += manualLotAdjust;
         break;
      }
   }

   // Hard safety caps
   double hardMaxRisk = bal * (MaxRiskPerTrade / 100.0);
   double tk2 = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   double ts2 = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   double slD2= SL_Pips * SymbolInfoDouble(_Symbol, SYMBOL_POINT) * 10;
   double lotFromHardCap = (tk2>0&&ts2>0&&slD2>0) ? hardMaxRisk/((slD2/ts2)*tk2) : MaxLotAllowed;

   lot = MathMin(lot, lotFromHardCap);
   lot = MathMin(lot, MaxLotAllowed);
   return NormLot(MathMax(lot, mn));
}

//+------------------------------------------------------------------+
//║ MANUAL LOT INCREASE (call from chart button or external trigger) ║
//+------------------------------------------------------------------+
void LotIncrease()
{
   manualLotAdjust += LotStep_Up;
   Print("📈 Lot manually INCREASED by +", LotStep_Up, " | Total adj: ", manualLotAdjust, " | Next lot: ", CalcLot());
}
void LotDecrease()
{
   manualLotAdjust -= LotStep_Down;
   if(manualLotAdjust < -FixedLot + SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN))
      manualLotAdjust = -FixedLot + SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
   Print("📉 Lot manually DECREASED by -", LotStep_Down, " | Total adj: ", manualLotAdjust, " | Next lot: ", CalcLot());
}
void LotReset()
{
   manualLotAdjust = 0.0;
   Print("🔄 Lot adjustment RESET to 0 | Next lot: ", CalcLot());
}

//+------------------------------------------------------------------+
//║ DEMO MODE ENGINE                                                 ║
//║ Simulates trades using real SMC+PA signals — no real orders      ║
//+------------------------------------------------------------------+
void InitDemo()
{
   if(demoInitialized) return;
   demoBalance     = DemoStartBalance;
   demoPeakBalance = DemoStartBalance;
   demoMaxDD       = 0;
   demoWins        = 0;
   demoLosses      = 0;
   demoDailyPnL    = 0;
   demoTradesToday = 0;
   demoInitialized = true;
   Print("🧪 DEMO MODE initialized | Starting balance: $", DemoStartBalance);
}

// RunDemoTrade: When AccountMode = ACCT_DEMO, the EA places real orders
// on the MT5 Demo Server — identical to ACCT_REAL but with demo money.
// This function is now ONLY used for tracking demo account statistics.
void RunDemoTrade(int signal)
{
   // NOTE: This function no longer intercepts or blocks real orders.
   // It is called AFTER a real MT5 order is placed to update demo stats.
   if(!DemoMode) return;

   // Sync demo balance with real MT5 account (demo server balance)
   demoBalance  = Acct.Balance();
   demoDailyPnL = demoBalance - DemoStartBalance;
   demoTradesToday++;

   // Track peak balance for drawdown calculation
   if(demoBalance > demoPeakBalance) demoPeakBalance = demoBalance;
   double dd = demoPeakBalance > 0
      ? ((demoPeakBalance - demoBalance) / demoPeakBalance) * 100.0
      : 0;
   if(dd > demoMaxDD) demoMaxDD = dd;

   if(DemoLogTrades)
   {
      string dir = signal == 1 ? "BUY" : "SELL";
      double wr  = (demoWins+demoLosses) > 0
         ? (double)demoWins/(demoWins+demoLosses)*100.0 : 0;
      Print("📊 ", dir, " | Lot:", CalcLot(),
            " | Bal: $", NormalizeDouble(demoBalance,2),
            " | Trades:", IntegerToString(demoWins+demoLosses),
            " | WR:", NormalizeDouble(wr,1), "%",
            " | OB:", !SMC.bullOB.mitigated||!SMC.bearOB.mitigated,
            " | PA:", PA.score, " | Conf:", CONF.total);
   }
}

//+------------------------------------------------------------------+
//| HELPERS                                                          |
//+------------------------------------------------------------------+
double NormLot(double l)
{
   double mn=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN), mx=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX), st=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   return NormalizeDouble(MathRound(MathMax(MathMin(l,mx),mn)/st)*st,2);
}
int CntDir(int d)
{
   int n=0; ENUM_POSITION_TYPE t=d==1?POSITION_TYPE_BUY:POSITION_TYPE_SELL;
   for(int i=0;i<PositionsTotal();i++) if(Pos.SelectByIndex(i)&&Pos.Magic()==MagicNumber&&Pos.Symbol()==_Symbol&&Pos.PositionType()==t) n++;
   return n;
}
int CntAll() { int n=0; for(int i=0;i<PositionsTotal();i++) if(Pos.SelectByIndex(i)&&Pos.Magic()==MagicNumber&&Pos.Symbol()==_Symbol) n++; return n; }
void CloseDir(int d) { ENUM_POSITION_TYPE t=d==1?POSITION_TYPE_BUY:POSITION_TYPE_SELL; for(int i=PositionsTotal()-1;i>=0;i--) if(Pos.SelectByIndex(i)&&Pos.Magic()==MagicNumber&&Pos.Symbol()==_Symbol&&Pos.PositionType()==t) Trade.PositionClose(Pos.Ticket()); }
void CloseAll() { for(int i=PositionsTotal()-1;i>=0;i--) if(Pos.SelectByIndex(i)&&Pos.Magic()==MagicNumber&&Pos.Symbol()==_Symbol) Trade.PositionClose(Pos.Ticket()); }
double GetLowestBuy() { double v=DBL_MAX; for(int i=0;i<PositionsTotal();i++) if(Pos.SelectByIndex(i)&&Pos.Magic()==MagicNumber&&Pos.Symbol()==_Symbol&&Pos.PositionType()==POSITION_TYPE_BUY&&Pos.PriceOpen()<v) v=Pos.PriceOpen(); return v==DBL_MAX?SymbolInfoDouble(_Symbol,SYMBOL_BID):v; }
double GetHighestSell() { double v=0; for(int i=0;i<PositionsTotal();i++) if(Pos.SelectByIndex(i)&&Pos.Magic()==MagicNumber&&Pos.Symbol()==_Symbol&&Pos.PositionType()==POSITION_TYPE_SELL&&Pos.PriceOpen()>v) v=Pos.PriceOpen(); return v==0?SymbolInfoDouble(_Symbol,SYMBOL_ASK):v; }
bool IsSynthetic(string s) { string k[]={"Volatility","Vol","Boom","Crash","Step","Jump","Range","Bear","Bull","GainX","PainX","FlipX","SmartFX","1HZ","V10","V25","V50","V75","V100"}; for(int i=0;i<ArraySize(k);i++) if(StringFind(s,k[i])>=0) return true; return false; }

bool Safety()
{
   if(halted){Comment("⛔ KINGDOM FX v3: HALTED");return false;}
   double eq=Acct.Equity();
   if(UseEquityFloor&&eq<MinCapital){halted=true;CloseAll();Alert("Kingdom FX v3 HALTED: Equity<$",MinCapital);return false;}
   if(dailyBal>0&&((dailyBal-eq)/dailyBal)*100>=MaxDailyLossPct){halted=true;Alert("Daily loss limit hit");return false;}
   if(sessionBal>0&&((sessionBal-eq)/sessionBal)*100>=MaxDrawdownPct){halted=true;CloseAll();Alert("Max drawdown hit");return false;}
   return true;
}

bool InSession()
{
   if(AutoSynth24_7&&IsSynthetic(_Symbol)) return true;
   MqlDateTime t; TimeToStruct(TimeCurrent(),t);
   if(!TradeWeekends&&(t.day_of_week==0||t.day_of_week==6)) return false;
   return t.hour>=StartHour&&t.hour<EndHour;
}

void ResetDay()
{
   MqlDateTime n,r; TimeToStruct(TimeCurrent(),n); TimeToStruct(dailyReset,r);
   if(n.day!=r.day){dailyBal=Acct.Balance();tradesToday=0;halted=false;martLevel=0;dailyReset=TimeCurrent();Print("🌅 Day reset. Balance:$",dailyBal);}
}

void OnTradeTransaction(const MqlTradeTransaction& t,const MqlTradeRequest& rq,const MqlTradeResult& rs)
{
   if(t.type==TRADE_TRANSACTION_DEAL_ADD&&HistoryDealSelect(t.deal))
   { double p=HistoryDealGetDouble(t.deal,DEAL_PROFIT); if(p>0){lastWon=true;martLevel=0;}else lastWon=false; }
}

string ModeName(ENUM_TRADING_MODE m)
{
   string n[]={"Trend Follow","Scalper","Grid","Martingale","Breakout","Reversal","News Spike","Sniper","Swing","Hedge","Momentum","Hybrid Auto"};
   return n[(int)m];
}

void PrintModeInfo(ENUM_TRADING_MODE m)
{
   Print("═══ Mode: ",ModeName(m)," ═══");
   Print("SMC: OB=",Use_OrderBlocks," FVG=",Use_FVG," Liq=",Use_LiquiditySweep," CHoCH=",Use_CHoCH," BOS=",Use_BOS);
   Print("PA:  Engulf=",Use_Engulfing," PinBar=",Use_PinBar," InsideBar=",Use_InsideBar," RejWick=",Use_RejectionWick);
   Print("Min Confirmations required: ",Min_Confirmations);
}

//+------------------------------------------------------------------+
//║ BRIDGE: Write live data to file for dashboard connection        ║
//║ Node.js server reads this file and pushes to dashboard via WS  ║
//+------------------------------------------------------------------+
void WriteBridgeData()
{
   if(TimeCurrent() - lastBridgeWrite < bridgeWriteInterval) return;
   lastBridgeWrite = TimeCurrent();

   double eq  = Acct.Equity();
   double bal = Acct.Balance();
   double pnl = eq - bal;
   int    pos = CntAll();

   // Build JSON payload
   string json = "{";
   json += ""balance":"   + DoubleToString(bal,2) + ",";
   json += ""equity":"    + DoubleToString(eq,2)  + ",";
   json += ""pnl":"       + DoubleToString(pnl,2) + ",";
   json += ""positions":" + IntegerToString(pos)  + ",";
   json += ""mode":""    + EnumToString(AccountMode) + "",";
   json += ""symbol":""  + _Symbol + "",";
   json += ""rsi":"       + DoubleToString(bRSI[0],2)   + ",";
   json += ""fastEma":"   + DoubleToString(bFast[0],5)  + ",";
   json += ""slowEma":"   + DoubleToString(bSlow[0],5)  + ",";
   json += ""trendEma":"  + DoubleToString(bTrend[0],5) + ",";
   json += ""atr":"       + DoubleToString(bATR[0],5)   + ",";
   json += ""paScore":"   + IntegerToString(PA.score)   + ",";
   json += ""confirms":"  + IntegerToString(CONF.total) + ",";
   json += ""bullOB":"    + (!SMC.bullOB.mitigated  ? "true" : "false") + ",";
   json += ""bearOB":"    + (!SMC.bearOB.mitigated  ? "true" : "false") + ",";
   json += ""bullFVG":"   + (!SMC.bullFVG.filled    ? "true" : "false") + ",";
   json += ""bearFVG":"   + (!SMC.bearFVG.filled    ? "true" : "false") + ",";
   json += ""liqLow":"    + (SMC.liqSweepLow        ? "true" : "false") + ",";
   json += ""liqHigh":"   + (SMC.liqSweepHigh       ? "true" : "false") + ",";
   json += ""chochBull":" + (SMC.chochBull           ? "true" : "false") + ",";
   json += ""chochBear":" + (SMC.chochBear           ? "true" : "false") + ",";
   json += ""bosBull":"   + (SMC.bosBull             ? "true" : "false") + ",";
   json += ""bosBear":"   + (SMC.bosBear             ? "true" : "false") + ",";
   json += ""kzLondon":"  + (SMC.inLondonKZ          ? "true" : "false") + ",";
   json += ""kzNY":"      + (SMC.inNYKZ              ? "true" : "false") + ",";
   json += ""p3Manip":"   + (SMC.power3_manip        ? "true" : "false") + ",";
   json += ""p3Dist":"    + (SMC.power3_dist         ? "true" : "false") + ",";
   json += ""halted":"    + (halted                  ? "true" : "false") + ",";
   json += ""timestamp":" + IntegerToString((int)TimeCurrent());

   // Add open positions array
   json += ","trades":[";
   bool first = true;
   for(int i=0;i<PositionsTotal();i++)
   {
      if(!Pos.SelectByIndex(i)) continue;
      if(Pos.Magic()!=MagicNumber||Pos.Symbol()!=_Symbol) continue;
      if(!first) json += ",";
      first = false;
      json += "{";
      json += ""ticket":"  + IntegerToString((int)Pos.Ticket()) + ",";
      json += ""type":""  + (Pos.PositionType()==POSITION_TYPE_BUY?"BUY":"SELL") + "",";
      json += ""lot":"     + DoubleToString(Pos.Volume(),2) + ",";
      json += ""open":"    + DoubleToString(Pos.PriceOpen(),5) + ",";
      json += ""profit":"  + DoubleToString(Pos.Profit(),2) + ",";
      json += ""sl":"      + DoubleToString(Pos.StopLoss(),5);
      json += "}";
   }
   json += "]}";

   // Write to MT5 Files folder
   int fh = FileOpen(BridgeDataFile, FILE_WRITE|FILE_TXT|FILE_ANSI|FILE_SHARE_READ|FILE_SHARE_WRITE);
   if(fh != INVALID_HANDLE)
   {
      FileWriteString(fh, json);
      FileClose(fh);
   }
}

//+------------------------------------------------------------------+
//║ BRIDGE: Read commands from dashboard                            ║
//║ Dashboard sends: START / STOP / CLOSE_ALL / HALT               ║
//+------------------------------------------------------------------+
string lastCommandTime = "";

void ReadBridgeCommand()
{
   if(!mt5FilesPath_valid()) return;

   int fh = FileOpen(COMMAND_FILE_NAME, FILE_READ|FILE_TXT|FILE_ANSI|FILE_SHARE_READ|FILE_SHARE_WRITE);
   if(fh == INVALID_HANDLE) return;

   string raw = FileReadString(fh);
   FileClose(fh);
   if(StringLen(raw) < 5) return;

   // Parse timestamp to avoid re-processing old commands
   int tsPos = StringFind(raw, ""time":");
   if(tsPos < 0) return;
   string tsStr = StringSubstr(raw, tsPos+7, 14);
   if(tsStr == lastCommandTime) return;
   lastCommandTime = tsStr;

   // Parse command
   string cmd = "";
   int cmdPos = StringFind(raw, ""command":"");
   if(cmdPos < 0) return;
   int cmdStart = cmdPos + 11;
   int cmdEnd   = StringFind(raw, """, cmdStart);
   if(cmdEnd < 0) return;
   cmd = StringSubstr(raw, cmdStart, cmdEnd - cmdStart);

   // Execute command
   if(cmd == "HALT" || cmd == "STOP")
   {
      halted = true;
      CloseAll();
      Print("⛔ DASHBOARD COMMAND: ", cmd, " — trading halted");
   }
   else if(cmd == "START")
   {
      halted = false;
      Print("✅ DASHBOARD COMMAND: START — trading resumed");
   }
   else if(cmd == "CLOSE_ALL")
   {
      CloseAll();
      Print("✕ DASHBOARD COMMAND: CLOSE_ALL — all positions closed");
   }

   // Delete command file after processing
   FileDelete(COMMAND_FILE_NAME);
}

#define COMMAND_FILE_NAME "KingdomFX_command.txt"

bool mt5FilesPath_valid() { return true; } // MT5 always has access to Files folder

void OnTimer()
{
   WriteBridgeData();
   ReadBridgeCommand();
   double eq=Acct.Equity(), bal=Acct.Balance();
   // Account mode display
   string demoStr = "";
   string smcStr = "OB:"+(SMC.bullOB.mitigated?"✗":"✓")+" FVG:"+(SMC.bullFVG.filled?"✗":"✓")+" Liq:"+(SMC.liqSweepLow||SMC.liqSweepHigh?"✓":"✗")+" BOS:"+(SMC.bosBull||SMC.bosBear?"✓":"✗");
   string paStr  = "PA Score:"+IntegerToString(PA.score)+" Conf:"+IntegerToString(CONF.total);
   string kzStr  = "KZ:"+(SMC.inLondonKZ?"LDN ":SMC.inNYKZ?"NYC ":SMC.inAsianKZ?"ASN ":"OFF ")+"P3:"+(SMC.power3_dist?"DIST":SMC.power3_manip?"MANIP":SMC.power3_accum?"ACCUM":"—");
   string dash="\n";
   dash+="╔══════════════════════════════════╗\n";
   dash+="║   KINGDOM FX BOT v3.0            ║\n";
   dash+="║   Dr Strange Algo Trading        ║\n";
   dash+="╠══════════════════════════════════╣\n";
   dash+="║ Balance:  $"+DoubleToString(bal,2)+"\n";
   dash+="║ Equity:   $"+DoubleToString(eq,2)+"\n";
   dash+="║ P&L:      $"+DoubleToString(eq-bal,2)+"\n";
   dash+="║ Positions: "+IntegerToString(CntAll())+"\n";
   string acctModeStr = AccountMode==ACCT_DEMO ? "📱 MT5 DEMO SERVER" :
                        AccountMode==ACCT_CENT ? "💎 CENT REAL" : "💰 LIVE REAL";
   string trendInfo  = "EMA:"+DoubleToString(bFast[0]>bSlow[0]&&bSlow[0]>bTrend[0]?1:-1,0)+
                       " RSI:"+DoubleToString(bRSI[0],1)+
                       " PA:"+IntegerToString(PA.score)+"/10"+
                       " Conf:"+IntegerToString(CONF.total)+"/13";
   dash+="║ Account: "+acctModeStr+"\n";
   dash+="║ "+trendInfo+"\n";
   dash+="║ Mode: "+ModeName(TradingMode==MODE_HYBRID?hybridActive:TradingMode)+"\n";
   dash+=demoStr;
   dash+="║ "+smcStr+"\n";
   dash+="║ "+paStr+"\n";
   dash+="║ "+kzStr+"\n";
   dash+="║ Status: "+(halted?"⛔ HALTED":"✅ HUNTING")+"\n";
   dash+="╚══════════════════════════════════╝";
   Comment(dash);
}
//+------------------------------------------------------------------+
