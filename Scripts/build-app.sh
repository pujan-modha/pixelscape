#!/bin/zsh
set -euo pipefail

cd "$(dirname "$0")/.."

readonly product="Pixelscape"
readonly deployment_target="14.0"
readonly app="build/$product.app"
readonly identity="${CODESIGN_IDENTITY:--}"
readonly sdk_version="$(xcrun --sdk macosx --show-sdk-version)"

binaries=()
for architecture in arm64 x86_64; do
    build_options=(
        --configuration release
        --triple "$architecture-apple-macosx$deployment_target"
        --scratch-path ".build/$architecture"
        -Xlinker -platform_version -Xlinker macos -Xlinker "$deployment_target" -Xlinker "$sdk_version"
    )
    swift build "${build_options[@]}"
    binaries+=("$(swift build "${build_options[@]}" --show-bin-path)")
done

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
lipo -create "${binaries[@]/%//$product}" -output "$app/Contents/MacOS/$product"
cp -R "${binaries[1]}/${product}_PixelscapeCore.bundle" "$app/Contents/Resources/"
cp Support/Info.plist "$app/Contents/Info.plist"
cp Support/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"

codesign --force --options runtime --timestamp=none --sign "$identity" "$app"
codesign --verify --strict "$app"

echo "Built $app"
