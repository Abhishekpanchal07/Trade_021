# Trade 021

A simulated trading app in Flutter. It has four features: watchlists, live market prices, a Buy/Sell ticket and holdings with live P&L. A mock market-data feed powers all of them.

```bash
flutter pub get && flutter run
```

You don't need any codegen, backend or other setup. Hive stores plain maps, so there is no `build_runner` step.

```bash
flutter test      # 54 unit, bloc and widget tests
flutter analyze   # clean under strict lints (see analysis_options.yaml)
```

## Stack

| Concern          | Choice                                              |
| ---------------- | --------------------------------------------------- |
| State management | `flutter_bloc` (Blocs for event flows, Cubits for simple state) |
| Local storage    | `hive_ce` (no generated adapters)                   |
| Navigation       | `go_router` (URL-based routes, shell route for tabs) |
| DI               | `get_it` service locator                            |
| Architecture     | Clean Architecture, feature-first                   |
| Money            | Custom `Money` value type backed by integer paise   |

## Folder structure

```
lib/
├── main.dart
├── app/
│   ├── di/injection.dart    # composition root: all get_it registrations
│   ├── router/app_router.dart # go_router config
│   ├── app.dart             # MaterialApp.router + app-wide BlocProviders
│   └── home_shell.dart      # bottom navigation around the current tab
├── core/
│   ├── constants/           # strings, colors, dimens, durations, config, storage keys, route paths
│   ├── di/                  # `sl` (GetIt.instance), resolved only at the edges
│   ├── error/               # Failure hierarchy (domain-level, user-presentable)
│   ├── money/               # Money: exact integer-paise arithmetic
│   ├── router/              # typed navigation extensions (features never import each other's pages)
│   ├── storage/             # Hive box ownership
│   ├── theme/               # gain/loss colours as a ThemeExtension, tabular figures
│   ├── utils/               # formatters, SerialExecutor, ValueStore
│   └── widgets/
└── features/
    ├── market/              # Feature 2: mock feed + live prices
    ├── watchlist/           # Feature 1
    ├── trading/             # Feature 3: wallet, orders, PlaceOrder, ticket
    └── portfolio/           # Feature 4: holdings + P&L
        ├── domain/          # entities, repository interfaces, pure services/use cases
        ├── data/            # Hive models + repository implementations
        └── presentation/    # bloc/, pages/, widgets/
```

Dependencies always point inward: presentation → domain ← data. Only the DI modules (`core/di/injection_container.dart` + `features/*/di/`) know the concrete implementations.

### Constants
Nothing user-facing or tunable is hard-coded in widgets or domain code. Everything lives in `lib/core/constants/`:

| File | Contents |
| --- | --- |
| `app_strings.dart` | Every user-facing string, including validation and error messages (parameterised ones are functions) |
| `app_colors.dart` | Raw colour values (read through the `MarketColors` theme extension) |
| `app_dimens.dart` | Spacing scale, radii, icon and component sizes |
| `app_durations.dart` | Flash duration, market batch window, feed timer interval |
| `app_config.dart` | Initial balance, order limits, tick rates, feed volatility and circuit band, watchlist limits |
| `storage_keys.dart` | Hive box names and record keys |
| `route_paths.dart` | go_router paths, parameters and location builders |

Import the barrel file: `import '.../core/constants/constants.dart';`

### Dependency injection (get_it)
```
core/di/injection_container.dart     # `sl` + initDependencies(): orders the modules
features/market/di/market_injection.dart
features/watchlist/di/watchlist_injection.dart
features/portfolio/di/portfolio_injection.dart
features/trading/di/trading_injection.dart
```
* Each feature registers its own data sources, repositories, use cases and blocs against **interfaces**. Features consume each other only through those interfaces (for example, `PlaceOrder` gets `MarketRepository` and `HoldingsRepository` from the container).
* Lifetimes: `HiveStorage` and `IdGenerator` are singletons; repositories, data sources and `PlaceOrder` are lazy singletons. App-wide blocs are factories, created once by the root `BlocProvider`s, which also close them. `HoldingsSortCubit` is a per-screen factory, and `OrderTicketCubit` is a `registerFactoryParam` keyed by symbol and side.
* Classes take dependencies through constructors and never call `sl`. It is resolved only in `BlocProvider.create`.
* Tests register fake repositories, then call `registerDomainAndPresentation()` to reuse the real wiring. `test/core/injection_container_test.dart` resolves every binding of the real container.

