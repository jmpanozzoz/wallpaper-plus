#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

app="build/Wallpaper+.app"
resources="$app/Contents/Resources"
icon="Resources/AppIcon.icon"
mark="$icon/Assets/mark.svg"
work="build/work"
mkdir -p "$app/Contents/MacOS" "$resources" "$work"
cp Info.plist "$app/Contents/Info.plist"
ditto Resources/es.lproj "$resources/es.lproj"

sips -s format png -z 104 104 "$mark" --out "$resources/MenuIcon.png" >/dev/null

if xcrun --find actool >/dev/null 2>&1 &&
   xcrun actool "$icon" --compile "$resources" --app-icon AppIcon \
       --platform macosx --target-device mac --minimum-deployment-target 13.0 \
       --development-region en --enable-on-demand-resources NO \
       --output-partial-info-plist "$work/icon.plist" >&2 &&
   test -s "$resources/Assets.car"; then
    /usr/libexec/PlistBuddy -c 'Add :CFBundleIconName string AppIcon' "$app/Contents/Info.plist"
elif [[ "${1:-}" == "--release" ]]; then
    printf 'Release builds require Xcode 26 or later to compile the themed icon.\n' >&2
    exit 1
fi

if [[ ! -s "$resources/AppIcon.icns" || -z "$(plutil -extract CFBundleIconName raw "$app/Contents/Info.plist" 2>/dev/null || true)" ]]; then
    iconset="$work/AppIcon.iconset"
    mkdir -p "$iconset"
    sed '1a\
  <rect x="84" y="84" width="856" height="856" rx="184" fill="#ebebeb"/>
' "$mark" > "$work/fallback.svg"
    for size in 16 32 128 256 512; do
        sips -s format png -z "$size" "$size" "$work/fallback.svg" --out "$iconset/icon_${size}x${size}.png" >/dev/null
        retina=$((2 * size))
        sips -s format png -z "$retina" "$retina" "$work/fallback.svg" --out "$iconset/icon_${size}x${size}@2x.png" >/dev/null
    done
    iconutil -c icns "$iconset" -o "$resources/AppIcon.icns"
fi

executable="$app/Contents/MacOS/WallpaperPlus"
architectures="$(uname -m)"
if [[ "${1:-}" == "--release" ]]; then
    architectures="arm64 x86_64"
fi
binaries=()
for arch in $architectures; do
    binary="$work/WallpaperPlus-$arch"
    xcrun swiftc -swift-version 6 -O -target "$arch-apple-macosx13.0" Sources/*.swift -o "$binary"
    binaries+=("$binary")
done
if [[ ${#binaries[@]} == 1 ]]; then
    cp "${binaries[0]}" "$executable"
else
    xcrun lipo -create "${binaries[@]}" -output "$executable"
fi
codesign --force --sign - "$app"
codesign --verify --strict "$app"
printf '%s\n' "$PWD/$app"

if [[ "${1:-}" == "--release" ]]; then
    (
        cd build
        ditto -c -k --keepParent "Wallpaper+.app" WallpaperPlus-macos.zip
        shasum -a 256 WallpaperPlus-macos.zip > WallpaperPlus-macos.zip.sha256
    )
fi
