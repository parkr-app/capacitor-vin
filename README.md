# capacitor-vin

On-device VIN scanner and decoder for Capacitor and Ionic. Reads VINs from printed text and from barcodes, checks them, and decodes the manufacturer, country and model year offline.

> Private preview. Not published to npm yet.

```ts
import { Vin } from 'capacitor-vin';

await Vin.requestCameraPermission();
await Vin.addListener('vin', ({ vin, info }) => console.log(vin, info.make, info.modelYears));
await Vin.startCamera();

const { info } = await Vin.decode({ vin: 'WVWZZZ1KZ8W123456' });
```

`startCamera` puts the camera behind a transparent web view. Make the page background transparent to see it, and call `stopCamera` when done.

| Method | What |
| --- | --- |
| `startCamera`, `updateCamera`, `stopCamera` | Camera behind the web view. Options: `torch`, `scansBarcodes`, `scansText`. Emits `vin` once per confirmed VIN, and `error` |
| `scanImage({ path })` | VINs in a photo |
| `decode({ vin })` | Offline decoding: region, country, make, manufacturer, vehicle type, model years, plant, serial, check digit |
| `isValid({ vin })` | 17 valid characters, with a valid check digit where one is required |
| `findInText({ text })` | VINs in any text |

iOS needs `NSCameraUsageDescription` in `Info.plist`.

## Development

Build the core from source with `export VIN_CORE_DIR=$HOME/Documents/GitHub/vin-core/core`. On iOS add `pod 'VinKit', :path => "#{ENV['VIN_CORE_DIR']}/ios"` to the app's Podfile.