### Navigation (go_router)
| Path | Screen |
| --- | --- |
| `/watchlist`, `/markets`, `/holdings`, `/orders` | Tabs inside a `ShellRoute` (only the visible tab is mounted) |
| `/trade/:symbol?side=buy\|sell` | Buy/Sell ticket (full screen) |
| `/orders/:orderId/confirmation` | Order confirmation, looked up by id, so it also works as a deep link |

Unknown paths show an error page; an unknown symbol or order id shows an inline empty state.

## Key design decisions

### Money and decimals
* `Money` wraps an `int` number of **paise**. Prices, balances, order values and P&L never touch a `double`.
* A holding stores its **total cost basis**, not a rounded average price. The average is derived for display only, so rounding never accumulates.
* Sells release cost pro-rata, rounded half away from zero. A full exit releases exactly the remaining cost, with no residue.
* Percentages are computed in integer basis points.
* Formatting uses Indian digit grouping (`₹12,34,567.80`) and is done with integer arithmetic.

### Mock feed and realtime behaviour
* **`MockMarketFeed`** is a random walk in whole exchange ticks (₹0.05), with mild mean reversion and a ±20% circuit band. One timer wakes about every 16 ms and emits however many ticks are owed for the elapsed time. The fractional remainder carries over, so the rate stays accurate even when timers fire late. Each tick goes to a random stock, so arrivals are naturally bursty.
* **Configurable tick rate**: Markets tab → ⚙ (tune icon). Choose 1, 2, 5, 10, 20 or 50 ticks/sec per stock; 50 means about 500 ticks/sec overall. The choice is persisted. The default and options are `AppConfig.defaultTicksPerSecondPerStock` (2) and `AppConfig.supportedTickRates`.
* **`MarketRepository` is the single source of prices.** It updates its snapshot synchronously on every tick, so order execution always sees the true latest price. It then flushes the changed quotes as **one batch every 50 ms**. However fast the feed runs, the UI does at most about 20 updates/sec, and each one only touches symbols that changed.
* **Selective rebuilds**: price cells use `LiveQuote`, a `BlocSelector` keyed by **symbol**, so a RELIANCE tick rebuilds only RELIANCE cells. A test asserts this.
* `PriceFlash` compares against the price the cell last *displayed*, flashes green or red, and sits in a `RepaintBoundary`.
* Only the visible tab is mounted, so offstage screens do no work on ticks. Returning to a tab reads the current bloc state, so prices are never stale.
* The feed pauses while the app is backgrounded and resyncs its snapshot on resume.

### Watchlists
* **Using it**: switch lists with the chips under the app bar; create, rename or delete from the ⋮ menu (delete asks for confirmation); add stocks with the ＋ icon, which opens a picker of the 10 stocks.
* **Reorder**: drag the ≡ handle, or long-press anywhere on a row and drag.
* **Remove**: swipe a row to the left. A snackbar offers **UNDO** for 2 seconds (`AppDurations.undoSnackBar`) and puts the stock back at its old position. A hint line above the list explains both gestures.
* Rows store **symbols only**; prices are always looked up live by symbol. Row keys are `watchlistId/symbol`, so:
  * reordering moves a row's subscription and flash state with its stock;
  * a removed stock's row is disposed, so it receives no more updates;
  * two watchlists holding the same stock read the same quote.
