# PM 数据模型

> 自动生成。改 `pm/data-model.yaml` 后跑 `python scripts/render_data_model.py` 重新渲染。
> 不要手改本文件 —— `--check` 模式会在 CI 里发现 drift。

## 实体关系图

仅展示 FK 关系(硬引用)。Categorization 与 Flow 在末尾的「关系」小节里单独说明。

```mermaid
erDiagram
    PROJECT ||--o{ TASK : "FK"
```

## 状态机

### Project

```mermaid
stateDiagram-v2
    [*] --> idea
    idea --> active : 启动
    active --> paused : 暂停
    paused --> active : 恢复
    active --> done : 完成
    done --> archived : 归档
    archived --> [*]
```

### Task

```mermaid
stateDiagram-v2
    [*] --> todo
    todo --> doing : 开始
    doing --> blocked : 阻塞
    blocked --> doing : 恢复
    doing --> done : 完成
    done --> [*]
```

Inbox 没有状态机 —— 它是「未分流」暂存区,无 `status` 字段。

## 字段表

### Project

| 字段 | 类型 | 必填 | 默认 | 取值 / 备注 |
| --- | --- | --- | --- | --- |
| `type` | literal | ✅ | — | 固定值 `project` |
| `status` | enum | ✅ | `idea` | `idea` `active` `paused` `done` `archived` |
| `priority` | enum | ⬜ | `P2` | `P0` `P1` `P2` `P3` |
| `area` | string | ⬜ | — |  |
| `start` | date | ⬜ | — | null 视为无限期 |
| `due` | date | ⬜ | — | null 视为无限期 |
| `tags` | list | ✅ | `[project]` |  |

### Task

| 字段 | 类型 | 必填 | 默认 | 取值 / 备注 |
| --- | --- | --- | --- | --- |
| `type` | literal | ✅ | — | 固定值 `task` |
| `project` | wikilink | ✅ | — | 指向 `project` note 的双向链接 |
| `status` | enum | ✅ | `todo` | `todo` `doing` `blocked` `done` |
| `priority` | enum | ⬜ | `P2` | `P0` `P1` `P2` `P3` |
| `due` | date | ⬜ | — | null 视为无限期 |

### Inbox

| 字段 | 类型 | 必填 | 默认 | 取值 / 备注 |
| --- | --- | --- | --- | --- |
| `type` | literal | ✅ | — | 固定值 `inbox` |

## 关系

| 种类 | From → To | 基数 | 存储 | 备注 |
| --- | --- | --- | --- | --- |
| fk | project → task | one-to-many | `task.project (wikilink)` | project 删了,task 留作孤儿,需手动清理或重新关联 |
| categorization | project → area | many-to-one | `project.area (string)` | AREA 不是独立实体,值是字符串;按 area 字段聚合,bases by-area dashboard 消费这个 |
| flow | inbox → project / task | zero-or-one | `(无 schema 字段)` | Inbox 是暂存区,捕获项被分流后迁出;不在 schema 上留 FK,通过人工流程迁移 |
