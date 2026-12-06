#!/usr/bin/env bash
# Generates the Xcode project (not stored in git) and applies the Mochi Chat
# iOS customisations. Run on a Mac with Flutter + Xcode installed.
set -euo pipefail
cd "$(dirname "$0")/.."

flutter create --platforms=ios --project-name mochi_chat --org com.mochichat .
cp ios_overrides/AppDelegate.swift ios/Runner/AppDelegate.swift
cp ios_overrides/Runner.entitlements ios/Runner/Runner.entitlements

PLIST=ios/Runner/Info.plist
PB=/usr/libexec/PlistBuddy
$PB -c "Set :CFBundleDisplayName 'Mochi Chat'" "$PLIST" || true
$PB -c "Add :UIBackgroundModes array" "$PLIST" 2>/dev/null || true
$PB -c "Add :UIBackgroundModes: string remote-notification" "$PLIST" 2>/dev/null || true
$PB -c "Add :LSApplicationQueriesSchemes array" "$PLIST" 2>/dev/null || true
$PB -c "Add :LSApplicationQueriesSchemes: string sms" "$PLIST" 2>/dev/null || true
$PB -c "Add :FirebaseAppDelegateProxyEnabled bool true" "$PLIST" 2>/dev/null || true

# App icon
if command -v sips >/dev/null; then
  ICON_DIR=ios/Runner/Assets.xcassets/AppIcon.appiconset
  for s in 20 29 40 58 60 76 80 87 120 152 167 180 1024; do
    sips -z $s $s assets/icon/app_icon.png --out "$ICON_DIR/Icon-App-${s}x${s}@1x.png" >/dev/null
  done
fi

cat <<'MSG'

iOS project generated. Remaining manual steps in Xcode (open ios/Runner.xcworkspace):
  1. Download GoogleService-Info.plist from Firebase and drag it into Runner/.
  2. Runner target > Signing & Capabilities:
       + Push Notifications
       + Background Modes > Remote notifications
     and set Code Signing Entitlements = Runner/Runner.entitlements.
  3. Firebase console > Project settings > Cloud Messaging: upload your APNs key.
MSG
