# Constitution Seed —— 喂给 /speckit.constitution 的原料

> 这不是 live constitution。live 版本由 Spec Kit 生成并维护在
> `.specify/memory/constitution.md`。把下面这些原则作为参数粘给
> `/speckit.constitution`,让它整理成正式宪法。按项目实际删改。

## 核心架构原则

1. **Route B(确定性编排)**:控制流由确定性代码编排,LLM 只被限定在语义判断的边界上
   (意图识别、抽取、排序等),不让 LLM 接管流程控制。能用规则/工具解决的,不交给模型。

2. **Provenance-first(溯源优先)**:任何对外结论都必须可追溯到来源。检索结果带出处,
   决策记录进 ADR,需求带 REQ-ID,代码 commit 引用 task/REQ。没有溯源的输出视为缺陷。

3. **Simplicity-first(简单优先)**:优先最简方案。引入新组件/新依赖需在 ADR 里说明
   "为什么现有手段不够"。复杂度必须被需求逼出来,而不是预先准备。

## 工程约定

4. **结构化分块优于定长分块**:文档切分以 TOC / 结构为依据,辅以自适应合并,
   不用无脑定长切。

5. **混合检索**:BM25 + 向量 + RRF 融合;reranker 视场景启用。检索质量有量化指标守门。

6. **三层 agent 模型**:管理层 / 编译层 / 运行时职责分离,边界清晰。

7. **测试可派生于 spec**:验收标准用 EARS 句式书写,使其天然可测;每条需求至少一条测试。

## 技术栈基线(按实际填)

- 语言/框架:Python / FastAPI
- 存储:PostgreSQL + pgvector(图谱场景叠加 Apache AGE)
- 模型:AWS Bedrock
- 分层:Service 层 / Repository 层(参见团队编码规范)

## 治理

- 宪法变更需走 PR 并在 commit 说明动机。
- 与宪法冲突的 spec / plan 必须先改宪法或显式申请例外,不得静默绕过。
