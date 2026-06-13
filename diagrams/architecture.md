# 架构图(起手模板,按实际替换)

下面用 Mermaid `flowchart` 表达 C4 的容器层(container level)。
这是一个 RAG 售后系统的示例骨架,请替换成你的真实容器与边界。
对应 spec:`specs/<feature>/spec.md`(填上)。

```mermaid
flowchart LR
    user([用户 / 客服坐席])

    subgraph sys[售后 AI 系统 · 系统边界]
        api[FastAPI 应用<br/>HTTP 入口]
        orch[Route B 编排器<br/>确定性控制流]
        retr[检索服务<br/>BM25 + 向量 + RRF]
        llm[LLM 语义判断<br/>限定边界调用]
    end

    subgraph data[数据与外部依赖]
        pg[(PostgreSQL<br/>pgvector / AGE)]
        bedrock[[AWS Bedrock]]
    end

    user -->|提问| api
    api --> orch
    orch -->|检索意图| retr
    retr --> pg
    orch -->|语义决策| llm
    llm --> bedrock
    orch -->|带出处的回答| api
    api -->|响应| user
```

> 替换提示:把示例容器换成你系统真实的进程/服务;外部依赖(第三方 API、队列、对象存储)
> 放进 `data` 子图;每个容器一句话职责即可,细节留给 spec 和 ADR。
