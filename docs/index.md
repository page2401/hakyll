---
title: "00. 基准总览与版本档案 (Hakyll 4.16)"
description: "Haskell Hakyll 4.16.2.0 + Pandoc 3.1.3 + Skylighting 0.13.4.1 纯函数式 Monad EDSL 静态编译器基准子站。"
---

# 00. 基准总览与版本档案（Haskell Hakyll 4.16 + Pandoc EDSL）

本子站（`page2401/hakyll`）是 `page2401.github.io` 跨语言静态网站基准平台的 **Haskell 函数式编译派代表**。不同于依赖 YAML / TOML / JSON 声明式配置的传统生成器，**Hakyll 本身是一套嵌入式领域特定语言（Monad EDSL）**——整个站点的路由重写、Pandoc 语法扩展集、Skylighting 编译期词法着色、多级相对路径重写与离线全文检索索引均在强类型 [`site.hs`](https://github.com/page2401/hakyll/blob/main/site.hs) 中以纯正 Haskell `Rules` 与 `Compiler` 单子组合而成，并由 `ghc -O2 -threaded` 编译为原生多线程机器码执行。

## 锁定工具链与同源静态资产清单（`ssg-lock.json`）

| 组件 / 软件包 | 精确锁定版本 | 工程职责与 `strictZeroCdn` 合规说明 |
| :--- | :--- | :--- |
| **`hakyll`** | `4.16.2.0` | 核心 `Rules` / `Compiler` / `Routes` / `Context` 单子管线、增量快照缓存与 `relativizeUrls` 深度感知路径重写 |
| **`ghc`** | `9.4.7` | Glasgow Haskell Compiler 原生机器码编译器（`-O2 -threaded` 产出 `.bin/site` 可执行文件） |
| **`pandoc`** | `3.1.3` | 纯 Haskell AST 解析与 HTML5 写出器（启用 `Ext_fenced_divs`、`Ext_tex_math_dollars`、`Ext_fenced_code_attributes` 等） |
| **`skylighting`** | `0.13.4.1` | 构建期纯静态语法高亮引擎（`writerHighlightStyle = Just pygments` + 编译期直出 `css/syntax.css`） |
| **`katex`** | `0.19.1` | 同源打包 `vendor/katex.min.js`、`vendor/katex.min.css` 与全部本地 `.woff2` 数学字体（零外部字体请求） |
| **`mermaid`** | `12.3.0` | 同源打包 `vendor/mermaid.min.js`，按 `html[data-theme]` 明暗主题动态重绘三类架构与状态机 SVG |

## 核心工程实测发现（Empirical Findings）

1. **Pandoc `3.1.3` 原生未含 `Ext_alerts`（`Pandoc >= 3.1.9 / 3.2` 才引入）**：在 Ubuntu 24.04 系统级 Haskell 栈绑定的 `pandoc 3.1.3`（`pandoc-types 1.23.1`）中，`Text.Pandoc.Extensions.Extension` 代数数据类型尚未定义 `Ext_alerts` 构造器。因此第 01 章第 2 节派生改用 Pandoc 招牌 `Ext_fenced_divs`（`::: {.callout .callout-note}`），而第 4 节原样保留的 GFM `> [!NOTE]` 则诚实展现未打补丁时退化为普通 `<blockquote>` 的真实边界。
2. **签名级 `>>= relativizeUrls` 编译器步骤**：所有模板资产与站内章节链接统一以根路径（如 `/vendor/katex.min.css`、`/01-annotations/`）编写，经 Hakyll 内置 `relativizeUrls` 按目标路由深度自动改写为 `./`、`../` 或 `../../../`，使同一份 `_site/` 静态产物在根路径 `/` 与子路径 `/hakyll/` 下均零配置、零 404 同源运行。
3. **纯 Haskell `Rules ()` 离线检索索引生成**：利用 `saveSnapshot "content"` 与 `create ["search_index.json"]` 规则直接聚合全部 `docs/**` 的编译期 HTML 快照，剥离标签后由 `Data.Aeson` 导出 UTF-8 `search_index.json`，无需任何 Node.js 后置脚本即可检索中文词组（如 `数学公式`、`代码块`）与代码标识符（如 `resolveRoute`、`strictZeroCdn`、`nojekyll`）。

## 五大标准测试章节导航

| 章节路径 | 测试维度 | Hakyll 4.16 + Pandoc 3.1.3 派生与编译机制 |
| :--- | :--- | :--- |
| [`01. 专属标注与元数据`](/01-annotations/) | 元数据、Callouts 与 GFM Alerts | YAML Frontmatter 注入 `$title$`/`$description$`；第 2 节用 `Ext_fenced_divs` 三冒号容器；第 4 节实测 `pandoc 3.1.3` 无 `Ext_alerts` 原始表现 |
| [`02. 流程图与时序图`](/02-diagrams/) | Mermaid 复杂子图、时序图与状态机 | Pandoc 输出 `<pre class="mermaid">`，客户端同源加载 `vendor/mermaid.min.js`（v12.3.0）渲染并联动深浅色主题 |
| [`03. 数学公式排版`](/03-math/) | 行内基线、`aligned`、`bmatrix`、`cases` 与 `\$` 转义 | `Ext_tex_math_dollars` + `writerHTMLMathMethod = KaTeX ""` 在 AST 层精确切分 `<span class="math">` 并消解 `\$29` 字面量美元符 |
| [`04. 目录结构与路由取舍`](/04-directory/) | 多级目录、`cleanRoute` 与 `nested/` 子页 | 自定义 `cleanRoute` 将 `docs/**/*.md` 映射为 `*/index.html` 干净目录路由，配合 `relativizeUrls` 打通任意深度互链 |
| [`05. 高阶代码块与语法高亮`](/05-code-blocks/) | Skylighting 静态高亮、行号聚焦、Diff 与多语言代码组 | `Ext_fenced_code_attributes`（`{.ts .numberLines startFrom="1"}`）+ 纯 CSS `<input type="radio">` 横向运行时代码切换组 |
