#!/usr/bin/env python3
"""把 pm/data-model.yaml 渲染成 diagrams/pm-data-model.md。

canonical 数据模型 = pm/data-model.yaml
output = diagrams/pm-data-model.md(入库,CI 用 --check 守门)

用法:
  python scripts/render_data_model.py
  python scripts/render_data_model.py --check
  python scripts/render_data_model.py --model <path> --out <path>

依赖:PyYAML(在 pyproject.toml 里声明)。
"""
from __future__ import annotations

import argparse
import difflib
import sys
from pathlib import Path
from typing import Any

import yaml


def load_model(path: Path) -> dict[str, Any]:
    with path.open(encoding="utf-8") as f:
        return yaml.safe_load(f)


def up(s: str) -> str:
    """Mermaid erDiagram 实体名惯例用大写。"""
    return s.upper()


# -- 渲染:ER 图 ------------------------------------------------------------
_CARDINALITY_SYM = {
    "one-to-one": "||--||",
    "one-to-many": "||--o{",
    "many-to-one": "}o--||",
    "many-to-many": "}o--o{",
}


def render_er_diagram(model: dict[str, Any]) -> str:
    """只画 FK 关系。Categorization / Flow 在末尾的关系表里说明。"""
    lines = ["erDiagram"]
    has_any = False
    for rel in model.get("relationships", []):
        if rel["kind"] != "fk":
            continue
        sym = _CARDINALITY_SYM.get(rel["cardinality"], "||--o{")
        lines.append(f"    {up(rel['from'])} {sym} {up(rel['to'])} : \"FK\"")
        has_any = True
    if not has_any:
        lines.append("    %% (无 FK 关系)")
    return "\n".join(lines)


# -- 渲染:状态机 ------------------------------------------------------------
def render_state_diagram(entity_name: str, lifecycle: dict[str, Any]) -> str:
    states = lifecycle["states"]
    initial = lifecycle.get("initial", states[0])
    terminal = set(lifecycle.get("terminal", []))

    lines = ["stateDiagram-v2", f"    [*] --> {initial}"]
    for t in lifecycle.get("transitions", []):
        label = t.get("label", "")
        if label:
            lines.append(f"    {t['from']} --> {t['to']} : {label}")
        else:
            lines.append(f"    {t['from']} --> {t['to']}")
    for s in terminal:
        lines.append(f"    {s} --> [*]")
    return "\n".join(lines)


# -- 渲染:字段表 ------------------------------------------------------------
def get_field_type(fdef: dict[str, Any]) -> str:
    if "literal" in fdef:
        return "literal"
    return fdef.get("type", "string")


def fmt_default(value: Any) -> str:
    if value is None or value == "":
        return "—"
    if isinstance(value, list):
        # Python repr 用单引号,这里去掉让 [project] 读起来更自然
        return f"`{list(value)!r}`".replace("'", "")
    return f"`{value}`"


def fmt_notes(fdef: dict[str, Any]) -> str:
    if "values" in fdef:
        return " ".join(f"`{v}`" for v in fdef["values"])
    if "literal" in fdef:
        return f"固定值 `{fdef['literal']}`"
    if "target" in fdef:
        return f"指向 `{fdef['target']}` note 的双向链接"
    if fdef.get("type") == "date":
        return "null 视为无限期"
    return ""


def render_field_table(entity_name: str, fields: dict[str, Any]) -> str:
    lines = [
        "| 字段 | 类型 | 必填 | 默认 | 取值 / 备注 |",
        "| --- | --- | --- | --- | --- |",
    ]
    for fname, fdef in fields.items():
        req = "✅" if fdef.get("required", False) else "⬜"
        type_label = get_field_type(fdef)
        default = fmt_default(fdef.get("default"))
        notes = fmt_notes(fdef)
        lines.append(f"| `{fname}` | {type_label} | {req} | {default} | {notes} |")
    return "\n".join(lines)


