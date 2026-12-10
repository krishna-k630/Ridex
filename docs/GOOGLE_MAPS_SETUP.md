# RideX — Google Maps setup

## Required Google Cloud APIs

Enable **billing**, then enable:

1. **Maps SDK for Android**
2. **Maps SDK for iOS**
3. **Places API** (Autocomplete + Place Details)
4. **Geocoding API** (readable reverse geocoding — avoids Plus Codes)
5. **Directions API** (road routes + encoded polylines)

## Why the map can be blank (grey)

Native Maps SDK auth is separate from `--dart-define`. RideX injects the key via:

- Android: `android/local.properties` → `MAPS_API_KEY` → `AndroidManifest` `com.google.android.geo.API_KEY`
- iOS: `ios/Flutter/Secrets.xcconfig` → `GMSApiKey`

If tiles stay grey while GPS works, check Logcat for `Authorization failure` / `API key not valid`, then:

1. Maps SDK for Android is enabled
2. Billing is enabled on the project
3. Android key restriction includes package `com.innoitlabs.ridex`
4. Debug SHA-1 fingerprint is added to the Android key

### This machine’s debug SHA-1

```
3D:AF:06:E7:7B:BD:51:A9:0A:29:1E:28:C2:C4:65:FD:63:60:D1:A6
```

Regenerate if needed:

```bash
keytool -list -v -keystore %USERPROFILE%\.android\debug.keystore -alias androiddebugkey -storepass android -keypass android
```

## Secure key layout (do not commit secrets)

| Surface | Where key lives | Restriction |
|---|---|---|
| Android Maps SDK | `android/local.properties` → `MAPS_API_KEY` | Android apps + `com.innoitlabs.ridex` + SHA-1 |
| iOS Maps SDK | `ios/Flutter/Secrets.xcconfig` → `MAPS_API_KEY` | iOS apps + bundle id |
| Places / Geocoding / Directions | `keys/maps_api.json` via `--dart-define-from-file` | Prefer proxy in production |

## Run on a physical Android device

```powershell
# Fully stop the app first — hot restart will not fix blank Maps plugins
flutter clean
flutter pub get
flutter run --dart-define-from-file=keys/maps_api.json
```

Or: `.\scripts\run_android_maps.ps1`
