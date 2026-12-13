# Regenerates the raster assets from assets/logo.svg.
#
# assets/logo.svg is the only hand-written image in this repository. Everything
# below it is generated, never edited:
#
#   og-image.png        1200x630  social preview card
#   icon-512.png         512x512  manifest icon
#   icon-192.png         192x192  manifest icon
#   apple-touch-icon.png 180x180  iOS home screen
#   favicon.ico       16..64 px  browser tab icon
#
# There is no ImageMagick, no rsvg-convert and no Inkscape on this machine, so the
# raster comes out of headless Edge at 2x device scale and is downscaled with
# LANCZOS by Pillow. The same pipeline the main repository uses for
# assets/logo.png.
#
#   pwsh -File tools/make-images.ps1
#
# Keep assets/logo.svg self-contained: no external fonts, images or CSS.

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$edge = 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
$python = 'E:\Programs\Miniconda3\python.exe'
$build = Join-Path $root '.build'

if (-not (Test-Path $edge)) { throw "Edge not found at $edge" }
if (-not (Test-Path $python)) { throw "Python not found at $python" }

New-Item -ItemType Directory -Force -Path $build | Out-Null

$logo = Get-Content (Join-Path $root 'assets\logo.svg') -Raw

function Render-Png {
    param(
        [string]$Html,
        [string]$Name,
        [int]$Width,
        [int]$Height
    )

    $page = Join-Path $build "$Name.html"
    $png = Join-Path $build "$Name@2x.png"
    $profile = Join-Path $build "edge-profile-$Name"

    Set-Content -Path $page -Value $Html -Encoding utf8
    Remove-Item -Recurse -Force $profile -ErrorAction SilentlyContinue

    $uri = ([System.Uri]$page).AbsoluteUri
    & $edge `
        --headless=new `
        --disable-gpu `
        --hide-scrollbars `
        --no-first-run `
        --no-default-browser-check `
        --disable-extensions `
        --disable-sync `
        --force-device-scale-factor=2 `
        --window-size="$Width,$Height" `
        --default-background-color=00000000 `
        --user-data-dir="$profile" `
        --screenshot="$png" `
        $uri | Out-Null

    if (-not (Test-Path $png)) { throw "Edge produced no screenshot for $Name" }
    return $png
}

$ogHtml = @"
<!doctype html>
<html><head><meta charset="utf-8"><style>
  html, body { margin: 0; padding: 0; }
  body {
    width: 1200px; height: 630px; overflow: hidden;
    background: #0a1424;
    background-image:
      radial-gradient(900px 520px at 12% 6%, rgba(34,211,238,0.13), transparent 70%),
      radial-gradient(760px 460px at 96% 100%, rgba(30,48,73,0.85), transparent 68%);
    font-family: "Segoe UI", system-ui, -apple-system, sans-serif;
    display: flex; align-items: center; gap: 54px;
    padding: 0 74px; box-sizing: border-box;
  }
  .mark { flex: 0 0 306px; }
  .mark svg { display: block; width: 306px; height: 306px; }
  .text { color: #e6eef7; }
  .name { font-size: 108px; font-weight: 700; letter-spacing: -3.5px; line-height: 1; margin: 0 0 22px; }
  .tag { font-size: 37px; line-height: 1.34; color: #a9b8ca; margin: 0 0 30px; max-width: 730px; }
  .tag b { color: #22d3ee; font-weight: 600; }
  .chips { font-size: 23px; letter-spacing: 0.14em; text-transform: uppercase; color: #7e8fa6; }
  .chips span { white-space: nowrap; display: inline-block; border: 1px solid #1e3049; border-radius: 999px; padding: 9px 17px; margin-right: 10px; }
  .url { margin-top: 34px; font-size: 24px; font-family: "Cascadia Mono", Consolas, monospace; color: #22d3ee; }
</style></head>
<body>
  <div class="mark">$logo</div>
  <div class="text">
    <p class="name">sbxshell</p>
    <p class="tag">A Windows file-system sandbox<br>without a <b>VM</b>, a driver or admin rights.</p>
    <p class="chips"><span>no VM</span><span>no admin</span><span>one .exe</span></p>
    <p class="url">sbxshell.github.io</p>
  </div>
</body></html>
"@

$iconHtml = @"
<!doctype html>
<html><head><meta charset="utf-8"><style>
  html, body { margin: 0; padding: 0; background: transparent; }
  svg { display: block; width: 512px; height: 512px; }
</style></head>
<body>$logo</body></html>
"@

$ogRaw = Render-Png -Html $ogHtml -Name 'og' -Width 1200 -Height 630
$iconRaw = Render-Png -Html $iconHtml -Name 'icon' -Width 512 -Height 512

$py = @"
from PIL import Image

build = r"$build"
root  = r"$root"

og = Image.open(build + r"\og@2x.png").convert("RGBA").resize((1200, 630), Image.LANCZOS)
og.convert("RGB").save(root + r"\og-image.png", optimize=True)

icon = Image.open(build + r"\icon@2x.png").convert("RGBA")
icon512 = icon.resize((512, 512), Image.LANCZOS)
icon512.save(root + r"\icon-512.png", optimize=True)
icon.resize((192, 192), Image.LANCZOS).save(root + r"\icon-192.png", optimize=True)
icon.resize((180, 180), Image.LANCZOS).save(root + r"\apple-touch-icon.png", optimize=True)
icon.resize((256, 256), Image.LANCZOS).save(
    root + r"\favicon.ico", format="ICO",
    sizes=[(16, 16), (32, 32), (48, 48), (64, 64)])

for name in ("og-image.png", "icon-512.png", "icon-192.png", "apple-touch-icon.png", "favicon.ico"):
    import os
    print(f"{name:22} {os.path.getsize(os.path.join(root, name)):>8} bytes")
"@

$pyFile = Join-Path $build 'resize.py'
Set-Content -Path $pyFile -Value $py -Encoding utf8
& $python $pyFile
if ($LASTEXITCODE -ne 0) { throw "Pillow step failed" }

Write-Host "images regenerated from assets/logo.svg"
