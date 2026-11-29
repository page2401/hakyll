---
title: "嵌套子页 B：多级子目录与侧边栏同步机制"
description: "Hakyll 多级嵌套子目录与模板侧边栏同步机制实测。"
---

# 嵌套子页 B：多级子目录与侧边栏同步机制

在纯 Markdown 母版仓库中，新增一篇子目录文档无需修改任何外部配置文件；而在 Hakyll 函数式架构下，开发者既可以在 `templates/default.html` 中显式编排精准的中文分组名称（配合 `site.hs` 中的 `navActiveField` 上下文单子高亮当前激活路由），也可以利用 `loadAll "docs/**"` 与 `listField` 在编译期自动按目录层级聚合生成动态导航树，彻底告别 `_category_.json` 或 `_sidebar.md` 等零散控制文件。

- [返回上一篇：《嵌套子页 A：排序前缀与 URL 纯净度权衡》](/04-directory/nested/01-order-and-url/)
- [返回上级章节：《04. 目录结构与路由取舍》](/04-directory/)
