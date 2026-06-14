# Frontmatter 约定

> 这份文档解决一个问题:仓库里现在有两套"在文档里写元数据"的方式,看起来冲突但实际上分工不同。**不要试图统一它们** —— 见下面"为什么是两套"。

## 两套约定,各管一摊

| 用在哪 | 怎么写 | 谁消费它 | 例子 |
|---|---|---|---|
| ADR / constitution / diagrams 等"git 紧耦合"的文档 | 标题下 bullet-list | 人 + PR review + git log | 见 [`docs/adr/0000-template.md`](adr/0000-template.md) |
| Obsidian note(项目 / 任务 / daily / weekly) | YAML frontmatter | Bases / Dataview / Tasks 插件、Claude Code | 见 `pm/Templates/project.md` |

## 为什么是两套

**bullet-list 写法的优势**:
- 跟 git diff 友好,改一行就显示一行,不破坏 reviewer 的视线
- 渲染工具无关 —— 任何 Markdown viewer(GitHub、IDE、本地 `cat`)都能看
- 适合"决策类"文档:状态机演进、日期变更、关联资源变化

**YAML frontmatter 写法的优势**:
- 结构化、可被查询 —— Bases 和 Dataview 直接读
- AI 工具(Claude Code 等)能用 Read / grep / 解析器直接消费
- 适合 Obsidian 内部"数据库化"管理的 note

**两者字段不重叠** —— bullet-list 用中文 key(`状态`、`日期`、`关联`),frontmatter 用英文 key(`status`、`start`、`due`)。改一个不需要动另一个,reviewer 也不会混淆。

## 什么时候用哪个

| 场景 | 用哪种 |
|---|---|
| ADR / 架构决策记录 | bullet-list(`docs/adr/0000-template.md`) |
| Constitution / 原则陈述 | bullet-list(`docs/constitution-seed.md`) |
| 给 GitHub 网页渲染看的 README / diagrams | bullet-list 或干脆不放元数据 |
| Obsidian 项目 note | YAML frontmatter(`pm/Templates/project.md`) |
| Obsidian 任务 note(独立成文件) | YAML frontmatter(`pm/Templates/task.md`) |
| Obsidian 每日 / 每周 note | YAML frontmatter(轻量,只标 `type` 即可) |
| `.base` dashboard 文件 | YAML(本来 `.base` 就是 YAML 格式) |

## 改动时不要"统一"

我们**不**要把 bullet-list 改造成 frontmatter,反过来也不。**这不是技术债,是分工**:

- `scripts/check_traceability.py` 只看 `specs/` 下 `.md` 里的 `REQ-NNN`,跟 frontmatter 无关
- Bases / Dataview 只看 YAML frontmatter,跟 bullet-list 无关

两边互相不感知,改一个不动另一个。如果哪天发现两边字段"看起来一样"想要合并,先想清楚那个字段到底是给 PR review 看还是给查询用的 —— 大概率两边各有各的理由,留着比合并好。

## 仓库内的元数据互不干扰

- **bullet-list 文档**位置:`docs/adr/*`、`docs/constitution-seed.md`、`diagrams/*`、`docs/sketches/*`(Excalidraw 内的 SVG 元数据,不算这一层)
- **YAML frontmatter 文档**位置:`pm/**/*.md`(个人 PM 层),以及任何新建的、明确要进 Obsidian 工具链的 note

如果你要在仓库里写新文档,先问自己:**这个文档是不是要进 Obsidian 工具链被查询?** 是 → frontmatter;否 → bullet-list 或裸 Markdown。
