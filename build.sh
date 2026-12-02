#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

SOURCE=LuoXiaoHei
CONFIG="$SOURCE/Build.xcconfig"
BUILD_DIR="$PWD/build"
OUTPUT="$BUILD_DIR/罗小黑.app"

setting() {
    local value
    value="$(awk -F ' = ' -v key="$1" '$1 == key { print $2; exit }' "$CONFIG")"
    if [[ -z "$value" ]]; then
        echo "Missing build setting: $1" >&2
        return 1
    fi
    printf '%s\n' "$value"
}

product="$(setting PRODUCT_NAME)"
mkdir -p "$BUILD_DIR"
staging="$(mktemp -d "$BUILD_DIR/.luoxiaohei.XXXXXX")"
trap 'rm -rf -- "$staging"' EXIT
app="$staging/$product.app"

if xcodebuild -version >/dev/null 2>&1; then
    xcodebuild -project LuoXiaoHei.xcodeproj -scheme LuoXiaoHei -configuration Release \
        -destination 'generic/platform=macOS' -derivedDataPath "$BUILD_DIR/DerivedData" build
    ditto "$BUILD_DIR/DerivedData/Build/Products/Release/$product.app" "$app"
else
    mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
    plist="$app/Contents/Info.plist"
    cp "$SOURCE/Info.plist" "$plist"
    cp "$SOURCE"/Resources/*.png "$SOURCE/Resources/AppIcon.icns" "$app/Contents/Resources/"
    deployment="$(setting MACOSX_DEPLOYMENT_TARGET)"
    plutil -replace CFBundleIdentifier -string "$(setting PRODUCT_BUNDLE_IDENTIFIER)" "$plist"
    plutil -replace CFBundleVersion -string "$(setting CURRENT_PROJECT_VERSION)" "$plist"
    plutil -replace CFBundleShortVersionString -string "$(setting MARKETING_VERSION)" "$plist"
    plutil -replace CFBundleExecutable -string "$product" "$plist"
    plutil -replace LSMinimumSystemVersion -string "$deployment" "$plist"

    sources=()
    while IFS= read -r -d '' file; do sources+=("$file"); done < <(find "$SOURCE" -name '*.swift' -print0)
    swift_version="$(setting SWIFT_VERSION)"
    xcrun swiftc -O -swift-version "${swift_version%%.*}" -module-cache-path "$BUILD_DIR/ModuleCache" \
        -target "$(uname -m)-apple-macosx$deployment" -framework AppKit \
        "${sources[@]}" -o "$app/Contents/MacOS/$product"
    codesign --force --sign - "$app"
fi

codesign --verify --deep --strict "$app"
xcrun swift -module-cache-path "$BUILD_DIR/ModuleCache" Scripts/PublishApp.swift "$app" "$OUTPUT"
echo "Built: $OUTPUT"