* Updates are optimistic (no flicker on drag) and then persisted. If the write fails, the bloc reloads from disk and shows an error.
* A starter list is seeded only on first launch. Deleting every list leaves the app empty, even after a restart.

### Orders
* `PlaceOrder` reads the LTP **at execution time** from the repository, never the price shown in the UI. It runs inside a `SerialExecutor`, so two rapid submits can't both pass the same balance check (there is a test for this).
* `OrderValidator` is shared by the ticket (live inline errors) and the use case (authoritative check).
* The quantity field accepts digits only (number keyboard plus a digits-only formatter). Empty, zero and over-limit input still get an inline message; the field allows one digit past the 1,00,000 limit so that message can appear.
* The keyboard's done key, tapping outside the field and scrolling only close the keyboard. An order is placed only from the BUY/SELL button.
* Derived ticket values (parsed quantity, validation, order value, max quantity) are cached per state with `late final`, so a price tick does the work once however many widgets read it.
* A sell credits the wallet with the proceeds and records realised P&L on the order.

### Holdings
* The holdings list, the summary card and the sort order all derive from the **same `MarketBloc` state**. In any frame, the summary equals the sum of the rows.
* The list rebuilds only when the *sorted order* changes, for example when a row crosses from loss to gain. Each row rebuilds on its own ticks.
* Sorting: P&L (default, high to low), value or symbol. Tap the active chip to flip direction. Ties break on symbol, so equal rows don't flicker.

### Code quality
* `analysis_options.yaml` enables strict casts and raw types, plus lints for `const` everywhere, unawaited futures, unclosed streams and subscriptions, `BuildContext` across async gaps, import ordering and more. The project analyzes with zero issues.
* No string, colour, size, duration, font weight or button value is written inline in widgets or domain code; all of them live in `lib/core/constants/`.
* Regular expressions used on hot paths (quantity parsing, money parsing, name rules) are compiled once as `static final` fields.
* Unexpected errors in blocs are reported through `addError` rather than swallowed; users still see a friendly message.

### Error handling
* Corrupt or foreign Hive records are skipped, not fatal. Watchlist symbols that are no longer tradable are dropped on load.
* Expected failures (`ValidationFailure`, `InsufficientFundsFailure`, …) are typed and shown inline or in a snackbar. Storage failures surface as messages.
* Unknown routes, symbols or order ids show an error page or empty state, not a crash.

## Requirement scenarios covered by tests
| Scenario | Test |
| --- | --- |
| Watchlists, their stocks and order survive a restart | `watchlist_bloc_test.dart` |
| A reordered row keeps showing its own stock's ticks | `app_flow_test.dart` (drag reorder) |
| Swipe to remove, undo, and the snackbar expires | `app_flow_test.dart` |
| The same stock in two watchlists and on Markets shows one price | `app_flow_test.dart` |
| Prices are current after navigating away and back | `app_flow_test.dart` |
| A tick rebuilds only that symbol's cells | `market_feed_test.dart` |
| Ticket LTP and order value update live; digits only; done key never submits | `app_flow_test.dart` |
| Over-balance buy and over-held sell are blocked | `order_validator_test.dart`, `place_order_test.dart` |
| Fill at LTP at execution; average cost update; sell to zero removes the holding | `place_order_test.dart` |
| No floating-point drift (`0.1 + 0.2 == 0.3`) | `money_test.dart` |
| Summary equals sum of rows; P&L sort reorders as prices cross | `portfolio_calculator_test.dart` |

## Known limitations
* An order saves the wallet, holdings and order history as three separate local writes. If the app is killed between them, they could disagree. A real backend would do this in one transaction.

## Assumptions
* Market orders only, always filled in full at the LTP. No fees or slippage.
* The wallet starts at ₹10,00,000. The maximum order size is 1,00,000 shares, which also keeps `qty × price` well inside 53-bit integers on web.
* Tapping a holdings or watchlist row opens the ticket on **Buy**; switch to Sell on the ticket.
