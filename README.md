# Haskell Hakyll 4.16 + Pandoc 3.1.3 Benchmark Subsite (`page2401/hakyll`)

Standalone **Haskell [`Hakyll`](https://jaspervdj.be/hakyll/) (`4.16.2.0`) + [`Pandoc`](https://pandoc.org/) (`3.1.3`) + [`Skylighting`](https://github.com/jgm/skylighting) (`0.13.4.1`)** static site compiler benchmark subsite for [`page2401.github.io`](https://page.2401.xyz/), mounted at `/hakyll/` under strict zero-external-CDN (`strictZeroCdn: true`) rules.

## Locked Toolchain (`ssg-lock.json`)

- **GHC**: `9.4.7` (`-O2 -threaded`)
- **Hakyll**: `4.16.2.0`
- **Pandoc**: `3.1.3` (`pandoc-types 1.23.1`)
- **Skylighting**: `0.13.4.1` (`writerHighlightStyle = Just pygments`)
- **Local Vendor Assets**: `KaTeX 0.19.1` (`vendor/katex.min.css`, `vendor/katex.min.js`, `vendor/fonts/*.woff2`) & `Mermaid 12.3.0` (`vendor/mermaid.min.js`)

## Key Architectural & Empirical Notes

1. **Monad EDSL (`site.hs`)**: Routes (`cleanRoute`), Pandoc reader/writer options, template application (`templates/default.html`), `relativizeUrls` depth-aware URL rewriting, compile-time Skylighting CSS (`css/syntax.css`), and static full-text search index generation (`create ["search_index.json"]` over `loadAllSnapshots "docs/**" "content"`) are all defined in pure Haskell.
2. **Pandoc `3.1.3` & `Ext_alerts`**: In `pandoc 3.1.3`, `Text.Pandoc.Extensions.Extension` does **not** yet define `Ext_alerts` (GitHub-style `> [!NOTE]` alerts were added upstream in `Pandoc >= 3.1.9 / 3.2`). Section 2 of `docs/01-annotations.md` uses Pandoc's idiomatic `Ext_fenced_divs` (`::: {.callout .callout-note}`), while Section 4 preserves raw `> [!NOTE]` verbatim to faithfully demonstrate unpatched `pandoc 3.1.3` blockquote fallback.
3. **Subpath-Agnostic `>>= relativizeUrls`**: Hakyll's signature `relativizeUrls` compiler step rewrites all `/...` links and asset paths into depth-accurate relative paths (`./`, `../`, `../../../`), enabling identical static serving at `/` and `/hakyll/` with `0` external HTTP requests.

## Local Build

```bash
# Compiles site.hs -> .bin/site (if missing or outdated) and runs ./.bin/site rebuild -> _site/
bash scripts/build.sh
```
