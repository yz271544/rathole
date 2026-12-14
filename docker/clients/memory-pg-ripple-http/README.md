# memory-pg-ripple-http 客户端

目标主机：`root@100.64.0.10`。部署目录：`/data1/rhole/memory-pg-ripple-http`。

链路：`https://memory-pg-ripple-http.distill.fun` → distill.fun 的 Nginx/rhole 服务端 → WebSocket + TLS 隧道（经 SOCKS5 代理连接 `rhole.distill.fun:443`）→ 客户端 → `memory-pg-ripple-http:7878`。宿主机端口 `37879` 对应容器内部端口 `7878`。

`client.toml` 包含代理凭证和现有服务 token，只保存在目标主机。配置文件属主为容器 UID 1000，权限为 0400；宿主机部署目录仅 root 可访问。仓库中的示例不含真实凭证。

当前 rhole 配置接受 `socks5://`，将原始目标域名发送给代理，连接目标由代理解析，等同于 socks5h。客户端启动过程也会执行本地 DNS 查询，Compose 的 extra_hosts 为启动时的本地预解析提供记录，实际 SOCKS5 连接仍将原始域名交给代理解析。

客户端与业务容器共用已有的 `memory-pg-ripple-http_default` 网络，不发布新的宿主机端口。服务名使用远端现有的 `memory_pg_ripple_http`，沿用其 token。

## 镜像上传后启动

通过另一条链路将镜像包上传到 `/data1/rhole/rhole-image.tar.gz`，然后在目标主机执行：

```sh
cd /data1/rhole/memory-pg-ripple-http
sh start.sh
```

脚本仅在镜像缺失时校验并加载镜像包，再启动客户端；不会从镜像仓库自动拉取。可用 `sh start.sh /other/path/rhole-image.tar.gz` 指定其他位置。

```sh
docker compose ps
docker compose logs --tail 50
docker compose restart client
```

此客户端占用现有 `memory_pg_ripple_http` 隧道；不要同时为该服务运行第二个客户端。应用根路径当前返回 404，不能仅据此判定隧道失败，应使用实际业务路径验证。

此客户端与 Hermes 使用独立服务名、token 和业务端口，共用控制入口 `rhole.distill.fun:443`。
