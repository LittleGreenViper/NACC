# Cleandate regression tests

Run from the repository root on a Mac with Xcode selected:

```sh
Tests/run-cleandate-tests.sh
```

The suite compiles the app's deep-link parser and cleandate session directly, then runs XCTest without launching a simulator. It covers both URL schemes, temporary flags and tab indexes, invalid links, permanent and temporary date edits, background restoration, relaunch, replacement links, and incoming Watch dates.

## Localization resources

Run `python3 Tests/validate-localizations.py` to check every supported locale for duplicate keys, missing format arguments, and incorrect report spacing. The test checks that Swift looks up strings in the right tables and compares shared wording across the app, Watch, widgets, Settings, and Siri.

Repeat `--bundle` for the built iOS app, Watch app, widget, complication, and Siri extension. For Mac Catalyst, pass the app’s `Contents/Resources` directory. The test compares compiled strings with their sources and checks the main app’s permission fallbacks.

```sh
python3 Tests/validate-localizations.py --bundle /path/to/NACC.app
```

The script uses the Mac’s `plutil` and runs without a simulator. Review navigation, date editing, sharing and printing choices, and Watch pages with VoiceOver on a device to check pronunciation and interaction flow.

## Recognition images

Use `nacc://?1953-10-05/0&temp` to test a long report without replacing a saved cleandate. Repeat these checks on Keytag Array, Keytag Strip, and Medallions.

1. When the image is taller than the viewing area, confirm the last award is visible on opening.
2. Scroll toward the first award without zooming. Double-tap to return to the last award.
3. Zoom in to the 200% limit, pan, and double-tap the image. Check that both the opening size and the last award are restored.
4. Pinch in until the full image fits. A single tap in the empty space beside it should leave the image alone. A double-tap there should restore the opening view.
5. Repeat the reset with VoiceOver’s **Reset Zoom** action. Check that sharing still includes the entire image.

With just one medallion, check that it stays fully visible and that a double-tap below it also resets the view.
