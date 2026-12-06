# Pixelscape

An animated pixel-art desktop wallpaper for macOS. A native port of the
Android live wallpaper
[Pixelscapes Wallpaper](https://play.google.com/store/apps/details?id=com.brethudson.starswallpaper)
by Bret Hudson and Jared Cohen, rebuilt from the decompiled app with a
Metal renderer.

## Why

I've used Pixelscapes on my phone since 2019 and love it, but it only
exists for Android. I wanted it on my Mac too, so I ported it.

## Features

- Three scenes from the original app, Night Stars, Day and Ocean,
  rendered exactly as on Android: same sprites, timings, parallax and
  shader.
- Optional switching by time of day: Ocean from 5 AM, Day from 1 PM,
  Night Stars from 9 PM.
- Left-to-right motion as in the original, or right to left with every
  creature turned to face its new direction.
- Runs at each display's native refresh rate and resolution, on every
  desktop and behind fullscreen apps.
- Pauses itself whenever the wallpaper is covered, using no CPU behind a
  fullscreen app.

## Install

Download `Pixelscape.dmg` from the
[latest release](https://github.com/pujan-modha/pixelscape/releases/latest),
open it and drag Pixelscape to Applications.

The app isn't notarized by Apple, so macOS blocks it the first time. Open
it once, then go to **System Settings › Privacy & Security** and click
**Open Anyway**.

## Requirements

- macOS 14 or later
- Xcode 16 or later to build

## Building

```sh
./Scripts/build-app.sh
cp -R build/Pixelscape.app /Applications/
open /Applications/Pixelscape.app
```

The script builds a universal release, assembles the app bundle and
signs it ad hoc. Set `CODESIGN_IDENTITY` to sign with a Developer ID.

## Usage

Pixelscape lives in the menu bar. Choose a scene there, or open
**Settings…** for time-of-day switching, direction, per-scene speed,
pausing and launch at login. The menu bar icon can be hidden in
Settings; opening Pixelscape again brings it back.

## How it works

macOS does not let third-party software provide an animated desktop
wallpaper: dynamic wallpapers are still images, aerial videos only
animate on the lock screen, and wallpaper extensions require a private
Apple entitlement. Like every live wallpaper app, Pixelscape draws in
borderless windows in the desktop layer, below the desktop icons.

- **One window per Space.** macOS slides a window that belongs to one
  Space along with it during a swipe, but leaves out windows that join
  every Space. Pixelscape adds a window to each desktop when it is first
  visited, and a fullscreen auxiliary window behind each fullscreen app.
  Spaces are identified with the private `CGSCopyManagedDisplaySpaces`
  call, resolved at runtime. Without it, a single window joins all Spaces.
- **One shared timeline.** Every window renders the same scene state and
  animates only while macOS reports it visible, which happens as soon as
  a swipe starts.
- **The desktop picture follows the scene.** Mission Control draws parts
  of its interface from each Space's desktop picture, so every Space is
  pointed at a snapshot of the current scene. A scene change rewrites the
  snapshot and restarts the wallpaper agent so that all Spaces reload it.

## Project layout

```text
Sources/PixelscapeCore    Scenes, animation engine and Metal renderer
Sources/Pixelscape        The macOS app: menu bar, settings, desktop windows
Scripts                   App bundle build script
Support                   Info.plist and app icon
```

## Credits

All artwork and the original wallpaper are by
[Jared Cohen](https://jareddraws.com) (art) and
[Bret Hudson](https://www.brethudson.com) (code). If you have an Android
device, get the original on
[Google Play](https://play.google.com/store/apps/details?id=com.brethudson.starswallpaper).

## License

The code is released under the [MIT License](LICENSE).

The artwork in `Sources/PixelscapeCore/Resources` and
`Support/AppIcon.icns` is not covered by that license. It is © Bret Hudson
and Jared Cohen, from the Android app *Pixelscapes Wallpaper*, and remains
their property.
