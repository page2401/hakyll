---
title: "05. 高阶代码块与语法高亮"
description: "Hakyll 4.16 + Skylighting 0.13.4.1 派生版：测试编译期静态词法着色、.numberLines 行号与关键行聚焦、Diff 增删块、纯 CSS 多语言代码组及全文检索词条。"
---

# 05. 高阶代码块与语法高亮

技术文档中超过 40% 的篇幅由**代码块**与**数学公式**构成，但标准 CommonMark / GitHub Flavored Markdown 仅定义了基础围栏语言标识（```` ```ts ````）。在 **Hakyll `4.16.2.0` + Pandoc `3.1.3`** 中，开启 `Ext_fenced_code_attributes` 并设置 `writerHighlightStyle = Just pygments` 后，底层直接调用纯 Haskell 编写的 **`skylighting 0.13.4.1`** 引擎（兼容 Kate XML 语法定义），在构建期直出零客户端开销的 `<div class="sourceCode">` 静态词法 Token 标签与 `css/syntax.css` 样式表。

## 1. 代码块文件名标题栏与 Skylighting 行号属性

利用 Pandoc 围栏代码块属性语法 ```` ``` {.ts .numberLines startFrom="1"} ```` 搭配 `Ext_fenced_divs` 文件名顶栏，可在构建期直接生成带锚点行号（`#cb1-1`）的 TypeScript 静态高亮代码（含核心路由解析函数 `resolveRoute` 与 `formatDocRoute`）：

::: {.code-figure}
::: {.code-filename}
`scripts/resolve-route.ts` · Skylighting `0.13.4.1` Static Tokens
:::

``` {.ts .numberLines startFrom="1"}
export interface RouteContext {
  basePath: string
  slug: string
  cleanUrls: boolean
}

export function resolveRoute(ctx: RouteContext): string {
  const prefix = ctx.basePath.endsWith('/') ? ctx.basePath : `${ctx.basePath}/`
  const normalized = ctx.slug.replace(/^\/+|\/+$/g, '')
  if (!normalized || normalized === 'index') return prefix
  return ctx.cleanUrls ? `${prefix}${normalized}/` : `${prefix}${normalized}.html`
}

export const formatDocRoute = resolveRoute
```
:::

## 2. 关键行聚焦与高亮（`data-hl="3,7-9"` + `.numberLines`）

Pandoc 的 `{.json .numberLines startFrom="1" data-hl="3,7-9"}` 属性块会将自定义 `data-hl` 原样透传至外层 `<div class="sourceCode" data-hl="3,7-9">`，引导读者聚焦第 `3` 行（`strictZeroCdn` 零外链红线）与第 `7–9` 行（`katex`、`mermaid` 与 `.nojekyll` 产物规范）：

``` {.json .numberLines startFrom="1" data-hl="3,7-9"}
{
  "id": "hakyll",
  "strictZeroCdn": true,
  "routeStyle": "clean",
  "touchArtifact": ".nojekyll",
  "markdown": {
    "mathEngine": "katex",
    "diagramEngine": "mermaid",
    "codeHighlighter": "skylighting"
  }
}
```

## 3. 代码增删对比着色（Diff Highlighting）

Skylighting 内置 `diff` 词法分析器，在编译期直接将删除行标记为 `span.st`、新增行标记为 `span.va`，无需任何额外插件即可在明暗双主题下呈现红绿增删背景：

``` {.diff .numberLines startFrom="1"}
 export function mountSubsite(baseDir: string, subPath: string): string | null {
-  const cleanRel = decodeURIComponent(subPath).replace(/\.\./g, '')
-  return `${baseDir}/${cleanRel}`
+  const resolvedBase = path.resolve(baseDir)
+  const target = path.resolve(resolvedBase, decodeURIComponent(subPath).replace(/^\/+/, ''))
+  return target.startsWith(`${resolvedBase}${path.sep}`) ? target : null
 }
```

## 4. 多语言运行时命令组（Pure CSS `<input type="radio">` Code Tabs）

借助 `Ext_raw_html` + `Ext_markdown_in_html_blocks`，我们用纯 CSS `<input type="radio">` 构建零框架依赖的横向标签页切换组，同时让每个面板内部的 `bash` 命令依然享受编译期 Skylighting 语法着色（含 GitHub Pages 孤儿分支必备的 `nojekyll` 标记）：

<div class="code-tabs">
<input type="radio" name="hakyll-code-tabs" id="tab-node" checked>
<label for="tab-node">Node.js</label>
<input type="radio" name="hakyll-code-tabs" id="tab-deno">
<label for="tab-deno">Deno 2</label>
<input type="radio" name="hakyll-code-tabs" id="tab-python">
<label for="tab-python">Python</label>
<input type="radio" name="hakyll-code-tabs" id="tab-ruby">
<label for="tab-ruby">Ruby</label>

<div class="tab-panel" id="panel-node">

```bash
npm ci && npm run build && touch dist/.nojekyll
```

</div>
<div class="tab-panel" id="panel-deno">

```bash
deno task build && touch _site/.nojekyll
```

</div>
<div class="tab-panel" id="panel-python">

```bash
pip install -r requirements.txt && sphinx-build -b dirhtml . _build/dirhtml
```

</div>
<div class="tab-panel" id="panel-ruby">

```bash
bundle install && bundle exec jekyll build
```

</div>
</div>

## 5. 五大底层高亮与交互沙盒引擎能力对照小结

| 高亮 / 沙盒引擎代表 | 典型采用框架 | 构建期零运行时 JS | 原生行号 / 行高亮 | 保留词法着色的 Diff / 特色能力 |
| :--- | :--- | :--- | :--- | :--- |
| **Shiki / Expressive Code / Twoslash** | VitePress、Starlight、Fumadocs、Nextra、Rspress、**Vocs**、**SveltePress**、Jupyter Book v2 | ✅ 纯静态内联样式 | ✅ `{1,3-5}` / `[!code hl]` / `[svp! hl]` | ✅ `// [!code ++]`；Vocs 内置 `@vocs/twoslash-rust` 静态类型悬浮推导 |
| **交互式组件沙盒 (Live Code)** | **dumi** (React/Umi)、**SveltePress** (`svelte live`) | ⚡ 按需水合交互岛 | ✅ 内置源码展开面板 | ⚡ dumi 默认将 `tsx` 编译为实时组件（纯静态展示反而须加 `\| pure`）；SveltePress 直接运行 `$state` |
| **Prism.js** | Docusaurus、VuePress、Eleventy (plugin)、Gatsby | ✅ 静态 Token 类名 | ✅ `{1,3-5}` / 魔法注释 | ⚠️ 需配 diff-highlight 插件 |
| **Skylighting / Pygments / Rouge** | **Hakyll** (`skylighting 0.13.4`)、**Quarto**、MkDocs Material、**Zensical**、Sphinx、Jekyll | ✅ 编译期静态直出 | ✅ `{.ts .numberLines}` + `data-hl` / `hl_lines` | ✅ Haskell 原生编译 `styleToCss pygments`，与 `Ext_tex_math_dollars` 数学公式零冲突 |
| **Chroma / Giallo / Syntect / hljs** | Hugo (Chroma)、Zola (Giallo)、**Shiroa** (Typst `syntect` + `zebraw`)、**Antora** / mdBook (hljs) | ✅ (mdBook/Antora 为 hljs) | ✅ `zebraw` `hl: (3, 7)` / Antora `<1>` 气泡 | ✅ Shiroa `@preview/zebraw` 纯 Typst 保留词法着色 Diff；Antora 原生 `<1>` 行尾气泡注解 |
