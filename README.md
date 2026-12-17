# KoreAgent Next

**一个可在本机运行的 AI Agent 工作台。** 在同一段对话里拆解任务、审核工具调用、跟踪每一步的结果。长任务中断后，可以从保存的检查点继续。

[快速启动](#快速启动) · [Windows 本地运行](LOCAL_WINDOWS.md) · [云端部署](DEPLOY_ALIYUN.md) · [Docker 与评测](RUN_ON_DOCKER.md)

![KoreAgent Next 对话工作台，显示登录模块重构的三步计划与测试建议](docs/workspace.png)

*用示例数据截取的实际界面。上方显示任务进度，下方保留对话与下一步建议。*

## 从一个任务开始

把一份示例项目放入工作区，新建会话，选择「计划模式」，试试这个请求。

> 梳理登录模块的调用关系，列出需要保留的接口行为，按风险排序给出回归测试计划。先不要修改文件。

1. **审阅计划**　计划模式限制可用工具，允许查看文件和整理任务，禁用写文件和 Shell。你可以接受或退回计划。
2. **执行与审批**　切换到执行模式，指定要完成的步骤。遇到需要审批的工具调用时，查看参数和原因后再决定是否放行。
3. **检查结果**　在「运行」中查看事件、工具调用和用量，在「交付物」中查看生成的文件与链接。需要暂停时，可中断运行并保存检查点。

| 功能 | 可以做什么 |
| --- | --- |
| 定时任务 | 按指定时区安排单次、固定间隔或 Cron 任务，支持暂停和恢复 |
| 记忆与知识库 | 审阅长期记忆和 Wiki 条目，查看修订历史，隔离不再适用的内容 |
| 扩展 | 管理 Skills，接入 MCP 工具服务，按任务需要加载工具 |
| 模型配置 | 连接兼容 OpenAI 接口的模型服务，支持 Chat Completions 和 Responses 两种调用方式 |

## 快速启动

### Docker Compose

准备 Docker 和 Compose v2，在终端运行以下命令。Windows PowerShell 可将 `cp` 换成 `Copy-Item`。

```sh
git clone https://github.com/xrj1111111/KoreAgent.git
cd KoreAgent
cp .env.example .env
```

在根目录的 `.env` 中填写 `KORENEXT_API_KEY`，并核对 `KORENEXT_PROVIDER`、`KORENEXT_MODEL` 和 `KORENEXT_BASE_URL`。可参考 [配置模板](.env.example) 中的 OpenAI、通义千问和 DeepSeek 示例。

```sh
docker compose up -d --build
docker compose ps
```

打开 [工作台](http://127.0.0.1:8765) 或查看 [健康检查](http://127.0.0.1:8765/health)。健康检查只验证服务状态，模型连接可在「设置」里单独测试。使用 `docker compose down` 停止服务并保留命名卷。

### Windows 本地运行

安装 Node.js、npm 和 uv 后，在仓库根目录执行一次前端构建。

```powershell
cd desktop
npm ci --ignore-scripts
npm run build
cd ..
.\启动.bat
```

之后可直接双击 `启动.bat`。首次启动会创建 Python 3.12 环境并安装后端依赖。在「设置」中配置模型，或使用 `backend/.env`。详细说明见 [Windows 指南](LOCAL_WINDOWS.md)。

> [!WARNING]
> 应用没有内置登录，请保持本机访问。Windows 和 Linux 默认允许 Shell 以当前运行用户的权限执行命令。只处理可信内容，优先使用隔离的工作区。可设置 `KORENEXT_HOST_SHELL=false` 禁用无沙箱的命令执行。调用外部模型时，相关提示词、文件内容和工具结果可能被发送到所选服务。

## 代码导览

前端通过 WebSocket 在 `/rpc` 调用 JSON-RPC 方法。FastAPI 负责连接和事件广播，应用层管理会话、运行、任务和审批。SQLite 保存状态，文件系统保存工作区与交付物。

| 入口 | 职责 |
| --- | --- |
| [desktop/src](desktop/src) | React、TypeScript 和 Vite 前端，包含对话工作台、运行详情和设置 |
| [desktop/electron](desktop/electron) | Electron 主进程和预加载脚本 |
| [server.py](backend/kore_next/server.py) · [application.py](backend/kore_next/application.py) | HTTP 与 WebSocket 接口、运行生命周期、事件和审批 |
| [agent.py](backend/kore_next/agent.py) · [runtime_policy.py](backend/kore_next/runtime_policy.py) | 模型调用、工具分发与运行预算 |
| [tasks.py](backend/kore_next/tasks.py) · [checkpoint.py](backend/kore_next/checkpoint.py) | 任务步骤、规格版本与检查点 |
| [memory.py](backend/kore_next/memory.py) · [wiki.py](backend/kore_next/wiki.py) | 记忆维护、知识条目与历史版本 |

## 开发与验证

后端要求 Python 3.11 或更高版本。安装前端依赖后，在 `desktop` 目录运行 `npm test` 执行 Vitest 测试，运行 `npm run build` 做类型检查并构建 Web 和 Electron 代码。Web 构建跳过了 Electron 二进制下载，启动原生窗口还需单独准备 Electron。

本地默认数据目录为 `backend/.koreagent-next/`，工作区为 `backend/workspace/`。这两个目录和私有环境文件均已加入 [Git 忽略规则](.gitignore)。Docker 版本使用独立的命名卷。
