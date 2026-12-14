# distill.fun 服务端部署

远端目录：`/lyndon/iData/rathole-server`。此 Compose 仅启动服务端，使用该目录的 `server.toml` 并保留原有服务 token，不使用仓库根目录 Compose 的演示配置。Cargo 包名、release 二进制、运行日志模块和镜像名称均为 `rhole`。

最终入口：

- 客户端控制连接：`rhole.distill.fun:443`，WebSocket + TLS。
- Hermes 业务访问：`https://memory-hermes-test.distill.fun`（兼容域名 `rhole-http.distill.fun`）。
- pg-ripple 业务访问：`https://memory-pg-ripple-http.distill.fun`，内部端口 `15203`。
- `12333` 和 `15202` 只在 Docker 网络内访问，Compose 不发布宿主机端口。

## 构建和传输

在仓库根目录执行：

```sh
IMAGE_TAG=$(git describe --tags --always --dirty)
docker build --build-arg VERSION="$IMAGE_TAG" -t "rhole:$IMAGE_TAG" .
docker save "rhole:$IMAGE_TAG" | gzip > /tmp/rhole-image.tar.gz
scp /tmp/rhole-image.tar.gz ubuntu@distill.fun:/lyndon/iData/rathole-server/
scp docker/distill/docker-compose.yml ubuntu@distill.fun:/lyndon/iData/rathole-server/
```

远端执行（`.env` 的 IMAGE_TAG 使用刚构建的实际标签）：

```sh
cd /lyndon/iData/rathole-server
docker load -i rhole-image.tar.gz
printf 'IMAGE_TAG=v0.5.0-17-ga292f7e-dirty\n' > .env
docker compose config --quiet
docker compose up -d --pull never
docker compose ps
docker compose logs --tail 50
```

`server.toml` 需要可由容器 UID 1000 读取。参考 `server.toml.example`，保留原 token，并设置 `[server.transport] type = "websocket"`、`[server.transport.websocket] tls = false`。Nginx 负责终止 TLS。控制端口在容器内监听 `12333`，HTTP 服务 `memory_hermes_test` 在客户端连通后监听 `15202`。Nginx 通过共享的 `nginx-443_default` Docker 网络访问服务端。

## Nginx 入口

将 `nginx-control.conf`、`nginx-http.conf` 和 `nginx-pg-ripple.conf` 的 server 块插入 `/lyndon/iData/nginx-443/nginx.conf` 的 `http {}` 中。该配置使用现有的 `$connection_upgrade` map 和通配符证书。先备份配置，然后执行：

```sh
docker exec nginx-ssl nginx -t
docker exec nginx-ssl nginx -s reload
```

控制链路：客户端 → `rhole.distill.fun:443` → HAProxy → Nginx `8444` → WebSocket `rhole-server:12333`。

业务链路：浏览器 → `https://rhole-http.distill.fun:443` → HAProxy → Nginx `8444` → `rhole-server:15202` → WebSocket 隧道 → 内网客户端 → 本地 HTTP 服务。

## 内网客户端

复制 `client.toml.example` 为 `client.toml`，填写远端现有的 `memory_hermes_test` token，并将 `local_addr` 改为实际 HTTP 服务地址，然后运行：

```sh
rhole -c client.toml
```

客户端必须启用 websocket、`tls = true`，并将 TLS hostname 设置为 `rhole.distill.fun`。客户端镜像中执行的是 `/app/rhole`；如果客户端以 Docker 运行，`local_addr` 应使用该容器能够访问的服务地址。

没有客户端在线时，HTTP 域名会返回 502。临时客户端仅用于部署验证，测试结束后退出；业务内容需要实际内网客户端上线。服务器已备份原 TCP 配置及 Nginx 配置。

普通 SSH/TCP/UDP 业务不能直接套用此 HTTP 域名入口，需要单独设计对应的 stream/TLS 等接入方式。

两个业务的完整路由及客户端目录见 `ROUTES.md`。

## SOCKS5 隧道的闲置连接

两条服务均设置 `tcp_pool_size = 0`，有业务请求时才新建数据通道。默认预建的八条 TCP 数据通道可能在代理链路闲置后失效，表现为控制连接正常但首次 HTTP 请求一直等待；关闭预建连接可避免继续复用这些闲置通道。未设置该选项时仍保持默认八条，UDP 行为不变。

公网服务端使用修复镜像 `rhole:v0.5.0-18-g4d7eea8-dirty-poolfix`。客户端仍可使用原镜像，无需经 tailnet 重新传输。
