# capacitor-vin

On-device VIN scanner and decoder for Capacitor and Ionic. It wraps VinKit, the native SDK behind [react-native-vin](https://github.com/parkr-app/react-native-vin); one license key works for both.

<p align="center">
  <img src="https://vin.parkr.app/screenshots/ios-scan-tesla.webp" width="200" alt="iPhone: a live scan reads the VIN of a 2007 Tesla through the windshield">
  <img src="https://vin.parkr.app/screenshots/ios-details-honda.webp" width="200" alt="iPhone: a Honda VIN decoded to model, trim, engine and factory">
  <img src="https://vin.parkr.app/screenshots/android-barcode-honda.webp" width="200" alt="Android: a live scan reads the VIN barcode on a Honda label">
  <img src="https://vin.parkr.app/screenshots/android-decode-volkswagen.webp" width="200" alt="Android: a typed Volkswagen VIN decoded to make, factory and model year">
</p>
<p align="center"><sub>Tesla photo: <a href="https://www.flickr.com/photos/35828669@N00/2893147924">Spencer T.</a>, <a href="https://creativecommons.org/licenses/by/2.0/">CC BY 2.0</a>, cropped and sharpened. The Honda label is a sample.</sub></p>

- Fully offline, runs on the device (Apple Vision on iOS, bundled ML Kit models on Android)
- Live camera scanning at 30 FPS, with a box around every VIN in view
- Reads printed VINs and barcodes: Code 39, Code 128, Data Matrix, QR and PDF417
- Checks the check digit and combines several reads before it reports a VIN
- Decodes make, manufacturer, country, model year and plant, plus model, trim and engine with the optional offline database (vehicles sold in the US)
- Recognition in photos

**The basic scanner is free, also in production.** PRO features need a license key in release builds and work without one in development builds. See [Licensing](#licensing) and [vin.parkr.app](https://vin.parkr.app/?utm_source=readme-capacitor).

## Installation

```sh
npm install capacitor-vin
npx cap sync
```

Requires Capacitor 8 or 9, iOS 15.1 and Android 7.0 (API 24).

**iOS:** add `NSCameraUsageDescription` to `ios/App/App/Info.plist`.

**Android:** the plugin adds the `CAMERA` permission. The `app.parkr:vin` SDK comes from Maven Central.

## Usage

```ts
import { Vin, toViewRect } from 'capacitor-vin';

const { camera } = await Vin.requestPermissions();
await Vin.addListener('vin', ({ vin, info }) => console.log(vin, info.make, info.modelYears));
await Vin.startCamera({ zoom: 2, showFps: true });

const { info } = await Vin.decode({ vin: 'WVWZZZ1KZ8W123456' });
```

`startCamera` puts the camera behind a transparent web view, filling it, or at `frame` (CSS pixels, for example from `element.getBoundingClientRect()`). Make the page background transparent to see it, and call `stopCamera` when done.

| Method | What |
| --- | --- |
| `startCamera`, `updateCamera`, `stopCamera` | Camera behind the web view. Options: `frame`, `isActive`, `torch`, `zoom`, `throttle` (minimum milliseconds between reported VINs, 100 by default; scanning and boxes are not slowed), `showOverlay`, `overlayStyle` (colours as `#RRGGBB` or `#RRGGBBAA`, widths, font size), `region` (scan only inside `{ x, y, width, height }`, fractions of the view) and `showRegion` (dim outside it), `showFps`, `mockImage` (a file path or a path in the web assets, scanned instead of the camera, for simulators), `scansBarcodes`, `scansText`. Emits `vin` once per confirmed VIN, and `error` |
| `scanImage({ path })` | VINs in a photo (PRO) |
| `decode({ vin })` | Offline decoding: region, country, make, manufacturer, vehicle type, model years, plant, serial, check digit |
| `isValid({ vin })` | 17 valid characters, with a valid check digit where one is required |
| `findInText({ text })` | VINs in any text |
| `checkPermissions()`, `requestPermissions()` | `{ camera: 'granted' \| 'denied' \| 'prompt' }` |
| `setTelemetryEnabled({ enabled })` | Turns runtime telemetry on or off |
| `toViewRect(box, frame, view)` | Maps a result's `box` to view coordinates: `toViewRect(result.box, result, { width, height })` |

Camera results carry `box` (where the VIN was, as fractions of the upright frame), `frameWidth` and `frameHeight`. Errors have a `code`: `ERR_CAMERA`, `ERR_FILE`, `ERR_DATA` or `ERR_LICENSE_REQUIRED`.

## Offline vehicle database (PRO)

Without it, decoding gives the make, country, model year and plant code. The optional database, about 1.9 MB, adds a `details` object with the model, series, trim, body, engine, fuel, transmission, drive and factory. It is read by the native SDK and never goes online. It covers vehicles sold in the US, of every type; for other vehicles `details` is missing. PRO feature: it needs a license key in release builds.

Turn it on by copying the file to the root of your web assets, such as `public/` in a Vite app, before `npx cap sync`:

```bash
cp node_modules/capacitor-vin/db/vin-db.bin public/
```

```ts
const { info } = await Vin.decode({ vin: '1HGCM82633A004352' });
console.log(info?.details?.model);
```

## Licensing

| | Development builds | Release builds without a key | Release builds with a key |
| --- | --- | --- | --- |
| Live scanning, VIN results, offline decoding, default overlay | ✓ | ✓ | ✓ |
| PRO features: offline vehicle database, photos, zoom, torch, overlay style, scan area, hiding the overlay or dimming, custom throttle | ✓ | Off | ✓ |

Development builds are debug, iOS simulator, TestFlight and ad-hoc builds. On Android only debuggable builds count, so a release build needs a key on an emulator too. Without a key, release builds fall back quietly and never crash: default settings are used, torch and zoom stay off, the camera shows "VIN: functionality is limited", and `scanImage` rejects with `ERR_LICENSE_REQUIRED`.

Get a key at [vin.parkr.app](https://vin.parkr.app/?utm_source=readme-capacitor). A key is bound to your app ids and works on every platform and framework. Add it as `VinLicenseKey` (String) in `ios/App/App/Info.plist`, and in `android/app/src/main/AndroidManifest.xml` inside `<application>`:

```xml
<meta-data android:name="app.parkr.vin.LICENSE_KEY" android:value="eyJ2Ijox..." />
```

The plugin code in this repository is MIT licensed. The bundled VinKit native SDK is licensed under the [Parkr VIN SDK License Agreement](SDK-LICENSE.md).

## Telemetry

The SDK sends at most one small anonymous report a day per device to `vin.parkr.app`: app id and version, platform, OS and SDK versions, build type, license state and the names of disabled PRO features. It never contains device or user identifiers, images or VINs. Turn it off with `setTelemetryEnabled(false)`, `VinTelemetryEnabled` (Boolean) in `Info.plist` or the `app.parkr.vin.TELEMETRY_ENABLED` manifest entry.

## Example

[`example-app/`](example-app) scans live with zoom, torch and a restricted scan area, and shows the decoded VIN. Simulators and emulators scan a bundled photo instead of the camera.

```sh
cd example-app && npm install && npm run ios
```

## Development

`scripts/fetch-binaries.sh` downloads `VinKit.xcframework` for the version in `package.json` into `ios/Frameworks`. To build the Android core from source, set `VIN_CORE_DIR` to a `vin-core/core` checkout.
