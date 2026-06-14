# Human-AI Co-development — SDD 工具链骨架

[![CI](https://github.com/CherryYin/human-ai-codevelopment/actions/workflows/ci.yml/badge.svg)](https://github.com/CherryYin/human-ai-codevelopment/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/github/license/CherryYin/human-ai-codevelopment)](LICENSE)
[![Release](https://img.shields.io/github/v/release/CherryYin/human-ai-codevelopment)](https://github.com/CherryYin/human-ai-codevelopment/releases)

> 配套 [github/spec-kit](https://github.com/github/spec-kit) 的发散区 / ADR / 图 / 追溯 / CI 层。

这套骨架**只补 Spec Kit 不管的那一层**:发散区、图、ADR、追溯校验、CI。
SDD 的核心机件（`.specify/` 模板、`.claude/commands/` 斜杠命令、constitution）由
`specify init` 自动生成,不要手搓,也不要和这里的文件冲突。

```
human-ai-codevelopment/
├── docs/
│   ├── constitution-seed.md         # 喂给 /speckit.constitution 的原料(不是 live constitution)
│   ├── adr/                          # 架构决策记录,决策层的 provenance
│   └── sketches/                     # Excalidraw / Canvas 导出归档(发散区的沉淀物)
├── diagrams/                         # Mermaid / C4,随代码进 Git、可 PR diff
├── scripts/check_traceability.py     # spec 的 REQ-ID ↔ 测试 双向校验
└── .github/workflows/ci.yml          # lint + test + 追溯门禁
```

配置顺序很重要:**先立骨架,再接工具**。下面按这个顺序走。

---

## 0. 前置

| 工具 | 用途 | 安装 |
|---|---|---|
| git | 主干 | 已有 |
| uv | 跑 specify CLI | `curl -LsSf https://astral.sh/uv/install.sh \| sh` |
| Node.js ≥ 18 | Claude Code | nodejs.org / nvm |
| Claude Code | 开发 agent | `npm install -g @anthropic-ai/claude-code` |
| Obsidian + 社区插件 | 发散区 + 个人 PM 层 | obsidian.md(**≥ 1.9**,需要 Bases 核心插件) |

---

## 1. 立骨架

```bash
git init my-project && cd my-project
# 把本 starter 的 docs/ diagrams/ scripts/ .github/ 拷进来
chmod +x scripts/check_traceability.py
git add . && git commit -m "chore: scaffold SDD layer"
```

## 2. 装并初始化 Spec Kit

替换 `vX.Y.Z` 为 Releases 页最新 tag(写这份文档时是 `v0.10.2`):

```bash
uv tool install specify-cli --from git+https://github.com/github/spec-kit.git@v0.10.2
specify self check                 # 确认版本
specify init .                     # 在当前 repo 初始化;交互式会让你选 agent → 选 Claude Code
# 非交互:  specify init . --ai claude
```

这一步会生成:
- `.specify/memory/constitution.md` —— 项目宪法(live,受控)
- `.specify/templates/` —— spec / plan / tasks 模板
- `.claude/commands/` —— Claude Code 的 `/speckit.*` 斜杠命令

## 3. 写宪法 = 把 Route B 的纪律固化

在 Claude Code 里跑 `/speckit.constitution`,把 `docs/constitution-seed.md` 的内容作为参数粘进去。
宪法是所有 spec 的上位约束,**确定性编排、provenance-first、simplicity-first** 这些原则写在这里,
后面每个 spec / plan 都会被它约束。

## 4. 配发散区(Obsidian)

- 把 repo 根目录(或 `docs/`)作为 Obsidian vault,或单独 vault 里软链 `docs/sketches/`。
- 装 Excalidraw 社区插件;新建画布时存为 `docs/sketches/YYYY-MM-DD-主题.excalidraw.md`。
- **发散区不进收敛门禁**:`.excalidraw` 可以提交存档(记录"为什么没走另一条路"),
  但它不是事实源。只有当想法稳定、被翻译成 spec / Mermaid 后,才算"沉淀"入主干。
- 个人项目管理(项目 note、任务、daily/weekly 复盘、Bases dashboard)见 `pm/`
  目录,模板和 dashboard 已配好,设置 Templater 的模板路径为 `pm/Templates/` 即用。
  元数据约定见 [`docs/frontmatter-conventions.md`](docs/frontmatter-conventions.md)。
- 个人 PM 层的数据模型是 [`pm/data-model.yaml`](pm/data-model.yaml),
  改完跑 `python scripts/render_data_model.py` 重新生成
  [`diagrams/pm-data-model.md`](diagrams/pm-data-model.md);CI 用 `--check` 模式守住「图与源一致」。

## 5. 图:Mermaid 画收敛,Excalidraw 画发散

约定见 `diagrams/README.md`。一句话:**Excalidraw 想的时候用,Mermaid 想清楚后存**。
架构图起手见 `diagrams/architecture.md`,GitHub 原生渲染、随代码 PR diff。

## 6. ADR:决策层的溯源

每个不可逆或有争议的技术决策,复制 `docs/adr/0000-template.md` 写一条。
半年后回看不至于"当初为什么这么选"。第一条 `0001` 已经帮你写好(记录"我们用 ADR")。

## 7. 追溯:让"有据可依"靠结构而非纪律

- 在 spec 的验收标准里给每条需求打 ID:`REQ-001`、`REQ-002` ……(配合 EARS 句式)
- 在测试里引用它验证的需求:pytest 用 `# REQ-001` 注释,或自定义 marker `@pytest.mark.req("REQ-001")`
- `scripts/check_traceability.py` 扫描两边,报告"有需求没测试"(孤儿)和"测试引用了不存在的需求"
- CI 把这个校验设成门禁 —— 见 `.github/workflows/ci.yml`

```bash
python scripts/check_traceability.py        # 本地跑一遍
```

---

## 日常循环(对应那张迭代图)

```
发散(Excalidraw/Canvas)
   └─ 稳定后沉淀 ─▶ /speckit.specify     # 写 spec,打 REQ-ID
                      /speckit.clarify    # 消歧(生产特性建议加)
                      /speckit.plan       # 架构/数据模型 → 顺手更新 diagrams/
                      /speckit.tasks      # 拆任务
                      /speckit.analyze    # 一致性检查(implement 前)
                      /speckit.implement  # Claude Code 按 task 实现,commit 引用 task/REQ
                          │
        测试暴露问题 ◀────┘
   迭代纪律:不要就地改代码打补丁,回到 /speckit.specify 改 spec 再重新生成下游。
   每次迭代都让 spec 保持为最新真相,代码永远能追溯到它实现的哪条 REQ。
```

精简路径(快速实验):`specify → plan → tasks → implement`
完整门禁(正式特性):`constitution → specify → clarify → checklist → plan → tasks → analyze → implement`

---

## 仓库元数据

GitHub 网页填表用的 description / topics / homepage 集中在
[`.github/repo-metadata.yml`](.github/repo-metadata.yml),改一处即可,
README 里的徽章已硬编码指向 `CherryYin/human-ai-codevelopment`,搬仓库请同步替换。
