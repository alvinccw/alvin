# Forme

An iPhone app for people who want good clothes and do not want to assemble the outfit themselves.

You enter height, weight, shoe size, fit, colors, and the occasions you actually dress for. Forme estimates a size (or uses the size you already wear), builds a full outfit for the occasion, and keeps only pieces whose size is in stock. It compares Uniqlo and GU in the country you pick, and in the US it also checks a few boutiques. Then it links Google Shopping, ASOS, Amazon, Zalora, Zara, and H&M so you can see if somewhere else is cheaper.

## Open it

The app project is `ios/Forme.xcodeproj`. Open that in Xcode 16 or newer, pick an iPhone simulator, and run. The first launch is the setup. Today is the outfit, Hunt is a single piece, Saved keeps looks at the price they had, and You edits the measurements.

Sizing and outfit logic live in the `FormeCore` Swift package and do not need the simulator:

```bash
swift test
```

## What a price means

A price in the total is a live store price for a size that the store currently marks in stock. Checkout happens on that store's site, on the color and size that were checked.

Hong Kong searches Uniqlo Hong Kong and shows prices in Hong Kong dollars. If that catalog does not answer, Forme shops Singapore and says so. Zalora, H&M, and Zara stay one tap away. The app can run in English, Traditional Chinese, Simplified Chinese, or Japanese.

Sizes from height and weight are estimates, in the same spirit as a shop's size chart. Set the top size or waist you already wear and that replaces the estimate. Shoe labels follow the country: US numbers in the US and Singapore, UK numbers in the UK, EU numbers in France and Germany, centimeters in Japan and Korea.

## App Store

Uploading happens on a Mac, in Xcode, with the Apple ID that is enrolled in the Apple Developer Program. This repository cannot sign the app or create the App Store Connect record.

On the Mac:

```bash
cd ~/Desktop/Forme && git pull && open ios/Forme.xcodeproj
```

In Xcode, select the Forme target, then Signing & Capabilities. Choose your team and leave "Automatically manage signing" on. The bundle id is `com.alvinccww.forme`. Set the run destination to Any iOS Device, then Product > Archive > Distribute App > App Store Connect > Upload.

In App Store Connect, create an iOS app named Forme with that bundle id and SKU `forme-ios`. Version 1.0 needs a description, an iPhone screenshot, a support URL, and a privacy policy URL. App Privacy is "Data Not Collected": height, weight, and saved looks stay on the phone. Export compliance is already set, because the app only uses HTTPS.

## Project layout

- `Sources/FormeCore` — fit, color, outfit building, and the store clients
- `Tests/FormeCoreTests` — size, stock parsing, and which piece wins
- `ios/Forme` — the SwiftUI app
