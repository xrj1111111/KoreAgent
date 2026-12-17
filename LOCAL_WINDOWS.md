# 在 Windows 上本地运行 KoreAgent Next

不需要 Docker，不需要 Linux，不需要 GPU。请准备 Node.js 20 或更高版本、npm 和 uv。启动脚本使用 uv 创建 Python 3.12 环境。

---

## 一、最简单的方式：双击 `启动.bat`

从 GitHub 下载源码后，先在仓库根目录执行以下命令构建前端。

```powershell
cd desktop
npm ci --ignore-scripts
npm run build
cd ..
```

之后在 `KoreAgent` 目录下双击 **`启动.bat`**，它会自动完成：

1. 切到 UTF-8 代码页（解决中文乱码）
2. 指向已构建好的前端（`desktop\dist`）
3. 启动后端，3 秒后自动打开浏览器 `http://127.0.0.1:8765`
4. 如果 `.venv` 不存在，会先自动创建并安装依赖（首次约 1 分钟）

停止服务：在窗口里按 `Ctrl+C`。

换端口：命令行里执行 `启动.bat 9000`，然后浏览器打开 `http://127.0.0.1:9000`。

---

## 二、手动方式（三个步骤）

### 1. 建 Python 环境（只需一次）

```powershell
cd <项目目录>\backend
uv venv --python 3.12
uv pip install -r requirements.txt
```

> 用 Python **3.11 / 3.12 / 3.13 / 3.14 都可以**，`httptools`、`pydantic-core` 等都提供 Windows 预编译包，不需要 MSVC。

### 2. 构建前端（只需一次）

```powershell
cd <项目目录>\desktop
npm ci --ignore-scripts --registry=https://registry.npmmirror.com
npx vite build
```

Web 版本使用 `--ignore-scripts` 跳过 Electron 二进制下载。

如果要开发 Electron 桌面窗口才需要那个二进制，可用镜像：

```powershell
$env:ELECTRON_MIRROR="https://npmmirror.com/mirrors/electron/"
```

### 3. 启动

```powershell
cd <项目目录>\backend
$env:KORENEXT_WEB_DIR="<项目目录>\desktop\dist"
.\.venv\Scripts\python.exe -m kore_next.server
```

浏览器打开 `http://127.0.0.1:8765`。

---

## 三、配置模型（必须，否则只会回复"模型尚未配置"）

网页左侧「设置」→ 模型：

| 字段 | 阿里云百炼示例 | DeepSeek 示例 |
| --- | --- | --- |
| Provider | Qwen | DeepSeek |
| 模型 | `qwen-plus` | `deepseek-chat` |
| Base URL | `https://dashscope.aliyuncs.com/compatible-mode/v1` | `https://api.deepseek.com/v1` |
| API Key | `sk-...`（百炼控制台创建） | `sk-...`（DeepSeek 控制台创建） |

点「保存」再点「测试」。Windows 有 DPAPI，Key 会加密保存在本机，下次不用重填。

也可以改用文件方式，在 `backend\.env` 里写

```ini
KORENEXT_PROVIDER=qwen
KORENEXT_MODEL=qwen-plus
KORENEXT_BASE_URL=https://dashscope.aliyuncs.com/compatible-mode/v1
KORENEXT_API_KEY=sk-你的Key
KORENEXT_WEB_DIR=<项目目录>\desktop\dist
```

---

## 四、Windows 上特有的坑（已在本仓库修复）

| 问题 | 症状 | 修复位置 |
| --- | --- | --- |
| 注册表把 `.js` 映射成 `text/plain` | **整页全白**，控制台报 `Expected a JavaScript-or-Wasm module script... text/plain` | `server.py` 强制注册标准 MIME，不受系统设置影响 |
| 旧控制台不解析 ANSI | 日志里出现 `[32mINFO[0m` 之类 | `server.py` 在 Windows 上默认关闭颜色（`KORENEXT_LOG_COLORS=true` 可打开） |
| 没有 `/bin/sh` | Agent 执行命令时报 `Workspace sandbox is unavailable` | `config.py` + `agent.py`：Windows 上改用 `cmd.exe /d /s /c` |
| 子进程中文输出 | 工具返回里中文变乱码 | `sandbox.py`：先按 UTF-8 严格解码，失败再退回本地代码页 |
| 换端口后 WebSocket 403 | 页面能开但一直"连接断开" | `config.py`：Origin 白名单跟随实际端口 |

关于第三点要说清楚：**Windows 上不存在进程级沙箱**（macOS 才有 Seatbelt）。开启 `host_shell` 后，Agent 执行的命令**拥有你当前用户的全部权限**。这是本机自用的合理取舍；如果不接受，设 `KORENEXT_HOST_SHELL=false` 恢复"无沙箱就拒绝执行"。

---

## 五、常见问题

| 现象 | 处理 |
| --- | --- |
| `端口已被占用` | `Get-NetTCPConnection -LocalPort 8765`，结束占用进程，或 `启动.bat 9000` |
| `400 Invalid host header` | 必须用 `127.0.0.1` 或 `localhost` 访问，不能用本机 IP |
| 页面白屏 | 按 F12 看 Console；多半是 MIME 或 `KORENEXT_WEB_DIR` 路径不对 |
| 发消息回"模型尚未配置" | 没填 API Key |
| `npm ci` 卡住 | 加 `--ignore-scripts`（见 2 步） |
| `uv` 找不到 | `powershell -c "irm https://astral.sh/uv/install.ps1 | iex"` |
| 关掉窗口服务就停 | 正常。想常驻可做成 Windows 计划任务（触发器：登录时） |

---

## 六、数据在哪

```
backend\.koreagent-next\       默认数据目录（SQLite、记忆、产物）
backend\workspace\              Agent 的默认工作区
~\.koreagent-next\skills\       用户级 Skill
```

想换位置，设 `KORENEXT_DATA_DIR` / `KORENEXT_WORKSPACE_DIR`。

备份：直接复制这三处即可。
