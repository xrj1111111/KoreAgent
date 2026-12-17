# 前端构建阶段：Vite 打包 desktop/ 得到静态站点（/app/web）。
FROM node:20-bookworm-slim AS frontend
WORKDIR /build/desktop
# 国内服务器默认走 npmmirror；可用 --build-arg NPM_REGISTRY=https://registry.npmjs.org 切回官方源。
ARG NPM_REGISTRY=https://registry.npmmirror.com
COPY desktop/package.json desktop/package-lock.json ./
RUN npm ci --ignore-scripts --no-audit --no-fund --registry=$NPM_REGISTRY
COPY desktop/ ./
RUN npm run build

# 运行阶段：FastAPI + 静态前端。
FROM python:3.12-slim-bookworm
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    DEBIAN_FRONTEND=noninteractive \
    KORENEXT_HOST=0.0.0.0 \
    KORENEXT_PORT=8765 \
    KORENEXT_DATA_DIR=/var/lib/koreagent/data \
    KORENEXT_WORKSPACE_DIR=/var/lib/koreagent/workspace \
    KORENEXT_USER_SKILLS_DIR=/var/lib/koreagent/skills \
    KORENEXT_WEB_DIR=/app/web

WORKDIR /app/backend
COPY backend/requirements.txt ./
# 国内服务器默认走阿里云 PyPI 镜像；可用 --build-arg PIP_INDEX=https://pypi.org/simple 切回官方源。
ARG PIP_INDEX=https://mirrors.aliyun.com/pypi/simple
RUN apt-get update && apt-get install -y --no-install-recommends git tzdata \
    && rm -rf /var/lib/apt/lists/* \
    && pip install --no-cache-dir -i $PIP_INDEX -r requirements.txt \
    && useradd --system --uid 10001 --create-home koreagent \
    && mkdir -p /var/lib/koreagent/data /var/lib/koreagent/workspace /var/lib/koreagent/skills \
    && chown -R koreagent:koreagent /var/lib/koreagent
COPY backend/kore_next ./kore_next
COPY --from=frontend /build/desktop/dist /app/web
USER koreagent
EXPOSE 8765
HEALTHCHECK --interval=30s --timeout=3s --start-period=15s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8765/health', timeout=2)" || exit 1
CMD ["python", "-m", "kore_next.server"]
