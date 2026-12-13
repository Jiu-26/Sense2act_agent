# Sense2Act · SignalX

招投标商机发现与情报调查平台：**采集公告与新闻 → 发现信号 → Agent 深度调查 → 带证据链的报告 → 反馈迭代**。

市面产品回答"发生了什么"，Sense2Act 回答"这件事查实了没有、哪些还没查清、依据是什么"。

## 架构

```mermaid
flowchart LR
    CO[collector<br/>常驻采集] -->|领取 ingest-queue<br/>POST documents · ingest-runs| API
    subgraph Backend [Backend · Spring Boot + PostgreSQL]
        API[REST + SSE<br/>状态机 · 留痕 · 证据 · 报告]
    end
    SW[signal-worker<br/>招投标 + 新闻检测] -->|GET detection-queue<br/>POST signals| API
    API -->|EMBEDDING_ENDPOINT| SA[signal-api<br/>/embed · bge-small-zh]
    AG[agent<br/>Sense2act S1–S7] -->|领取 · steps · evidences<br/>report · complete| API
    FE[frontend<br/>React] -->|REST + SSE| API
```

后端是唯一的数据与流程中枢：外部服务只调后端、互不直连；所有不变量（状态机、轮次/预算上限、证据引用）在后端强制。

| 环节 | 谁做 | 怎么交接 |
| --- | --- | --- |
| 采集 | `collector` 的 `python -m collector` | 领取到期信息源（前端「信息源管理」配置），复用 agent 的爬虫适配器抓取，`POST /internal/documents`（去重、快照、机构归一、基线），`POST /internal/ingest-runs` 回报健康度 |
| 信号 | `signal-service` 的 `python -m bridge` | 拉 `detection-queue`。招投标公告：取同单位历史跑检测；新闻：从快照读原文时间，按主体与事件归组、多来源共振评分。命中 `POST /internal/signals`，评分达策略阈值后端自动立项 |
| 调查 | `agent` 的 `python -m sense2act worker` | 领取 `created` 调查 → `start` → `context` 装配信封（招投标 → tender，新闻 → rumor）→ S1–S7 循环；台账每条决策实时回写为 steps / questions / evidences |
| 报告 | agent 提交，后端校验 | 每条结论必须引用已登记证据；fact / inference / speculation 分开；`complete` 后信号 confirmed |
| 呈现 | `frontend` | REST 读数据，SSE 实时看调查时间线与全局通知；反馈写回 |
| 语义检索 | `signal-service` 的 `/embed` | 后端 `EMBEDDING_ENDPOINT` 线约，与检测共用同一个 512 维模型 |

字段级映射见 [docs/integration.md](docs/integration.md)；后端接口契约见 [Backend/docs/api-design.md](Backend/docs/api-design.md)。

## 目录

```
Sense2Act/
├── Backend/          Spring Boot 后端：数据、流程、契约（文档在 Backend/docs）
├── collector/        常驻采集：领取到期信息源 → 抓取 → 推文档（适配器复用 agent/sense2act/crawler）
├── signal-service/   信号服务：招投标/新闻检测算法 + bridge/（后端检测 worker）+ /embed
├── agent/            Sense2act 调查 Agent：S1–S7 循环 + sense2act/bridge/（后端调查 worker）
├── frontend/         SignalX 工作台：React + Vite，直连后端
├── scripts/demo.py   全链路演示（招投标 + 新闻）
├── docs/             跨组件文档
├── deploy/           服务器部署：生产变量模板、宿主机 nginx 示例、步骤说明
├── .github/workflows/ci.yml   按目录只跑改动组件的测试
├── docker-compose.yml / docker-compose.prod.yml / .env.example
└── _archive/         重构前的原始压缩包（不入库）
```

## 在新电脑上查看已保存的三组案例

准备 Python 3.10 及以上版本、Docker Desktop（Linux 容器，Compose 2.24.4 及以上）。下载分支 ZIP 后先完整解压，或用 Git 克隆该分支。在包含 `docker-compose.portable.yml` 的项目根目录打开终端。首次构建需联网拉取镜像和依赖，无需单独安装 Node.js、Java 或配置模型密钥。

