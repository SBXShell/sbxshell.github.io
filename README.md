# sbxshell.github.io

The documentation site for [sbxshell](https://github.com/SBXShell/SBXShell), served at
**https://sbxshell.github.io/**.

This repository is the [organisation root site](https://docs.github.com/en/pages/getting-started-with-github-pages/about-github-pages#types-of-github-pages-sites),
which is why the site lives at the host root and `/robots.txt`, `/sitemap.xml`, `/llms.txt` and
`/.well-known`-style paths all resolve without a prefix.

## What it is, and is not

- **No build step.** The HTML in the tree is the HTML that is served. There is no generator, no
  template engine, no npm, no Ruby, no Jekyll — `.nojekyll` makes sure GitHub serves the files
  verbatim.
- **No JavaScript.** Not one line, on any page. Everything works with scripting disabled.
- **No external requests.** One stylesheet, system fonts, no CDN, no analytics, no tracking
  pixels, no fonts from Google. The page loads from one origin and nothing else.
- **One stylesheet.** `assets/style.css`, hand-written, with a `prefers-color-scheme` light mode.
- **Rasters are generated.** `assets/logo.svg` is the only hand-written image; every PNG and the
  favicon are derived from it by `tools/make-images.ps1`.

## Layout

```
index.html            /                      what sbxshell is, the three layers, requirements
how-it-works/         /how-it-works/          the mechanism, step by step, with the SDDL
limits/               /limits/                threat model and every caveat worth knowing
compare/              /compare/               vs Windows Sandbox, AppContainer, WDAC, Sandboxie, VMs
openssh/              /openssh/               the Windows OpenSSH ForceCommand recipe
install/              /install/               download, verify, build, configure, undo
faq/                  /faq/                   short self-contained answers
license/              /license/               who the dual license covers
404.html              any missing path        GitHub Pages serves this for unknown paths
robots.txt            /robots.txt             crawl policy, sitemap pointer
sitemap.xml           /sitemap.xml            the eight pages, with lastmod
llms.txt              /llms.txt               curated map for language models
llms-full.txt         /llms-full.txt          the whole site as one Markdown document
site.webmanifest      /site.webmanifest       name, icons, theme colour
assets/style.css      the one stylesheet
assets/logo.svg       the mark: a shell prompt on the dial of a riveted safe door
icon-192.png  icon-512.png  apple-touch-icon.png  favicon.ico  og-image.png
tools/make-images.ps1 regenerates every raster above from assets/logo.svg
tools/check.ps1       validates the site (see below)
```

## Publishing

GitHub Pages is configured for this repository as **Deploy from a branch → `main` → `/` (root)**.
Pushing to `main` publishes. There is nothing else to run.

There is deliberately no custom domain: no `CNAME` file, no DNS. `https://sbxshell.github.io/` is
the canonical origin, and every `<link rel="canonical">`, `og:url`, sitemap entry and JSON-LD `@id`
is written against it. If a domain is ever added, all of those have to change together — that is a
site-wide edit, not a one-line change.

## Editing rules

1. **The main repository is the source of truth for behaviour.** If `README.md`, `USAGE.md` or
   `LICENSE.md` there says something else, this site is wrong. Fix the site.
2. **Never paraphrase a flag.** Link to `USAGE.md` instead of restating a flag's exact semantics.
   The site explains *why*; the reference explains *what*.
3. **One definition, everywhere.** The canonical sentence is:

   > sbxshell runs a Windows program, usually a shell, under a restricted copy of your own token
   > and confines its writes to the folders you name — no virtual machine, no container, no driver
   > and no administrator rights.

   It appears verbatim on the home page, in `llms.txt`, in `llms-full.txt` and in the
   `SoftwareApplication` description. Change it in all of them or not at all; a tool that cannot
   be quoted consistently cannot be cited.
4. **Say what it does not do.** Every page that claims a capability also states the matching
   limitation. The Limits page is not a disclaimer bolted on at the end, it is the reason the tool
   is credible.
5. **License framing is exact.** sbxshell is *source-available, dual-licensed*. Never "open
   source". The eligibility text on `/license/` mirrors `LICENSE.md` §1–§5 and must not be
   weakened or generalised. The commercial-licensing intake is a **GitHub issue** using the
   `commercial-licensing` template in the main repository — never print an email address, and
   never promise that filing the issue grants anything.
6. **No dates that drift.** Every page's colophon says "Last updated 14 December 2026". When you
   change a page meaningfully, update that date and the sitemap `<lastmod>`.

## Keeping it in sync with a release

When the version changes, update all of these in the same commit:

- [ ] `softwareVersion` in the `SoftwareApplication` JSON-LD on `index.html`
- [ ] "Describes sbxshell 0.1.x" in the colophon of **all nine** pages (including `404.html`)
- [ ] "Last updated <date>" on all pages, and the `<lastmod>` values in `sitemap.xml`
- [ ] `version described` and `last updated` in the header block of `llms-full.txt`
- [ ] Any command line that shows a version, e.g. the `sbxshell -version` example on `/install/`
- [ ] Any changed flag, limit or requirement, on the page that describes it *and* in `llms-full.txt`

Then:

```powershell
pwsh -File tools/check.ps1
```

## Validation

`tools/check.ps1` fails the build if any of this breaks:

- `sitemap.xml` is not well-formed, or a `<loc>` has no page behind it
- `site.webmanifest` is not valid JSON
- an internal `href` or `src` points at a file that does not exist
- a page has zero or more than one `<h1>`
- a page is missing its canonical link, meta description or `og:image`
- a `<script type="application/ld+json">` block does not parse
- `llms.txt` links somewhere unexpected
- a required file (robots, sitemap, both llms files, every icon, the manifest, `.nojekyll`) is missing

It exits non-zero and prints every problem it found. Run it before every push.

## Regenerating the images

```powershell
pwsh -File tools/make-images.ps1
```

The machine has no ImageMagick, no `rsvg-convert` and no Inkscape, so the script renders the SVG
in headless Edge at 2× device scale and downscales with Pillow (`LANCZOS`), the same pipeline the
main repository uses for `assets/logo.png`. It writes `og-image.png` (1200×630), `icon-192.png`,
`icon-512.png`, `apple-touch-icon.png` (180×180) and `favicon.ico` (16/32/48/64).

Keep `assets/logo.svg` self-contained — no external fonts, images or CSS — or the generated
rasters stop matching it.

Note for anyone screenshotting this site in headless Edge: `--screenshot` in this Edge build does
not decode SVG images at all (even a trivial circle fails), so the header mark appears broken in
local captures while being fine in every real browser. That is why the header uses `icon-192.png`
and the SVG is used only for the `<link rel="icon">` and the manifest.

## Known issues

- None. The `LICENSE.md` placeholder address that used to be listed here is gone: commercial
  licensing inquiries now go through the
  [Commercial licensing issue template](https://github.com/SBXShell/SBXShell/issues/new?template=commercial-licensing.yml),
  which is documented in `LICENSE.md` §4, on `/license/` and in the main repository's README.

## License

The text and the design of this site are © 2026 The sbxshell Authors. The tool it documents is
dual-licensed under the terms in
[`LICENSE.md`](https://github.com/SBXShell/SBXShell/blob/main/LICENSE.md).
