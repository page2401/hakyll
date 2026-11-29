{-# LANGUAGE OverloadedStrings #-}

-- | Hakyll 4.16.2.0 + Pandoc 3.1.3 Monad EDSL static compiler for page2401/hakyll.
--
-- Empirical notes on Ubuntu 24.04 system Haskell toolchain:
--   * ghc 9.4.7 + hakyll 4.16.2.0 + pandoc 3.1.3 + skylighting 0.13.4.1
--   * Text.Pandoc.Extensions in pandoc 3.1.3 (pandoc-types 1.23.1) does NOT yet
--     define Ext_alerts (GitHub `> [!NOTE]` alerts were added upstream in Pandoc 3.1.9 / 3.2).
--     Section 2 of 01-annotations.md therefore uses native Pandoc Ext_fenced_divs
--     (`::: {.callout .callout-note}`), while Section 4 preserves raw `> [!NOTE]`
--     to empirically demonstrate unpatched Pandoc 3.1.3 blockquote fallback.
--   * Hakyll's signature `relativizeUrls` step rewrites root-anchored links (`/css/...`,
--     `/vendor/...`, `/01-annotations/`) into depth-accurate relative URLs (`./`, `../`,
--     `../../../`), allowing the exact same `_site/` artifact to run with zero external
--     CDN requests at both `/` and `/hakyll/`.
module Main (main) where

import Data.Aeson (Value, encode, object, (.=))
import Data.Char (isSpace)
import Data.List (isPrefixOf, isSuffixOf)
import Data.Maybe (fromMaybe)
import qualified Data.Text.Lazy as TL
import qualified Data.Text.Lazy.Encoding as TLE
import Hakyll
import System.FilePath (dropExtension, takeDirectory, takeFileName, (</>))
import Text.Pandoc.Highlighting (pygments, styleToCss)
import Text.Pandoc.Options
  ( Extension (..)
  , HTMLMathMethod (..)
  , ReaderOptions (..)
  , WriterOptions (..)
  , enableExtension
  )

siteConfig :: Configuration
siteConfig =
  defaultConfiguration
    { destinationDirectory = "_site"
    , storeDirectory       = "_cache"
    , tmpDirectory         = "_cache/tmp"
    }

main :: IO ()
main = hakyllWith siteConfig $ do
  -- 1. Copy local vendor assets (KaTeX 0.19.1 + WOFF2 fonts + Mermaid 12.3.0)
  match "vendor/**" $ do
    route idRoute
    compile copyFileCompiler

  -- 2. Copy client-side enhancement & offline search UI script
  match "js/*" $ do
    route idRoute
    compile copyFileCompiler

  -- 3. Compress main stylesheet + emit compile-time Skylighting Pygments CSS
  match "css/*" $ do
    route idRoute
    compile compressCssCompiler

  create ["css/syntax.css"] $ do
    route idRoute
    compile $ makeItem (compressCss (styleToCss pygments))

  -- 4. Precompile HTML templates
  match "templates/*" $ compile templateBodyCompiler

  -- 5. Compile all 6 benchmark chapters + 2 nested pages via Pandoc EDSL
  match "docs/**" $ do
    route cleanRoute
    compile $
      pandocCompilerWith customReaderOptions customWriterOptions
        >>= saveSnapshot "content"
        >>= loadAndApplyTemplate "templates/default.html" docCtx
        >>= relativizeUrls

  -- 6. Pure Haskell static search index rule over compiled Pandoc snapshots
  create ["search_index.json"] $ do
    route idRoute
    compile $ do
      items <- loadAllSnapshots "docs/**" "content"
      docsJson <- mapM itemToSearchDoc items
      let payload =
            object
              [ "config"
                  .= object
                    [ "lang"      .= (["zh", "en"] :: [String])
                    , "engine"    .= ("Hakyll Rules + Pandoc Snapshot" :: String)
                    , "hakyll"    .= ("4.16.2.0" :: String)
                    , "pandoc"    .= ("3.1.3" :: String)
                    ]
              , "docs" .= docsJson
              ]
      makeItem (TL.unpack (TLE.decodeUtf8 (encode payload)))

