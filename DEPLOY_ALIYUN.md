# 通过 SSH 隧道访问云端 KoreAgent

以下步骤适用于安装了 Docker Engine 和 Compose v2 的 Ubuntu 云服务器。示例中的 `user@example.com` 需替换成你的 SSH 用户名和主机名。只向可信来源开放 SSH，无需为应用开放 8765 端口。

## 在服务器上启动

```sh
git clone https://github.com/xrj1111111/KoreAgent.git
cd KoreAgent
cp .env.example .env
chmod 600 .env
nano .env
bash deploy.sh
```

在编辑器里填写模型名称、接口地址和密钥。Linux 容器使用环境变量读取密钥。更换配置后运行 `docker compose up -d`，用 `docker compose logs --tail 80 koreagent` 检查异常。

## 在自己的电脑上打开

```sh
ssh -N -L 8765:127.0.0.1:8765 user@example.com
```

保持 SSH 连接，在浏览器访问 [本机转发地址](http://127.0.0.1:8765)。若本地端口被占用，可以把 `-L` 后第一个端口改为 `18765`，并在云端 `.env` 的 `KORENEXT_ALLOWED_ORIGINS` 中追加 `,http://127.0.0.1:18765`，重新运行 `docker compose up -d`。

## 安全与存储

- 应用没有内置登录。保持 Compose 的回环地址绑定。若必须使用域名，先配置 HTTPS、认证和来源限制，再参考 [Nginx 模板](deploy/nginx-koreagent.conf) 中的 Host 重写和 WebSocket 转发。该模板本身只监听 HTTP，不能直接作为公网入口。
- 数据、工作区与技能分别使用三个 Docker 卷。升级前备份这些卷和私有配置。运行 `docker compose down` 会保留命名卷，加上 `-v` 会删除数据。
- 容器内的 Shell 能访问容器可读的文件和环境变量。不要挂载 Docker 套接字、个人主目录或 SSH 私钥。
