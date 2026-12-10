# Full reinstall on a connected Android device (required after adding Maps/GPS plugins).
# Hot restart will NOT register native plugins — always stop the app first.
# Requires: keys/maps_api.json and MAPS_API_KEY in android/local.properties

$ErrorActionPreference = "Stop"
Set-Location (Split-Path $PSScriptRoot -Parent)

if (-not (Test-Path "keys/maps_api.json")) {
  Write-Error "Missing keys/maps_api.json — copy keys/maps_api.json.example and add your key."
}

flutter pub get
flutter clean
flutter pub get
flutter run --dart-define-from-file=keys/maps_api.json
