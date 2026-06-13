# Security Policy

## 支持的版本

这是个**文档 / 模板型仓库**,没有运行时,所以没有"受影响版本"一说。
建议始终使用 `main` 分支的最新内容。

## 报告漏洞

请**不要**在公开 issue 里贴漏洞细节。通过以下任一方式私密报告:

- GitHub Security Advisories:
  <https://github.com/CherryYin/human-ai-codevelopment/security/advisories/new>(推荐)
- 邮件:REPLACE_ME@example.com

我们会在 7 天内确认收到,并在 30 天内给出处理计划。

## 这个仓库需要担心的攻击面

几乎没有。如果有,大概率是:

- `.github/workflows/ci.yml` 被注入了恶意步骤(请 review workflow 改动)
- 有人通过 PR 替换 `scripts/check_traceability.py` 为恶意脚本
- `docs/sketches/` 里贴的 Excalidraw / 外链图床(本仓库不主动引外链)

## 最佳实践(给使用本骨架的下游项目)

- 锁 `specify-cli` 版本,不要 `git+https://...@main`
- 把 `.specify/memory/constitution.md` 当不可变资产,变更走 ADR
- 给 `scripts/check_traceability.py` 加单元测试,别让它在 CI 里静默坏掉