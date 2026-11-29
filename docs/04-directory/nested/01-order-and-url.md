---
title: "嵌套子页 A：排序前缀与 URL 纯净度权衡"
description: "Hakyll 多级嵌套子目录路由实测：保留物理排序前缀或按需在 customRoute 纯函数中剥离。"
---

# 嵌套子页 A：排序前缀与 URL 纯净度权衡

在目录 `docs/04-directory/nested/` 中，文件名使用 `01-order-and-url.md` 以保证在 Git 与代码编辑器中按阅读先后顺序排列。在 Hakyll 中，`Routes` 本质上是 `Identifier -> FilePath` 的纯函数映射：本基准保持与母版一致的 `04-directory/nested/01-order-and-url/index.html` 路径，若团队希望在线上剥离 `01-` 前缀，只需在 `cleanRoute` 中追加一行正则或前缀裁剪函数，无需在文档目录散落额外元数据文件。

同时请注意观察浏览器开发者工具：本页面位于 3 层目录深度（`04-directory/nested/01-order-and-url/`），Hakyll 的 `relativizeUrls` 已自动将顶栏 CSS、本地 KaTeX 资源以及下方导航链接重写为精准的相对层级路径（`../../../` 或 `../`）。

- [返回上级章节：《04. 目录结构与路由取舍》](/04-directory/)
- [下一篇：《嵌套子页 B：多级子目录与侧边栏同步机制》](/04-directory/nested/02-sidebar-sync/)
