# Light theme adaptation audit

## Scope

Included: every custom popup dialog, popover, toolbar, sub-toolbar, and transient HUD outside Settings and the History panel

Excluded by product requirement:

- Settings window and Settings panes
- History floating panel and notch panel
- Image-content overlays whose fixed contrast is part of the editing result rather than app chrome, such as selection handles, crop masks, and pinned text paper

## Inventory

The inventory below covers the remaining controls outside the settings window and history panel.

| Group | Surfaces | Count | Adaptation |
| --- | --- | ---: | --- |
| Editor chrome | Primary toolbar, side toolbar, color and size sub-toolbar, mosaic sub-toolbar, text sub-toolbar and emoji sub-toolbar | 6 | Adaptive backgrounds, borders, icons, separators, sliders, checkboxes, and selected states |
| Editor popups | Emoji picker | 1 | Adaptive popover background, border, hover, and selected states |
| Scroll capture | Hint, active control, crop confirm control, preview | 4 | Adaptive floating backgrounds and control colors |
| Pin toolbars | Image pin toolbar, text pin toolbar | 2 | Adaptive capsule backgrounds, borders, labels, and icons |
| Custom dialogs | Image Merge window, History item preview and action tooltip | 2 | Removed forced dark appearance, adopted semantic text and surfaces, refreshed layer colors on appearance changes |
| Transient HUDs | Toast, tooltip, cursor chip, countdown, update progress, upload progress, recording HUD | 7 | Adaptive floating surfaces, borders, text, indicators, and live appearance refresh |
| Native AppKit dialogs | `NSAlert` and system file panels | — | Inherit the system appearance from the parent window |

## Root causes

- The update progress window forced a dark appearance
- Editor and pin toolbars used fixed dark gray fills plus white icons and separators
- Several layer-backed controls converted semantic `NSColor` values to `CGColor` only once, so they could become stale after a live system appearance change

## Implementation contract

- `AdaptiveChrome` owns the semantic floating, toolbar, panel, popover, card, border, separator, and selected-state colors
- Custom drawing reads dynamic AppKit colors at draw time
- Layer-backed reusable surfaces resolve their colors against `effectiveAppearance` and reapply them from `viewDidChangeEffectiveAppearance`
- Accent-green selected states retain white foregrounds for contrast in both appearances
- The app theme preserves the original image colors
