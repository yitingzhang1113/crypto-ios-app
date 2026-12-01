# CryptoTrack

CryptoTrack is a cryptocurrency markets, watchlist, and **paper-trading** iOS app built with UIKit, RxSwift, and a modular VIPER architecture. It started as an open-source markets + news app (MVVM) and is being extended screen-by-screen into a fuller product that exercises the iOS stack end to end.

> **Paper trading only.** All trading in this app is simulated — no real orders, funds, or exchange connectivity.

## Screens

| Screen | Status | Highlights |
| --- | --- | --- |
| **Markets** | ✅ existing (pagination + request cancellation fixed) | UIKit + RxSwift, networked list with reactive star toggle |
| **Watchlist** | ✅ new | Core Data persistence, VIPER module, drag-reorder, offline display |
| **Coin Detail** | ✅ new | Self-drawn price chart (Core Graphics + Core Animation), scrub-to-inspect, 24H/7D range |
| **Trade** (paper) | ◻︎ planned | VIPER, `Decimal` math, duplicate-safe simulated orders, Lottie feedback |
| **Portfolio** | ◻︎ planned | Simulated balance, holdings value, unrealized P/L, order history |
| **News** | ✅ existing | Kept from the original app |
| **Apple Watch** | ◻︎ planned | SwiftUI watchlist snapshot synced via WatchConnectivity |

## Tech stack

Swift · UIKit · Auto Layout · RxSwift / RxCocoa · Core Data · Core Graphics · Core Animation · Lottie · VIPER · watchOS / WatchConnectivity · Alamofire · Kingfisher

## Architecture

- **VIPER** for new modules (Watchlist today; Markets/Detail/Trade/Portfolio to follow). View ↔ Presenter ↔ Interactor ↔ Entity ↔ Router, assembled by a `ModuleBuilder` with dependency injection.
- **Repositories** own all persistence and networking. View controllers and presenters never touch Core Data or Alamofire directly.
- **Core Data** stack (`CoreDataStack`) uses a programmatic `NSManagedObjectModel`. Background contexts handle writes; the main `viewContext` handles UI reads. Values cross context boundaries as IDs / plain structs, never as managed objects.

### Core Data entities

| Entity | Key fields | Purpose |
| --- | --- | --- |
| `WatchlistItem` | `coinID`, `addedAt`, `sortOrder` | Saved coins and their order (unique per `coinID`) |
| `QuoteSnapshot` | `coinID`, `name`, `symbol`, `image`, `price`, `change24h`, `fetchedAt` | Last known quote for offline / cold-start display |
| `ChartCache` | `coinID`, `interval`, `pointsData`, `fetchedAt` | Cached chart point series (used once the self-drawn chart lands) |

## Engineering notes / fixes

- **Pagination** — the markets endpoint now sends a real `page` with a fixed `per_page`, and the view model appends pages (`scan`) instead of refetching an ever-growing `per_page` list.
- **Request cancellation** — `NetworkService.request` cancels the in-flight Alamofire request on dispose, and the markets view model uses `flatMapLatest`, so a newer request can no longer be overwritten by a stale response.
- **Duplicate-safe watchlist** — adds are guarded by a fetch plus a Core Data uniqueness constraint; the star state stays in sync across Markets, Coin Detail, and the Watchlist tab via a shared reactive set of watched coin IDs.
- **Self-drawn chart** — `PriceChartView` replaces the Charts dependency. Core Animation strokes/fades the curve (`CAShapeLayer` + `CABasicAnimation`); Core Graphics draws the grid and the scrub crosshair + value readout. Pure geometry (coordinate mapping, width-based downsampling, nearest-point lookup) lives in `ChartGeometry` and handles empty / single-point / flat series. Reduce Motion disables the animations.

## Getting started

Dependencies are managed with CocoaPods (no `Pods/` is checked in):

```
pod init
```

Add to the `Podfile`:

```ruby
pod 'RxSwift', '6.5.0'
pod 'RxCocoa', '6.5.0'
pod 'RxDataSources'   # provides Differentiator, imported by the networking layer
pod 'Kingfisher'
pod 'Alamofire'
```

> The `Charts` pod is no longer required — the price chart is drawn in-house with Core Graphics + Core Animation (`CustomViews/Charts/PriceChartView.swift`).

Then:

```
pod install
open CryptoApp.xcworkspace
```

## APIs

- Crypto: <https://www.coingecko.com> (no key required)
- News: <https://newsapi.org> — the News screen needs a key. Get a free one and paste it into `apiKey` in `CryptoApp/Networking/NewsAPI.swift` (replacing `YOUR_NEWSAPI_KEY`). The repo intentionally does not ship a live key.

## Credits

Based on the original open-source `CryptoApp` by Serkan Kara. The gallery below shows the original markets/news UI; watchlist and later screens are new.

## Gallery

<img width="1135" alt="Screen Shot 2022-05-14 at 15 01 47" src="https://user-images.githubusercontent.com/83357398/168426717-8ce0e5aa-ed17-42b0-ba7f-3cd136871cdb.png">
<img width="1135" alt="Screen Shot 2022-05-14 at 15 01 55" src="https://user-images.githubusercontent.com/83357398/168426723-931ff7f0-9b15-46c9-a3b2-adbd5aaf4fbf.png">
<img width="1135" alt="Screen Shot 2022-05-14 at 15 01 04" src="https://user-images.githubusercontent.com/83357398/168426727-7e849eb7-907d-4cbb-9891-41d4d5608280.png">
<img width="1135" alt="Screen Shot 2022-05-14 at 15 02 06" src="https://user-images.githubusercontent.com/83357398/168426732-d9f3649a-2e27-4e96-aba6-9a75233f5231.png">
