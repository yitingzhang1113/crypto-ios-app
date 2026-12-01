# CryptoTrack

CryptoTrack is a cryptocurrency tracking iOS application built with Swift, UIKit, and RxSwift. It provides market data, persistent watchlists, interactive price charts, cryptocurrency news, simulated (paper) trading, and portfolio tracking, with planned support for Apple Watch.

The application combines reactive data flows, a repository layer for networking and persistence, and modular VIPER architecture for feature development.

> **Paper trading only.** All trading is simulated, using virtual balances and locally recorded orders. No real funds or exchange execution are involved.

## Features

| Screen | Status | Capabilities |
| --- | --- | --- |
| **Markets** | Implemented | Paginated market data, request cancellation, and reactive watchlist controls |
| **Watchlist** | Implemented | Core Data persistence, drag-to-reorder, and offline quote display |
| **Coin Detail** | Implemented | Custom price chart, scrub-to-inspect interaction, and 24-hour / 7-day ranges |
| **News** | Implemented | Cryptocurrency news feed |
| **Trade** | Implemented | Simulated market orders, `Decimal` arithmetic, duplicate-order protection, and success feedback |
| **Portfolio** | Implemented | Simulated cash balance, holdings valuation, unrealized profit and loss, and order history |
| **Apple Watch** | Planned | SwiftUI watchlist snapshots synchronized through WatchConnectivity |

