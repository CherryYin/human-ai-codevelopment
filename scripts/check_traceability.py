#!/usr/bin/env python3
"""spec ↔ test 追溯校验。

约定:
  - spec 里给每条需求打 ID,形如 REQ-001、REQ-042(出现在 specs/**/*.md)。
  - 测试里引用它验证的需求,同样写 REQ-001(注释 `# REQ-001`
    或 marker `@pytest.mark.req("REQ-001")` 都行,只要文本里有该 ID)。

校验:
  - 孤儿需求:spec 里定义了但没有任何测试引用     -> 失败(exit 1)
  - 悬空引用:测试引用了 spec 里不存在的 REQ-ID   -> 失败(exit 1)

用法:
  python scripts/check_traceability.py
  python scripts/check_traceability.py --specs specs --tests tests
仅标准库,零依赖。
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

REQ_RE = re.compile(r"\bREQ-\d{3,}\b")


def collect_ids(root: Path, patterns: tuple[str, ...]) -> dict[str, set[str]]:
    """返回 {REQ-ID: {出现的文件...}}。目录不存在则返回空。"""
    found: dict[str, set[str]] = {}
    if not root.exists():
        return found
    for pat in patterns:
        for path in root.rglob(pat):
            try:
                text = path.read_text(encoding="utf-8", errors="ignore")
            except OSError:
                continue
            for rid in REQ_RE.findall(text):
                found.setdefault(rid, set()).add(str(path))
    return found


def main() -> int:
    ap = argparse.ArgumentParser(description="spec ↔ test 追溯校验")
    ap.add_argument("--specs", default="specs", help="spec 根目录(默认 specs)")
    ap.add_argument("--tests", default="tests", help="测试根目录(默认 tests)")
    args = ap.parse_args()

    specs = collect_ids(Path(args.specs), ("*.md",))
    tests = collect_ids(Path(args.tests), ("*.py",))

    if not specs:
        print(f"[追溯] 在 {args.specs}/ 下没找到任何 REQ-ID。")
        print("        先在 spec 的验收标准里打 ID,如:'- REQ-001 系统应当 ...'")
        return 0  # 还没开始写 spec 时不阻塞

    spec_ids = set(specs)
    test_ids = set(tests)

    orphans = sorted(spec_ids - test_ids)       # 有需求没测试
    dangling = sorted(test_ids - spec_ids)      # 测试引用了不存在的需求

    print(f"[追溯] 需求 {len(spec_ids)} 条,被测试引用 {len(spec_ids & test_ids)} 条。")

    ok = True
    if orphans:
        ok = False
        print("\n✗ 孤儿需求(定义了但无测试覆盖):")
        for rid in orphans:
            where = ", ".join(sorted(specs[rid]))
            print(f"    {rid}  ←  {where}")
    if dangling:
        ok = False
        print("\n✗ 悬空引用(测试引用了 spec 中不存在的需求):")
        for rid in dangling:
            where = ", ".join(sorted(tests[rid]))
            print(f"    {rid}  ←  {where}")

    if ok:
        print("\n✓ 所有需求都有测试覆盖,无悬空引用。")
        return 0
    print("\n追溯校验未通过。修好上面的缺口,或回到 spec 调整需求。")
    return 1


if __name__ == "__main__":
    sys.exit(main())