```bash
python scripts/portable_demo.py
python scripts/verify_portable_demo.py
```

启动完成后打开 [演示站](http://127.0.0.1:15200/)，账号为 `analyst@sense2act.local`，密码取自本机首次启动生成的 `.env.portable` 中的 `SEED_ANALYST_PASSWORD`。请保留此文件，勿上传或共享。第二条命令用于核对 Apple、Amazon、南通三组报告和文档导出，以及证据快照读取。

- 登录后打开 [Apple 调查报告](http://127.0.0.1:15200/#/reports/inv_01M9D7Y75AQEYX98BNMFK68A0G)，从「媒体核验」对比画面、音轨，从「我的 Agent」查看已保存的说明文档。报告级核验只显示已有记录，可打开 [任务级五维核验](http://127.0.0.1:15200/#/trust?report=rep_01M9D85EYB42G3R8Y45RBB4BSF&task=exe_01M9DCXC87ESRCZNV2P6CXJ28R) 查看本次任务的依据。
- Apple 报告为明确标注的演示改编版，页面选取 5 条已定位材料和 8 项待核问题。这里的「已核事实」只表示所述内容能在给定材料中定位，不能据此认定当下设备、地区与账号可用。改编过程可查看 `demo-data/curate_apple_report.sql`。
- 三组历史案例保留引用和快照，未随包提供原始调查台账生成的交互图。要单独演示节点选取、支撑路径与同源边，请打开 [独立证据链样例](http://127.0.0.1:15200/chain.html?src=./demo.web.json)。样例与三组报告分开。
- 默认只启动历史成果查看环境。发起新调查、模型规划、云端网页执行和外部业务写入需要另行配置。下方全栈开发环境的账号和端口与此处不同。

默认前端端口为 `15200`，接口端口为 `18080`。如遇端口占用，修改 `.env.portable` 的 `PORTABLE_WEB_PORT`、`PORTABLE_API_PORT`，重新执行启动命令并相应调整上述链接。重复启动会复用本机 `sense2act-portable` 数据卷，已有同名项目请沿用其原配置。停止服务并保留数据可运行

```bash
docker compose -p sense2act-portable --env-file .env.portable -f docker-compose.yml -f docker-compose.portable.yml stop
```

已用旧版演示包启动过且保留了数据卷的电脑，更新代码后会继续读取旧报告。要升级 Apple 演示报告，请先备份该数据卷，再在项目根目录执行下列两条命令。脚本按报告编号修改，重复执行不会增加事实或待补项。

```bash
docker compose -p sense2act-portable --env-file .env.portable -f docker-compose.yml -f docker-compose.portable.yml cp demo-data/curate_apple_report.sql postgres:/tmp/curate_apple_report.sql
docker compose -p sense2act-portable --env-file .env.portable -f docker-compose.yml -f docker-compose.portable.yml exec -T postgres psql -U sense2act -d sense2act -v ON_ERROR_STOP=1 -f /tmp/curate_apple_report.sql
```

## 快速开始（全栈容器）

前置：Docker Desktop。

```bash
cp .env.example .env              # 默认值即可跑；国内网络把 HF_ENDPOINT 改成 https://hf-mirror.com
docker compose up -d --build      # 首次构建会下载 CPU 版 torch 与语义模型
python scripts/demo.py            # 招投标与新闻两条链路：入库 → 检测 → 立项 → 调查 → 报告
```

打开 http://127.0.0.1:5173 ，用 `analyst@sense2act.local / analyst123` 登录（另有 `admin / admin123`、`viewer / viewer123`）。
demo 运行时打开对应调查页，可实时看到 Agent 的每一轮查证。`--scenario tender|news` 只跑其中一条。

两条演示链路：

- **招投标**：「XX市第一人民医院」4 条历史公告 + 1 条 480 万 AI 辅助诊断招标 → 金额与新颖性异常信号 → 调查。
- **新闻**：4 家媒体对"科大讯飞等联合发布智能化工大模型 3.0Pro"的真实报道 → 竞品动态信号（4 个独立来源共振）→ 传闻核实调查。样本日期为 2026-08-31 / 09-03，平台新闻配置回看 180 天，2027-02 底前有效。

Agent 默认 `AGENT_MODE=replay`：招投标信号回放 `agent/examples/tender_medical_ai`，新闻信号回放 `agent/examples/ai_model_release`，零 key、结果可复现，写回后端的是真实的调查、证据和报告。
接真实模型：`.env` 里设 `AGENT_MODE=live` 和 `DEEPSEEK_API_KEY`，再 `docker compose up -d agent`。

真实数据：在前端「信息源管理」新增信息源（适配器如 `ccgp` 中国政府采购网，采集配置写关键词、品目等，见 [collector/README.md](collector/README.md)），采集服务到点自动抓取入库。

## 服务器部署

```bash
cp deploy/prod.env.example .env       # 填强随机值;必填项留空会拒绝启动
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d --build
```

宿主机 nginx 终止 TLS 后反代到前端容器（`deploy/nginx.conf.example`）。完整步骤、更新与备份见 [deploy/README.md](deploy/README.md)。

## 本地开发

各组件可单独在 IDE 里跑，其余用容器补齐：

```bash
docker compose up -d postgres signal-api      # 数据库 + 向量端点
# Backend：IDEA 运行 BackendApplication（local profile，连 localhost:5432）
#   环境变量 INTERNAL_API_KEY=local-dev-internal-key，EMBEDDING_ENDPOINT=http://127.0.0.1:8001/embed（可选）
cd frontend && npm install && npm run dev     # http://127.0.0.1:5173，/api 自动代理到 8080
cd agent && INTERNAL_API_KEY=local-dev-internal-key python -m sense2act worker --mode replay
cd signal-service && INTERNAL_API_KEY=local-dev-internal-key python -m bridge   # 需本地语义模型，见其 README
cd collector && PYTHONPATH=../agent INTERNAL_API_KEY=local-dev-internal-key python -m collector
```

## 测试

| 组件 | 命令 |
| --- | --- |
| Backend | `cd Backend && mvn -B verify`（Testcontainers，需 Docker） |
| signal-service | `cd signal-service && python -m pytest -q`（Windows 加 `PYTHONUTF8=1`） |
| agent | `cd agent && pip install -r requirements.txt && python -m unittest discover -s tests -p "test_*.py"`（Windows 加 `PYTHONUTF8=1`） |
| collector | `cd collector && pip install -r requirements.txt && PYTHONPATH=../agent python -m unittest discover -s tests -p "test_*.py"` |
| frontend | `cd frontend && npm run build`（含类型检查） |

CI（`.github/workflows/ci.yml`）在 push / PR 时按改动目录只跑相关组件，命令与上表一致；后端改动的 PR 另跑 oasdiff 契约破坏性检查。
三个 worker 各有契约测试（`collector/tests`、`signal-service/tests/test_bridge*.py`、`agent/tests/test_bridge.py`），用假后端校验与后端一致的不变量。

## 当前边界

- **真实模型**：默认 replay 只回放两个录制案例；live 模式需要 DeepSeek key，真实公告上的调查质量、token 消耗与耗时还没系统测过。
- **采集范围**：已接中国政府采购网、天津政采、乙方宝（仅列表级）和头条/南周/央视/搜狗微信（新闻检索）。不做验证码对抗、签名逆向、代理池；被拦截如实回报，源健康度随之降级。
- **新闻监测主体**：由 `signal-service/signals/news/platform.json` 配置（医疗 AI 竞品与行业主体），换监测对象改这个文件，或用 `SIGNAL_NEWS_CONFIG` 指向别的配置。
- **前端 Mock 已移除**：页面只读真实后端。原 Mock 版本在 `_archive/前端.rar`。