*Status* indicates implemented functionality. The simulated trading and portfolio flows have not yet been exercised end-to-end on a device; expected behavior is defined by the [Verification](#verification) checklist.

## Technology

| Area | Technologies |
| --- | --- |
| Language and interface | Swift, UIKit, Auto Layout |
| Reactive programming | RxSwift, RxCocoa, RxDataSources |
| Architecture | VIPER, MVVM, dependency injection, repositories |
| Persistence | Core Data |
| Chart rendering | Core Graphics, Core Animation |
| Transaction feedback | Lottie (optional), Core Animation fallback |
| Networking and images | Alamofire, Kingfisher |
| Planned integrations | SwiftUI, watchOS, WatchConnectivity |

## Architecture

CryptoTrack uses VIPER for the Watchlist, Trade, and Portfolio modules and MVVM for the Markets screen. Further modularization is planned for Markets and Coin Detail.

### Module composition

VIPER modules separate responsibilities across View, Interactor, Presenter, Entity, and Router components. A `ModuleBuilder` assembles each module and injects its dependencies.

### Data access

Repositories encapsulate networking and persistence. View controllers and presenters interact with repository interfaces rather than accessing Alamofire or Core Data directly.

### Persistence

`CoreDataStack` configures a programmatic `NSManagedObjectModel`. Background contexts handle writes, while the main `viewContext` supports UI reads. Data crosses context boundaries through managed object IDs or plain Swift structures.

| Entity | Key fields | Purpose |
| --- | --- | --- |
| `WatchlistItem` | `coinID`, `addedAt`, `sortOrder` | Stores saved coins and their display order, with a uniqueness constraint on `coinID` |
| `QuoteSnapshot` | `coinID`, `name`, `symbol`, `image`, `price`, `change24h`, `fetchedAt` | Stores the latest available quote for offline display and initial loading |
| `ChartCache` | `coinID`, `interval`, `pointsData`, `fetchedAt` | Defines storage for cached chart series |
| `PaperAccount` | `accountID`, `cashBalance` | Single simulated cash account (seeded with $100,000) |
| `Position` | `coinID`, `quantity`, `averageCost` | A holding and its average cost basis, unique per `coinID` |
| `PaperOrder` | `clientOrderID`, `coinID`, `side`, `quantity`, `price`, `amount`, `status`, `createdAt` | Filled simulated orders; unique `clientOrderID` enables idempotent submission |

## Engineering Details

### Pagination

Market requests use an explicit `page` parameter and a fixed `per_page` value. The Markets view model accumulates results with RxSwift’s `scan` operator to support incremental loading.

### Request lifecycle

Disposing a `NetworkService.request` subscription cancels its underlying Alamofire request. The Markets view model uses `flatMapLatest` to switch to the latest request and prevent superseded responses from updating the interface.

### Watchlist consistency

Watchlist additions use an existence check and a Core Data uniqueness constraint to prevent duplicate entries. A shared reactive set of watched coin IDs synchronizes selection state across Markets, Coin Detail, and Watchlist.

### Custom chart rendering

`PriceChartView` renders price history using Core Graphics and Core Animation:

- `CAShapeLayer` and `CABasicAnimation` animate the price curve.
- Core Graphics draws the grid, inspection crosshair, and value readout.
- `ChartGeometry` handles coordinate mapping, width-based downsampling, and nearest-point lookup.
- Empty, single-point, and constant-price series are supported.
- Animations respect the system’s Reduce Motion setting.

### Simulated trading

`TradingRepository` applies each order on a single dedicated background context so a fill is all-or-nothing:

- Cash, position, and order rows are written in one `save`; any failure rolls back and leaves balances untouched.
- Money and quantities are computed in `Decimal` to avoid binary floating-point rounding.
- A resubmitted `clientOrderID` returns the existing result, so a double-tap cannot double-charge.
- Insufficient funds, insufficient holdings, and stale quotes block the fill before any mutation.
- On success, `TransactionSuccessView` plays a one-shot confirmation — Lottie when `lottie-ios` and a `success.json` are present, otherwise a Core Animation checkmark. All trade surfaces are labelled PAPER TRADING.

### Portfolio valuation

`PortfolioInteractor` joins holdings with the latest cached quote to compute market value and unrealized P/L, falling back to average cost when no recent price is cached.

## Getting Started

Dependencies are managed with CocoaPods. The `Pods/` directory is excluded from version control.

### 1. Configure dependencies

A `Podfile` is included at the repository root:

```ruby
pod 'RxSwift', '6.5.0'
pod 'RxCocoa', '6.5.0'
pod 'RxDataSources'
pod 'Kingfisher'
pod 'Alamofire'
pod 'lottie-ios'
```

`RxDataSources` provides the `Differentiator` module used by the networking layer. `lottie-ios` powers the order-confirmation animation; when no `success.json` is bundled, a Core Animation checkmark is shown instead. The `Charts` pod is not required — price charts are rendered by `CustomViews/Charts/PriceChartView.swift`.

### 2. Install dependencies

```bash
pod install
```

### 3. Configure the news API

Obtain an API key from [NewsAPI](https://newsapi.org) and replace `YOUR_NEWSAPI_KEY` in:

```text
CryptoApp/Networking/NewsAPI.swift
```

The repository does not include an active API key.

### 4. Open the workspace

```bash
open CryptoApp.xcworkspace
```

Build and run the application from Xcode.

## Verification

The simulated trading and portfolio features are implemented but should be confirmed locally before being relied upon. Running the app, the expected behavior is:

- [ ] A buy order and a sell order each fill and display confirmation feedback.
- [ ] An order exceeding available cash is rejected (insufficient funds), leaving the balance unchanged.
- [ ] A sell exceeding the held quantity is rejected (insufficient holdings).
- [ ] An order placed against a quote older than 60 seconds is rejected (stale quote).
- [ ] Resubmitting the same `clientOrderID` returns the existing order and does not charge twice.
- [ ] Holdings, cash balance, and order history persist after terminating and relaunching the app.
- [ ] The Portfolio screen updates its cash, holdings value, unrealized P/L, and history after each fill.
- [ ] Transaction feedback plays correctly with Reduce Motion enabled.

## Data Sources

| Service | Usage |
| --- | --- |
| [CoinGecko](https://www.coingecko.com) | Cryptocurrency market data and price history |
| [NewsAPI](https://newsapi.org) | Cryptocurrency news; requires an API key |

## Screenshots

<img width="1135" alt="CryptoTrack market and news interface" src="https://user-images.githubusercontent.com/83357398/168426717-8ce0e5aa-ed17-42b0-ba7f-3cd136871cdb.png">

<img width="1135" alt="CryptoTrack application preview" src="https://user-images.githubusercontent.com/83357398/168426723-931ff7f0-9b15-46c9-a3b2-adbd5aaf4fbf.png">

<img width="1135" alt="CryptoTrack market data interface" src="https://user-images.githubusercontent.com/83357398/168426727-7e849eb7-907d-4cbb-9891-41d4d5608280.png">

<img width="1135" alt="CryptoTrack news interface" src="https://user-images.githubusercontent.com/83357398/168426732-d9f3649a-2e27-4e96-aba6-9a75233f5231.png">

