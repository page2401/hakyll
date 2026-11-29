---
title: "04. 目录结构与路由取舍"
description: "Hakyll 4.16 派生版：通过纯函数 customRoute 映射干净目录路由，配合 relativizeUrls 自动改写任意深度相对路径。"
---

# 04. 目录结构与路由取舍（Hakyll `Routes` + `relativizeUrls` 派生版）

本章节在母版 `docs/04-directory/` 下建立了一个标准的多级嵌套子目录 `nested/`，用于检验同一套物理文档树在派生到各大生成器时的结构变形与路由自由度：

1. **母版结构（`docs/`）**：纯语义目录 + 相对路径 Markdown 文件链接（`./nested/01-order-and-url.md`）。
2. **Hakyll `Routes` 单子解耦优势**：
   - **根目录 100% 物理隔离**：`site.hs` 仅通过 `match "docs/**"` 匹配文档源，仓库根级的 `README.md`、`hakyll-benchmark.cabal` 与 `site.hs` 天然不会混入构建产物；
   - **纯函数自定义干净路由（`cleanRoute`）**：短短数行 `customRoute` 即可将 `docs/index.md` 映射为 `index.html`、`docs/04-directory/index.md` 映射为 `04-directory/index.html`、`docs/04-directory/nested/01-order-and-url.md` 映射为 `04-directory/nested/01-order-and-url/index.html`——无需像 SveltePress 那样把所有文件强制改名为 `+page.md`，也无需像 VuePress 那样把 `index.md` 改为 `README.md`；
   - **招牌 `>>= relativizeUrls` 深度自适应**：正文与模板中的站内链接只需统一书写干净目录路径（如 `/04-directory/nested/01-order-and-url/`），Hakyll 编译器会在生成 HTML 后自动按页面所处目录深度将其重写为 `./nested/01-order-and-url/` 或 `../../../04-directory/`，无论部署在根域名 `/` 还是子路径 `/hakyll/` 均零配置跑通。

## 嵌套子文档入口（Clean Directory Routes）

- [进入子文档 A：排序前缀与 URL 纯净度权衡](/04-directory/nested/01-order-and-url/)
- [进入子文档 B：多级子目录与侧边栏同步机制](/04-directory/nested/02-sidebar-sync/)
