# KoreAgent Docker 与评测

在仓库根目录将 `.env.example` 复制为 `.env`，填写模型配置后运行以下命令。

```sh
docker compose build
docker compose up -d
```

服务默认只监听本机 127.0.0.1:8765。首次启动前，通过环境变量设置
`KORENEXT_PROVIDER`、`KORENEXT_MODEL`、`KORENEXT_API_KEY` 和
`KORENEXT_BASE_URL`。请勿提交包含密钥的文件。

评测需要主机上的 Python 3.12、Docker、`datasets`，以及两个基准各自的官方评分器。
从本目录执行：

```sh
python -m pip install datasets
docker build -t koreagent:benchmark .
PYTHONPATH=backend python -m kore_next.benchmark swebench --limit 1 --output runs/swe-smoke.jsonl
PYTHONPATH=backend python -m kore_next.benchmark featurebench --limit 1 --output runs/feature-smoke.jsonl
```

Windows PowerShell 中先运行 `$env:PYTHONPATH='backend'`，然后用
`py -3.12 -m kore_next.benchmark ...`。去掉 `--limit 1` 可运行全量任务。
预测文件交给官方 `swebench eval verified` 或 `fb eval --split fast` 评分。
以上命令用于生成预测，未提供已验证的基准成绩。
