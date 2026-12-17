#!/usr/bin/env bash
# KoreAgent Next 一键部署脚本（在服务器上、仓库根目录执行：bash deploy.sh）
set -euo pipefail
cd "$(dirname "$0")"

fail() { echo "[deploy] ✗ $*" >&2; exit 1; }
info() { echo "[deploy] $*"; }

command -v docker >/dev/null 2>&1 || fail "未安装 Docker，先执行：curl -fsSL https://get.docker.com | bash -s docker --mirror Aliyun"
docker compose version >/dev/null 2>&1 || fail "缺少 Docker Compose v2 插件（docker compose），请重装 Docker"

[ -f compose.yaml ] || fail "当前目录没有 compose.yaml，请在仓库根目录执行"
[ -f .env ] || fail "缺少 .env：先执行 cp .env.example .env 并填写 KORENEXT_API_KEY"

chmod 600 .env || true
if ! grep -Eq '^KORENEXT_API_KEY=.+' .env; then
  info "警告：.env 里 KORENEXT_API_KEY 为空，页面会提示“模型尚未配置”"
fi

info "构建镜像（首次较慢，可 Ctrl+C 中断后重试）..."
docker compose build

info "启动容器..."
docker compose up -d

info "等待健康检查（最多 60s）..."
ok=0
for _ in $(seq 1 30); do
  if curl -fsS --max-time 2 http://127.0.0.1:8765/health >/dev/null 2>&1; then ok=1; break; fi
  sleep 2
done

docker compose ps
if [ "$ok" = "1" ]; then
  info "健康检查通过：$(curl -fsS http://127.0.0.1:8765/health)"
  echo
  echo "本地访问（在你自己的电脑上执行，保持窗口不要关）："
  echo "  ssh -N -L 8765:127.0.0.1:8765 root@<服务器公网IP>"
  echo "然后浏览器打开 http://127.0.0.1:8765"
else
  info "健康检查未通过，最近日志："
  docker compose logs --tail=80
  exit 1
fi
