# README screenshot exercise

Use the fictional design review page to create spotlight, magnifier and editor examples.

## Capture the source

From this directory, serve `index.html` with a local HTTP server:

```bash
python3 -m http.server 48763 --bind 127.0.0.1
```

Open `http://127.0.0.1:48763/` in Safari. This example was composed with a 1249 × 836 point Safari window, on a 2× Retina display. Use the real window catalog to discover its current ID:

```bash
CAPSHE="/Applications/Capshe.app/Contents/MacOS/Capshe"
"$CAPSHE" agent windows --owner Safari --title 'Release Studio' --pretty
"$CAPSHE" agent capture --window-id ACTUAL_ID --out /tmp/source.png
```

Inspect the PNG. `marks.json`, `spotlight.json`, and `magnifier.json` expect 2498 × 1672 input pixels. If the window layout differs, update both the marks and `imageSize` after inspection. Never simply change the dimension guard to suppress an error.

```bash
"$CAPSHE" agent validate --input /tmp/source.png --spec marks.json
"$CAPSHE" agent annotate --input /tmp/source.png --spec marks.json --out /tmp/annotated.png
open -a /Applications/Capshe.app /tmp/annotated.png
```

## Render the examples

Capture the editor as `/tmp/editor.png` and check the dimensions and crop in
`editor-frame.json` against the capture. Run the following from this directory.

```bash
./render.sh /tmp/source.png /tmp/editor.png /tmp/examples
```