-- | Map `docs/index.md` -> `index.html`,
-- `docs/01-annotations.md` -> `01-annotations/index.html`,
-- `docs/04-directory/index.md` -> `04-directory/index.html`,
-- `docs/04-directory/nested/01-order-and-url.md` -> `04-directory/nested/01-order-and-url/index.html`.
cleanRoute :: Routes
cleanRoute = customRoute $ \ident ->
  let srcPath  = toFilePath ident
      relPath  = if "docs/" `isPrefixOf` srcPath then drop 5 srcPath else srcPath
      fileName = takeFileName relPath
      dirName  = takeDirectory relPath
   in if fileName == "index.md"
        then
          if dirName == "."
            then "index.html"
            else dirName </> "index.html"
        else dropExtension relPath </> "index.html"

-- | Enable Pandoc Markdown & GFM-adjacent extensions supported in Pandoc 3.1.3.
customReaderOptions :: ReaderOptions
customReaderOptions =
  let baseExts = readerExtensions defaultHakyllReaderOptions
      enabled =
        foldr
          enableExtension
          baseExts
          [ Ext_fenced_divs
          , Ext_backtick_code_blocks
          , Ext_fenced_code_attributes
          , Ext_tex_math_dollars
          , Ext_all_symbols_escapable
          , Ext_raw_html
          , Ext_markdown_in_html_blocks
          , Ext_pipe_tables
          , Ext_yaml_metadata_block
          , Ext_gfm_auto_identifiers
          , Ext_strikeout
          , Ext_task_lists
          ]
   in defaultHakyllReaderOptions { readerExtensions = enabled }

-- | Static Skylighting (`pygments`) syntax highlighting + Pandoc KaTeX span output
-- (`<span class="math inline">` / `<span class="math display">`, zero CDN injection).
customWriterOptions :: WriterOptions
customWriterOptions =
  defaultHakyllWriterOptions
    { writerHighlightStyle = Just pygments
    , writerHTMLMathMethod = KaTeX ""
    }

docCtx :: Context String
docCtx =
  mconcat
    [ field "root" (fmap (maybe "." toSiteRoot) . getRoute . itemIdentifier)
    , field "sourcePath" (pure . toFilePath . itemIdentifier)
    , navActiveField "active_index"      "docs/index.md"
    , navActiveField "active_01"         "docs/01-annotations.md"
    , navActiveField "active_02"         "docs/02-diagrams.md"
    , navActiveField "active_03"         "docs/03-math.md"
    , navActiveField "active_04"         "docs/04-directory/index.md"
    , navActiveField "active_04_nested1" "docs/04-directory/nested/01-order-and-url.md"
    , navActiveField "active_04_nested2" "docs/04-directory/nested/02-sidebar-sync.md"
    , navActiveField "active_05"         "docs/05-code-blocks.md"
    , defaultContext
    ]

navActiveField :: String -> FilePath -> Context a
navActiveField key expectedPath = field key $ \item ->
  pure $
    if toFilePath (itemIdentifier item) == expectedPath
      then "active"
      else ""

itemToSearchDoc :: Item String -> Compiler Value
itemToSearchDoc item = do
  let ident = itemIdentifier item
  mRoute <- getRoute ident
  mTitle <- getMetadataField ident "title"
  mDesc  <- getMetadataField ident "description"
  let rawRoute = fromMaybe "" mRoute
      cleanLoc = stripIndexSuffix rawRoute
      titleStr = fromMaybe (toFilePath ident) mTitle
      descStr  = fromMaybe "" mDesc
      plain    = collapseSpaces (unescapeBasicEntities (stripTags (itemBody item)))
      combined = collapseSpaces (descStr ++ " " ++ plain)
  pure $
    object
      [ "location" .= cleanLoc
      , "title"    .= titleStr
      , "text"     .= combined
      ]

stripIndexSuffix :: String -> String
stripIndexSuffix r
  | r == "index.html" = ""
  | "/index.html" `isSuffixOf` r = take (length r - length ("index.html" :: String)) r
  | otherwise = r

collapseSpaces :: String -> String
collapseSpaces = unwords . words . map (\c -> if isSpace c then ' ' else c)

unescapeBasicEntities :: String -> String
unescapeBasicEntities [] = []
unescapeBasicEntities s
  | "&amp;"  `isPrefixOf` s = '&'  : unescapeBasicEntities (drop 5 s)
  | "&lt;"   `isPrefixOf` s = '<'  : unescapeBasicEntities (drop 4 s)
  | "&gt;"   `isPrefixOf` s = '>'  : unescapeBasicEntities (drop 4 s)
  | "&quot;" `isPrefixOf` s = '"'  : unescapeBasicEntities (drop 6 s)
  | "&#39;"  `isPrefixOf` s = '\'' : unescapeBasicEntities (drop 5 s)
  | otherwise               = head s : unescapeBasicEntities (tail s)
