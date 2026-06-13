# diagrams —— 收敛区的图(diagrams-as-code)

原则:**Excalidraw 想的时候用,Mermaid 想清楚后存**。这里只放稳定的、随代码演进的图,
纯文本、GitHub 原生渲染、可在 PR 里 diff。改代码时在同一个 PR 里更新图,杜绝图代码漂移。

## 用什么画什么

| 场景 | 工具 | 放哪 |
|---|---|---|
| 业务流程、时序、状态机 | Mermaid (`flowchart` / `sequenceDiagram` / `stateDiagram`) | `diagrams/<feature>.md` |
| 系统架构 / 容器边界 | C4(`C4Container`,或用 flowchart 模拟) | `diagrams/architecture.md` |
| 数据模型 | Mermaid `erDiagram` | `diagrams/data-model.md` |
| 早期发散草图 | Excalidraw / Canvas | `docs/sketches/`(不在这里) |

## 渲染

GitHub / GitLab 原生渲染 Mermaid。本地预览:VS Code 装 "Markdown Preview Mermaid Support",
或 Obsidian 直接渲染。复杂 C4 若 GitHub 渲染不稳,退回 `flowchart` 加 `subgraph` 表达边界。

## 约定

- 一个特性一个 `.md`,文件名 = 特性名(kebab-case)。
- 图旁边用一两句话说明它表达什么,以及对应哪个 spec / REQ。
- 图变更必须和它描述的代码改动在同一个 PR。
