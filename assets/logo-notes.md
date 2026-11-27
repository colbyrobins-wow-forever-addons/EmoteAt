# Emote At logo

Original artwork, hand-written as SVG (`logo.svg`); no AI image generator,
game art, or other projects' artwork was used.

- Concept: a gold "@" ("emote **at**") inside a ring of eight gold-trimmed,
  dark bronze emote buttons, echoing the in-game wheel. The upper-right button
  glows as if hovered, with a short gold pointer toward it.
- Palette: metallic gold gradient (#fff0b8 to #7a5210) on a dark bronze radial
  background (#2b2014 to #050302).
- The "@" uses the system Georgia Bold font, so re-renders need Georgia
  installed (present on Windows).

## Rendering

From the repository root in PowerShell, with Chrome installed:

```powershell
$url = "file:///" + ("$PWD\assets\logo.svg" -replace '\','/')
& "C:\Program Files\Google\Chrome\Application\chrome.exe" --headless=new --disable-gpu `
    --hide-scrollbars --window-size=1024,1024 --screenshot="$env:TEMP\logo-1024.png" $url
```

Then save `logo-1024.png` as is and a 400x400 Lanczos downscale as
`logo.png` (the CurseForge project logo).
