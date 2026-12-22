# Capshe

macOS menu bar screenshot tool. Open `Capshe.xcodeproj` and select the shared
`Capshe` scheme. Swift Package Manager supplies Sparkle to the main app only.

## Product identity

The macOS app is Capshe (`io.github.sha2kyou.capshe`), with a separate
`.ShareExtension` and the `capshe` URL scheme. Use this namespace for new
components. The repository is `sha2kyou/Capshe`. Keep app links in
`ProjectLinks.swift` and keep the Sparkle feed URL in `Capshe/App/Info.plist` aligned with the release workflow.

## Build & Run

After each completed code change, build, install, and run the app:

```bash
bash scripts/rebuild-and-open.sh
```

This script builds the app bundle, replaces the installed app, launches it, and
confirms the process started. Run it once after the final edit in a related set
of changes, and rerun it if code or resources change afterward. Documentation-only
changes do not require an app restart.

Do not run `scripts/compile-check.sh`, `xcodebuild test`, other test commands, or
interactive UI checks unless the user explicitly requests testing or UI
verification. Launching the app confirms startup only; do not claim that the
changed behavior was tested. After the app starts, hand off the result.

## Interactive UI Testing (Only When Explicitly Requested)

Capshe is an `LSUIElement` menu-bar app, so the macOS frontmost application is
often ChatGPT, Terminal, Finder, or another unrelated app even while a Capshe
panel is visible. Do not infer the UI automation target from the frontmost app.
If the user explicitly requests interactive UI testing, use this workflow:

1. Ensure the installed app matches the current source and resources, following
   Build & Run above. Reuse an already current build.
2. Confirm that the intended Capshe surface exists before sending input:

   ```bash
   /Applications/Capshe.app/Contents/MacOS/Capshe agent windows \
     --owner Capshe --all --pretty
   ```

   Verify `ownerName`, `ownerPID`, window frame, and layer. A shallow
   Accessibility tree is normal for custom AppKit panels and is not evidence
   that another app should be targeted.
3. Lock every state read and UI action to `/Applications/Capshe.app` using the
   current tool's documented app-targeting API. Do not begin with a generic
   frontmost app, reuse another app's element index, or operate
   ChatGPT/Terminal/Finder to bring Capshe forward. Use app discovery only if
   targeting the exact path fails.
4. When the next action depends on UI state or element location, use fresh state.
   If the previous action already returned sufficient current state, no extra
   read is needed. Reacquire elements after rebuilds, relaunches, panel
   transitions, or layout changes.
5. Follow the current tool documentation for initialization, key syntax, and
   available pointer actions.

Dragging holds the mouse button and must not be treated as proof that ordinary
`mouseMoved`, `mouseEntered`, or hover behavior works. Verify hover-sensitive behavior with
real pointer movement when possible. If existing entry points cannot reach a
panel or hover state whose observation is necessary for this task's acceptance,
you may add a narrowly scoped `#if DEBUG` launch argument or keyboard hook.
Follow Build & Run, use the hook only to isolate the relevant behavior,
then remove it before final verification.
Search for the unique hook name afterward so temporary test code cannot ship.

When interactive UI testing is explicitly requested, final verification must
use the clean installed app after all debug hooks have been removed, following
Build & Run above. Reuse checks only if they cover this final state. Treat
incomplete Computer Use observations as a limitation, not as proof that an
`LSUIElement` surface passed or failed.

## Project Structure

- `Capshe.xcodeproj/` — App and share extension targets
- `Config/` — Shared build settings, version and target entitlements
- `Capshe/App/` — Entry point (`CapsheApplication.swift`, `AppDelegate.swift`, `Info.plist`)
- `Capshe/Capture/` — Screen capture logic (ScreenCaptureKit, selection overlay)
- `Capshe/Editor/` — Post-capture annotation editor
- `Capshe/Trigger/` — Double-tap ⌘ key detection
- `Capshe/UI/` — Status bar, toast, cursor chip
- `Capshe/Settings/` — Preferences and permissions
- `Capshe/Utilities/` — UserDefaults wrapper
- `CapsheShareExtension/` — Native Share extension
- `scripts/` — Build, installation and distribution scripts

