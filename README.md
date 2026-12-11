# PulseTrade — Realtime Simulated Trading App (Flutter)

A high-density Flutter (stable channel) simulated stock trading application featuring Watchlists, a configurable Live Market Feed with interactive OHLC Candlestick Charts, a Market Buy/Sell Order Ticket, realtime Portfolio Holdings, and a Trader Profile page — powered by an in-memory mock feed and exact integer-paise arithmetic.

---

## Prerequisites

- **Flutter SDK (stable channel)** — tested on Flutter `3.50.3` / Dart `3.14.3` (`sdk: '>=3.2.0 <4.0.0'`).
- A connected target device:
  - **Android / iOS** emulator or physical device, **or**
  - **Chrome / Edge** for Flutter Web, **or**
  - **Windows / macOS / Linux** desktop (on Windows, plugin symlinks require Developer Mode enabled via `start ms-settings:developers`).

No backend, API keys, or extra setup is required.

---

## Quick Start (Run Instructions)

1. **Clone / open the project directory**

   ```bash
   cd "Flutter Developer Assignment"
   ```

2. **Install dependencies and launch**

   ```bash
   flutter pub get
   flutter run
   ```

3. **Run on a specific target (optional)**

   ```bash
   flutter devices
   flutter run -d chrome      # Web (Chrome)
   flutter run -d edge        # Web (Edge)
   flutter run -d windows     # Windows Desktop (requires Developer Mode)
   ```

   To serve Web locally on a fixed port:

   ```bash
   flutter run -d web-server --web-hostname=127.0.0.1 --web-port=8088
   ```

---

## Running Tests & Static Analysis

Run the full unit and widget test suite (17 tests):

```bash
flutter test
```

Run static analysis:

```bash
flutter analyze --no-fatal-infos
```

---

## Features Implemented

1. **Watchlist (`lib/features/watchlist/`)**
   - Create, rename, and delete multiple watchlists with inline validation.
   - Searchable stock picker covering all 10 NSE stocks (`RELIANCE`, `TCS`, `INFY`, `HDFCBANK`, `ICICIBANK`, `SBIN`, `ITC`, `LT`, `BHARTIARTL`, `AXISBANK`) plus a one-tap **Add All 10** action.
   - Drag-to-reorder stocks (`ReorderableListView.builder` keyed by `ValueKey(symbol)` so live price bindings never go stale or cross rows).
   - Remove stocks cleanly; empty states for zero watchlists and empty watchlists.
   - Persists watchlists, stock order, and active tab across restarts via `SharedPreferences`.
   - Tapping any row opens the Buy/Sell ticket pre-filled for that stock.

2. **Live Prices Mimic & Candlestick Chart (`lib/features/market/`)**
   - Single-source-of-truth `MockMarketFeed` backed by per-symbol `ValueNotifier<StockQuote>`.
   - Frame-paced 50 Hz scheduler emits ticks at configurable per-stock speeds (`1x`, `2x`, `5x Stress = 50 ticks/s`, `10x = 100 ticks/s`, `20x = 200 ticks/s`) plus pause/resume.
   - Granular `PriceFlashCell` wrapped in `RepaintBoundary` isolates repaints and plays directional green (up) / red (down) flashes without rebuilding sibling rows or static labels.
   - Live OHLC **Candlestick Chart** (`MarketCandleStore` + custom-painted `CandlestickChart`) with `5T` / `10T` / `20T` candle intervals, live LTP dashed marker, touch/hover crosshair inspection, and quick chart modal from the Buy/Sell ticket.

3. **Buy/Sell Ticket & Order History (`lib/features/orders/`)**
   - Pre-fills stock from Watchlist, Live Markets, or Holdings; supports switching symbol and Buy/Sell side.
   - Displays live LTP and updates projected order value (`qty × LTP`) in real time as ticks arrive.
   - Inline validation blocks empty, fractional, zero, negative, non-numeric quantities, insufficient wallet balance (Buy), and insufficient held shares (Sell).
   - Shows an inline execution loader on submit, executes at submission-time LTP, updates wallet balance & holdings atomically, persists across restarts, and navigates to `OrderConfirmationScreen`.

4. **Holdings (`lib/features/holdings/`)**
   - Displays symbol, quantity, average cost, live LTP, current value, and live P&L (₹ and %).
   - Aggregate summary card (`HoldingsSummaryCard`) computes Total Invested, Current Value, and Total P&L (₹ and %) directly from exact integer sums so it always equals the sum of individual rows.
   - Sortable by P&L (default descending), Current Value, and Symbol; dynamically reorders only when rank changes.
   - Automatically removes a holding when a Sell order reduces quantity to zero; persists holdings across restarts.

5. **Profile & Loaders (`lib/features/profile/`, `lib/core/widgets/`, `web/index.html`)**
   - Trader identity card with persisted profile editing, live net account valuation, **Add ₹1,00,000** demo funds top-up, portfolio reset, trading activity stats, and market feed preferences.
   - Branded web pre-boot loader (`#app-loader` in `web/index.html`), Flutter startup loader (`AppLoadingScreen`), and order execution spinner.

---

## Project Structure

```text
lib/
  app.dart
  main.dart
  core/
    constants/stocks_catalog.dart
    money/money.dart
    storage/app_storage.dart
    theme/app_theme.dart
    widgets/app_loading_screen.dart
  features/
    holdings/
      domain/        # Holding, HoldingValuation, PortfolioSummary, sortHoldings
      presentation/  # HoldingsScreen, HoldingsSummaryCard, HoldingRow
    market/
      data/          # MockMarketFeed, MarketCandleStore
      domain/        # MarketFeed, StockQuote, Candle
      presentation/  # LivePricesScreen, CandlestickChart, PriceFlashCell, StockPriceTile
    orders/
      domain/        # Order, OrderSide
      presentation/  # PortfolioController, BuySellSheet, OrderConfirmationScreen, OrdersScreen
    profile/
      domain/        # TraderProfile
      presentation/  # ProfileController, ProfileScreen
    watchlist/
      domain/        # Watchlist
      presentation/  # WatchlistController, WatchlistScreen, StockPickerSheet, dialogs
test/
  core/money_test.dart
  features/holdings/holdings_sorting_and_aggregation_test.dart
  features/market/market_candle_store_test.dart
  features/market/mock_market_feed_test.dart
  features/orders/portfolio_controller_test.dart
  features/profile/profile_controller_test.dart
  features/watchlist/watchlist_controller_test.dart
  widget_test.dart
```

---

## Architecture & Key Design Choices

- **Exact Money Math (`lib/core/money/money.dart`)**: All prices, balances, order values, invested totals, and P&L amounts use exact integer **paise** (`1 INR = 100 paise`) with `BigInt`-backed half-up rounding for weighted-average cost and proportional sold cost—eliminating IEEE-754 floating-point drift.
- **Realtime Performance**: Per-symbol `ValueNotifier<StockQuote>` + `RepaintBoundary` + `FontFeature.tabularFigures()` prevents horizontal digit jitter and isolates updates strictly to affected cells under load (50–200 ticks/sec).
- **Testability**: Persistence is abstracted behind `AppStorage` (`SharedPreferencesStorage` in production, `InMemoryStorage` in unit/widget tests).
