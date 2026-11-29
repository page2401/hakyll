---
title: "01. 专属标注与元数据"
description: "Hakyll 4.16 + Pandoc 3.1.3 派生版：测试 YAML Frontmatter 上下文、Ext_fenced_divs 三冒号标注块、原生 <details> 与 GFM Alerts 边界。"
---

# 01. 专属标注与元数据（Hakyll + Pandoc 3.1.3 派生版）

不同静态网站生成器对“提示框 / 标注（Callouts / Admonitions）”和页面元数据的语法约定存在显著分歧。本文件由原始 GFM 母版派生适配至 **Hakyll `4.16.2.0` + Pandoc `3.1.3`**，展示纯函数式 Pandoc AST 管线下的原生表达与版本边界。

## 1. Frontmatter 元数据机制

在 `site.hs` 中启用 `Ext_yaml_metadata_block` 并挂载 Hakyll `defaultContext` 后，Markdown 顶部的 YAML 元数据可直接注入 `templates/default.html` 模板插值：

- **当前页标题字段**：`title: "01. 专属标注与元数据"` ── 注入 `<title>$title$</title>`
- **页面摘要字段**：`description: "..."` ── 通过 `$if(description)$` 条件指令生成 `<meta name="description">`
- **派生观察点**：Hakyll 不强制任何刚性 Schema 校验，任何自定义 YAML 键值均可直接在模板中通过 `$field$` 读取，或在 `site.hs` 中通过 `getMetadataField` 在编译期以 Haskell 函数编程处理（例如构建 `search_index.json`）。

## 2. 标准提示语义块（派生采用 Pandoc `Ext_fenced_divs` 表达）

由于 `pandoc 3.1.3` 尚未内置 GitHub `> [!NOTE]` 扩展，在 Pandoc 生态最地道的原生做法是开启 `Ext_fenced_divs`，将母版四类警报派生为带语义类名的 `::: {.callout .callout-*}` 围栏容器：

::: {.callout .callout-note}
**NOTE · 默认信息提示块**：静态站点对比平台的每个子模块均独立维护 `main`（源码）与 `page`（构建产物）双分支，互不污染提交历史。
:::

::: {.callout .callout-tip}
**TIP · 性能优化建议（自定义标题语义）**：在派生到三冒号体系时，Pandoc `Ext_fenced_divs` 标准写法为 `::: {.callout .callout-tip}`，直接编译为语义化 `<div class="callout callout-tip">`，无需额外第三方插件。
:::

::: {.callout .callout-warning}
**WARNING · 版本边界注意**：注意区分各派系关键字命名——VitePress 与 VuePress 使用 `warning`，Starlight 使用 `caution`，Pandoc / Quarto 体系则通用属性块 `{.callout-warning}`。
:::

::: {.callout .callout-danger}
**DANGER / CAUTION · 不可逆分支覆盖警告**：自动化流水线在向 `page` 分支推送构建产物时会启用 `force_orphan: true`，切勿在 `page` 分支直接手工修改代码！
:::

## 3. 可折叠详情容器（原生 HTML `<details>` + 块内 Markdown 解析）

同时开启 `Ext_raw_html` 与 `Ext_markdown_in_html_blocks` 后，母版原生 `<details>` 与 `<summary>` 不仅无需改写，且容器内部的围栏代码块与行内数学公式仍由 Pandoc 正常编译：

<details>
<summary>点击展开查看母版折叠容器源码结构</summary>

```markdown
> [!TIP]
> 母版使用纯正 GFM 语法，在 GitHub 仓库网页端可直接原样渲染。
```

除了代码块，折叠容器内同样支持列表、表格与数学公式 $f(x) = x^2 + 1$。

</details>

## 4. GitHub 风格引用警报（GFM Alerts）跨框架直通测试

以下三段在**所有派生子模块中均保持一字不改**。实测验证：Ubuntu 24.04 系统工具链中的 `pandoc 3.1.3`（`pandoc-types 1.23.1`）尚未包含 `Ext_alerts` 构造器（该扩展直到上游 **Pandoc `3.1.9` / `3.2`** 才正式合入），因此在未编写自定义 AST Filter 时，下方标记会原样退化为普通 `<blockquote>` 引用块并露出 `[!NOTE]` 等字面量字符串：

> [!NOTE]
> 这是一段标准的 GitHub Flavored Markdown `[!NOTE]` 警报文本，用于检验各生成器对母版语法的零改造直通能力。

> [!IMPORTANT]
> 跨平台迁移 Markdown 文档时，是否原生兼容 `> [!IMPORTANT]` 与 `> [!WARNING]` 直接决定了母版文档的派生改造成本。

> [!CAUTION]
> 若目标生成器未内置 GFM Alert 解析器（如 VuePress v1、Starlight / SveltePress / Vocs 默认配置、MkDocs Material 未开扩展、Docsify v4 旧插件、以及绑定 `pandoc < 3.1.9` 的 Hakyll 默认管线），上方标记会退化为普通引用块并原样露出 `[!CAUTION]` 字符串。
