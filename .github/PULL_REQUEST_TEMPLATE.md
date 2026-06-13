## 摘要

<!-- 一两句话讲清这次 PR 在做什么、为什么 -->

## 类型

- [ ] 🐛 Bug fix
- [ ] ✨ New feature / 模板
- [ ] 📝 文档
- [ ] ♻️ 重构(无行为变化)
- [ ] 🔧 工具链(CI / scripts)

## 影响面

- [ ] 不影响 spec / REQ 体系
- [ ] 影响 spec / REQ(列出 REQ-ID:REPLACE_ME)
- [ ] 影响追溯门禁(`scripts/check_traceability.py` 行为变了)
- [ ] 影响 CI 工作流

## ADR / 决策

- [ ] 无需 ADR(纯 bug fix / 文档)
- [ ] 需要新 ADR,在 `docs/adr/` 下加了 `NNNN-*.md`
- [ ] 已有 ADR 编号: `NNNN` —— 这条 PR 是它的实现

## 自检

- [ ] 本地跑过 `python scripts/check_traceability.py`
- [ ] 本地跑过 CI(如果改了工作流)
- [ ] 改了 README 时,徽章里的 owner/repo 路径同步检查过
- [ ] 没有引入新依赖;若引入了,在说明里列出理由