# -- 渲染:关系表 ------------------------------------------------------------
def render_relationship_table(rels: list[dict[str, Any]]) -> str:
    lines = [
        "| 种类 | From → To | 基数 | 存储 | 备注 |",
        "| --- | --- | --- | --- | --- |",
    ]
    for r in rels:
        to_str = r["to"] if isinstance(r["to"], str) else " / ".join(r["to"])
        from_to = f"{r['from']} → {to_str}"
        via = r.get("via", "—")
        note = r.get("note", "")
        lines.append(f"| {r['kind']} | {from_to} | {r['cardinality']} | `{via}` | {note} |")
    return "\n".join(lines)


# -- 整体渲染 ---------------------------------------------------------------
def render(model: dict[str, Any]) -> str:
    parts: list[str] = []

    parts.append("# PM 数据模型\n")
    parts.append(
        "> 自动生成。改 `pm/data-model.yaml` 后跑 `python scripts/render_data_model.py` 重新渲染。\n"
        "> 不要手改本文件 —— `--check` 模式会在 CI 里发现 drift。\n"
    )

    # ER 图
    parts.append("## 实体关系图\n")
    parts.append(
        "仅展示 FK 关系(硬引用)。Categorization 与 Flow 在末尾的「关系」小节里单独说明。\n"
    )
    parts.append("```mermaid")
    parts.append(render_er_diagram(model))
    parts.append("```\n")

    # 状态机
    parts.append("## 状态机\n")
    has_lifecycle = False
    for entity_name, entity_def in model.get("entities", {}).items():
        if "lifecycle" not in entity_def:
            continue
        has_lifecycle = True
        parts.append(f"### {entity_name.title()}\n")
        parts.append("```mermaid")
        parts.append(render_state_diagram(entity_name, entity_def["lifecycle"]))
        parts.append("```\n")
    if not has_lifecycle:
        parts.append("(无实体定义状态机)\n")

    # 提醒 inbox 无状态机
    inbox_def = model.get("entities", {}).get("inbox")
    if inbox_def and "lifecycle" not in inbox_def:
        parts.append(
            "Inbox 没有状态机 —— 它是「未分流」暂存区,无 `status` 字段。\n"
        )

    # 字段表
    parts.append("## 字段表\n")
    for entity_name, entity_def in model.get("entities", {}).items():
        parts.append(f"### {entity_name.title()}\n")
        parts.append(render_field_table(entity_name, entity_def["frontmatter"]))
        parts.append("")

    # 关系表
    parts.append("## 关系\n")
    parts.append(render_relationship_table(model.get("relationships", [])))
    parts.append("")

    return "\n".join(parts)


# -- 入口 ------------------------------------------------------------------
def main() -> int:
    ap = argparse.ArgumentParser(description="把 data-model.yaml 渲染成 Mermaid")
    ap.add_argument("--model", default="pm/data-model.yaml", help="data model 源文件")
    ap.add_argument("--out", default="diagrams/pm-data-model.md", help="输出 markdown")
    ap.add_argument(
        "--check",
        action="store_true",
        help="只校验,不写入;输出与已入库存文件不一致时 exit 1",
    )
    args = ap.parse_args()

    model_path = Path(args.model)
    out_path = Path(args.out)

    if not model_path.exists():
        print(f"[err] 找不到 {model_path}", file=sys.stderr)
        return 1

    model = load_model(model_path)
    rendered = render(model)

    if args.check:
        if not out_path.exists():
            print(
                f"[err] {out_path} 不存在,先跑一次不带 --check 生成它",
                file=sys.stderr,
            )
            return 1
        on_disk = out_path.read_text(encoding="utf-8")
        if on_disk == rendered:
            print(f"[ok] {out_path} 与 {model_path} 一致。")
            return 0
        diff = "".join(
            difflib.unified_diff(
                on_disk.splitlines(keepends=True),
                rendered.splitlines(keepends=True),
                fromfile=f"{out_path} (on disk)",
                tofile=f"{out_path} (rendered)",
            )
        )
        sys.stdout.write(diff)
        print(
            f"\n[err] {out_path} 与 {model_path} 不一致。"
            f"改完 yaml 后跑:python scripts/render_data_model.py",
            file=sys.stderr,
        )
        return 1

    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(rendered, encoding="utf-8")
    print(f"[ok] 写入 {out_path} ({len(rendered)} chars)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
