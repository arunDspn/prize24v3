#!/bin/sh
# App-owned Xcode phase; independent of FlutterFire phase regeneration/order.
set -eu
p24_info="${BUILT_PRODUCTS_DIR}/${PRODUCT_NAME}.app/Info.plist"
p24_flavor="${CONFIGURATION##*-}"
p24_config="${SRCROOT}/config/${p24_flavor}/GoogleService-Info.plist"
if [ ! -f "$p24_config" ]; then
  echo 'Firebase service file missing; auth configuration is unavailable.'
  exit 1
fi
p24_client=$(/usr/libexec/PlistBuddy -c 'Print :CLIENT_ID' "$p24_config" 2>/dev/null || true)
p24_scheme=$(/usr/libexec/PlistBuddy -c 'Print :REVERSED_CLIENT_ID' "$p24_config" 2>/dev/null || true)
if [ -z "$p24_client" ] || [ -z "$p24_scheme" ]; then
  echo 'Google OAuth is not configured for this flavor; Google sign-in remains unavailable.'
  exit 0
fi
/usr/libexec/PlistBuddy -c 'Delete :GIDClientID' "$p24_info" 2>/dev/null || true
/usr/libexec/PlistBuddy -c "Add :GIDClientID string $p24_client" "$p24_info"
/usr/libexec/PlistBuddy -c 'Add :CFBundleURLTypes array' "$p24_info" 2>/dev/null || true
p24_existing=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleURLTypes:0:CFBundleURLName' "$p24_info" 2>/dev/null || true)
if [ "$p24_existing" = 'p24-google-auth' ]; then
  /usr/libexec/PlistBuddy -c 'Delete :CFBundleURLTypes:0' "$p24_info"
fi
/usr/libexec/PlistBuddy -c 'Add :CFBundleURLTypes:0 dict' "$p24_info"
/usr/libexec/PlistBuddy -c 'Add :CFBundleURLTypes:0:CFBundleURLName string p24-google-auth' "$p24_info"
/usr/libexec/PlistBuddy -c 'Add :CFBundleURLTypes:0:CFBundleTypeRole string Editor' "$p24_info"
/usr/libexec/PlistBuddy -c 'Add :CFBundleURLTypes:0:CFBundleURLSchemes array' "$p24_info"
/usr/libexec/PlistBuddy -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes:0 string $p24_scheme" "$p24_info"
