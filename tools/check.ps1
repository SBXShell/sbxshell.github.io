# Validates the static site. No dependencies beyond PowerShell.
#
#   pwsh -File tools/check.ps1
#
# Checks, in order:
#   1. sitemap.xml is well-formed and every <loc> maps to a real page
#   2. site.webmanifest parses as JSON
#   3. every internal href/src resolves to a file in this repository
#   4. every HTML page has one <h1>, a canonical, a description, og:image,
#      and at least one JSON-LD block that parses
#   5. llms.txt links point at files that exist locally or at github.com
#
# Exit code 0 means clean; anything else prints the problems and exits 1.

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$base = 'https://sbxshell.github.io'
$problems = New-Object System.Collections.Generic.List[string]

function Fail([string]$message) { $script:problems.Add($message) }

function Resolve-SitePath([string]$urlPath) {
    $p = $urlPath.Split('?')[0].Split('#')[0]
    if ($p -eq '' -or $p -eq '/') { return 'index.html' }
    if ($p.EndsWith('/')) { return ($p.TrimStart('/') + 'index.html') }
    return $p.TrimStart('/')
}

# 1. sitemap
$sitemapPath = Join-Path $root 'sitemap.xml'
[xml]$sitemap = Get-Content $sitemapPath -Raw
$locs = @($sitemap.urlset.url | ForEach-Object { $_.loc })
if ($locs.Count -eq 0) { Fail 'sitemap.xml contains no <loc> entries' }
foreach ($loc in $locs) {
    if (-not $loc.StartsWith($base)) { Fail "sitemap: $loc is not under $base"; continue }
    $rel = Resolve-SitePath ($loc.Substring($base.Length))
    if (-not (Test-Path (Join-Path $root $rel))) { Fail "sitemap: $loc has no file ($rel)" }
}

# 2. manifest
$manifestPath = Join-Path $root 'site.webmanifest'
try { $null = Get-Content $manifestPath -Raw | ConvertFrom-Json }
catch { Fail "site.webmanifest is not valid JSON: $($_.Exception.Message)" }

# 3 and 4. pages
$pages = Get-ChildItem -Path $root -Filter '*.html' -Recurse |
    Where-Object { $_.FullName -notlike "*$([IO.Path]::DirectorySeparatorChar).build$([IO.Path]::DirectorySeparatorChar)*" }

if ($pages.Count -lt 7) { Fail "expected at least 7 pages, found $($pages.Count)" }

foreach ($page in $pages) {
    $rel = $page.FullName.Substring($root.Length).TrimStart('\', '/')
    $html = Get-Content $page.FullName -Raw

    $h1 = [regex]::Matches($html, '<h1[ >]')
    if ($h1.Count -ne 1) { Fail "$rel has $($h1.Count) <h1> elements" }

    if ($rel -ne '404.html') {
        if ($html -notmatch '<link rel="canonical" href="([^"]+)">') { Fail "$rel has no canonical link" }
        elseif (-not $matches[1].StartsWith($base)) { Fail "$rel canonical $($matches[1]) is not absolute" }
        if ($html -notmatch '<meta name="description" content="([^"]+)">') { Fail "$rel has no meta description" }
        elseif ($matches[1].Length -lt 60) { Fail "$rel description is too short to be useful" }
        if ($html -notmatch 'property="og:image" content="([^"]+)">') { Fail "$rel has no og:image" }
        elseif (-not $matches[1].StartsWith("$base/")) { Fail "$rel og:image must be absolute" }
    }

    foreach ($m in [regex]::Matches($html, '(?:href|src)="(/[^"#]*)"')) {
        $target = Resolve-SitePath $m.Groups[1].Value
        if (-not (Test-Path (Join-Path $root $target))) {
            Fail "$rel links to $($m.Groups[1].Value) which does not exist ($target)"
        }
    }

    $blocks = [regex]::Matches($html, '(?s)<script type="application/ld\+json">(.*?)</script>')
    # 404.html is noindex; structured data there would be noise, not signal.
    if ($blocks.Count -eq 0 -and $rel -ne '404.html') { Fail "$rel has no JSON-LD" }
    foreach ($b in $blocks) {
        try { $null = $b.Groups[1].Value | ConvertFrom-Json }
        catch { Fail "$rel has JSON-LD that does not parse: $($_.Exception.Message)" }
    }
}

# 5. llms.txt
$llms = Get-Content (Join-Path $root 'llms.txt') -Raw
foreach ($m in [regex]::Matches($llms, '\]\((https?://[^)]+)\)')) {
    $u = $m.Groups[1].Value
    if ($u.StartsWith("$base/")) {
        $target = Resolve-SitePath ($u.Substring($base.Length))
        if (-not (Test-Path (Join-Path $root $target))) { Fail "llms.txt links to $u which does not exist" }
    }
    elseif (-not $u.StartsWith('https://github.com/SBXShell/')) {
        Fail "llms.txt links to an unexpected host: $u"
    }
}

# Reports
$required = @('robots.txt', 'sitemap.xml', 'llms.txt', 'llms-full.txt', 'favicon.ico',
              'og-image.png', 'icon-192.png', 'icon-512.png', 'apple-touch-icon.png',
              'site.webmanifest', '404.html', '.nojekyll', 'CNAME')
foreach ($f in $required) {
    if ($f -eq 'CNAME') { continue }  # only present once a custom domain is attached
    if (-not (Test-Path (Join-Path $root $f))) { Fail "missing required file: $f" }
}

if ($problems.Count -gt 0) {
    Write-Host "FAILED ($($problems.Count))" -ForegroundColor Red
    $problems | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
    exit 1
}

Write-Host "OK — $($pages.Count) pages, $($locs.Count) sitemap entries, all links resolve" -ForegroundColor Green