## Key Rules

- Use SwiftUI for Settings, including the permissions pane. Prefer
  NavigationSplitView and grouped Form sections with system controls. Use
  AppKit for window lifecycle, system panels and editor integration.
- Keep capture, the annotation editor and other non-settings UI in AppKit.
- No storyboards or XIBs.
- Target macOS 26.0 or later on Apple silicon (`arm64`) only.
- All newly added user-facing copy must not end with punctuation. Punctuation
  inside the sentence is fine, but the final character of every visible string,
  tooltip, alert, toast, menu item, placeholder, and localized value must not be
  punctuation.

## Packaging Lessons

- Xcode assembles and signs the app and embeds the share extension. Declare
  resources in the appropriate target. Check both `scripts/bundle.sh` and the
  release workflow when changing resource declarations or packaging paths.
- The app and share extension share `MARKETING_VERSION` in `Config/Capshe.xcconfig`.
  Keep the Sparkle feed version aligned with the built `CFBundleVersion`.
- Treat a missing SwiftPM resource bundle as a release-blocking error, not a
  runtime fallback. The failure may only surface when a UI path first touches
  `Bundle.module`.
- When the user explicitly requests packaging or release verification, check the
  final `.app` contents directly with
  `find build/Capshe.app/Contents/Resources -maxdepth 2 -name '*.bundle'` and,
  for release builds, confirm that `lipo -archs` reports only `arm64` for both
  the app and its share extension.

## Hotspot Ownership

Apply Build & Run above to changes in these files.

- `Capshe/Editor/EditWindowController.swift` owns editor session wiring,
  toolbar callbacks, crop mode, and output actions. Keep tool
  state changes paired with toolbar/sub-toolbar updates.
- `Capshe/Editor/EditCanvasView.swift` owns annotation state, mouse handling,
  selection chrome, undo/redo, and export compositing. Preserve value-typed
  annotation mutation and snapshot-based undo.
- `Capshe/Editor/Annotations.swift` owns annotation model structs and drawing
  behavior. Keep drawing and hit-testing logic together for each annotation
  type.
- `Capshe/Settings/SettingsView.swift` owns the SwiftUI navigation and routes
  to preference panes. `SettingsWindowController` hosts the view and handles
  window presentation and dismissal. Keep persisted defaults in `Defaults.swift` aligned
  with visible controls and localized strings.
- `Capshe/Capture/PinLauncher.swift` owns pinned-image window behavior,
  toolbar visibility, drag/resize behavior, and zoom interaction. Keep hover
  affordances and the above/below-100% drag model stable.
- `Capshe/Utilities/Defaults.swift` owns persisted preferences and localized
  string accessors. Keep new settings normalized at the persistence boundary and
  add matching keys to every `Resources/*.lproj/Localizable.strings` file.
- `Capshe/Settings/UploadSettingsPane.swift` owns image-host provider settings.
  Keep provider-specific validation, default-provider selection, and stored
  credentials isolated to this settings surface and `Defaults.swift`.
- `Capshe/Trigger/HotkeyManager.swift` owns global shortcut registration and
  keyboard trigger dispatch. Keep shortcut recording, defaults, and active
  registration behavior aligned with Settings.

## Adding an Editor Tool

Whenever a new annotation/editor tool is added, it MUST also be wired into the
toolbar — a tool that isn't in `ToolbarLayout` never appears for the user.
Checklist:

- Add the `ToolbarItemID` case and update `editTool`, `symbolName`, `tooltip`,
  and the `kind` switch in `ToolbarLayout.swift`.
- Place the item in exactly one group in `ToolbarLayout.default`.
- Add the `tipXxx` localization key to `Defaults.swift` and to every
  `Resources/*.lproj/Localizable.strings` file.
- Use the user's specified toolbar position. Otherwise, follow the layout of
  similar tools and explain the choice. Ask only when the position involves an
  important product tradeoff that cannot be inferred from the existing layout
  or task context.
