# 内网 HTTP 服务路由

所有客户端通过同一个控制入口 `rhole.distill.fun:443`，使用 WebSocket + TLS，并通过各自的 SOCKS5 代理建立连接。每个应用使用独立服务名和 token，业务端口仅在服务端 Docker 网络内可见。

| 应用 | 公网 HTTPS 域名 | rhole 服务名 | 服务端内部端口 | 客户端目标 |
| --- | --- | --- | --- | --- |
| Hermes | `memory-hermes-test.distill.fun` | `memory_hermes_test` | `15202` | `memory-hermes-test:8647`，对应宿主机 `18649` |
| pg-ripple | `memory-pg-ripple-http.distill.fun` | `memory_pg_ripple_http` | `15203` | `memory-pg-ripple-http:7878`，对应宿主机 `37879` |

`rhole-http.distill.fun` 作为 Hermes 的兼容域名，仍转发到 `15202`。各业务使用不同子域名，保留原始 URI，不需要添加路径前缀。

Hermes 客户端目录为 `/data1/rhole/memory-hermes-test`。pg-ripple 客户端目录为 `/data1/rhole/memory-pg-ripple-http`，独立 Compose 项目及客户端容器，复用同一个 `rhole` 镜像。

远端 `server.toml` 分别配置上述服务名、独立 token 和内部端口。对应 Nginx HTTPS vhost 分别代理至 `rhole-server:15202` 和 `rhole-server:15203`。两个客户端不能共用服务名或 token。

镜像包上传到 `/data1/rhole/rhole-image.tar.gz` 后，执行 `sh /data1/rhole/start-all.sh`，只需加载一次镜像。客户端配置包含代理凭证和 token，仅保存在目标主机，权限为 0400。
