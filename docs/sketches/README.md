# sketches —— 发散区的沉淀物

这里放 Excalidraw / Obsidian Canvas 导出的草图。它们是**发散区的存档**,
不是事实源 —— 看图、改代码请以 `diagrams/`(Mermaid/C4)和 spec 为准。

## 为什么还要存

被推翻的早期草图记录了"为什么没走另一条路",是 ADR 之外另一种廉价的决策溯源。
删了可惜,留着也不污染主干。

## 命名约定

```
YYYY-MM-DD-主题.excalidraw.md      # Obsidian Excalidraw 插件格式(纯文本,可 diff)
YYYY-MM-DD-主题.canvas             # Obsidian Canvas(JSON,可 diff)
```

例:`2026-06-13-after-sales-route-b.excalidraw.md`

## 沉淀的边界

当一张草图稳定到可以驱动开发时,把它**翻译**成:
- 流程 → `diagrams/` 里的 Mermaid
- 架构 → `diagrams/architecture.md` 的 C4/容器图
- 需求 → `/speckit.specify` 写成 spec

翻译完成 = 正式入主干。草图原件留在这里归档即可。
