#!/bin/bash
set -euo pipefail

cleanup_install() {
    local work="$1" destination="$2"
    if [[ -e "$work/previous.app" && ! -e "$destination" ]]; then
        if ! mv "$work/previous.app" "$destination"; then
            printf 'Previous app is at %s/previous.app.\n' "$work" >&2
            return 1
        fi
    fi
    rm -r -- "$work"
}

install_wallpaper_plus() {
    if [[ "$(uname -s)" != Darwin || "$(sw_vers -productVersion | cut -d. -f1)" -lt 13 ]]; then
        printf 'Wallpaper+ requires macOS 13 or later.\n' >&2
        exit 1
    fi

    local apps=/Applications
    if [[ ! -w "$apps" || ( ! -e "$apps/Wallpaper+.app" && -e "$HOME/Applications/Wallpaper+.app" ) ]]; then
        apps="$HOME/Applications"
    fi
    mkdir -p "$apps"

    local bundle_id=com.fondocontinuo.macos
    local destination="$apps/Wallpaper+.app"
    if [[ -e "$destination" || -L "$destination" ]]; then
        if [[ -L "$destination" || "$(plutil -extract CFBundleIdentifier raw "$destination/Contents/Info.plist" 2>/dev/null || true)" != "$bundle_id" ]]; then
            printf 'A different app already exists at %s.\n' "$destination" >&2
            exit 1
        fi
    fi

    local work
    work=$(mktemp -d "$apps/.wallpaper-plus.XXXXXX")
    trap "$(printf 'cleanup_install %q %q' "$work" "$destination")" EXIT
    local release=https://github.com/jmpanozzoz/wallpaper-plus/releases/latest/download
    local archive=WallpaperPlus-macos.zip
    curl --proto '=https' -fsSL --retry 3 "$release/$archive" -o "$work/$archive"
    curl --proto '=https' -fsSL --retry 3 "$release/$archive.sha256" -o "$work/$archive.sha256"
    (cd "$work" && shasum -a 256 -c "$archive.sha256")
    ditto -x -k "$work/$archive" "$work"
    local incoming="$work/Wallpaper+.app"
    codesign --verify --strict --all-architectures -R="identifier \"$bundle_id\"" "$incoming"

    if [[ -e "$destination" ]]; then
        mv "$destination" "$work/previous.app"
    fi
    mv "$incoming" "$destination"
    printf 'Installed %s\n' "$destination"
}

install_wallpaper_plus
