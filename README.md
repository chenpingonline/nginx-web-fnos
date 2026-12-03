<div align="center">

<img src="packaging/fnos/ICON_256.PNG" alt="nginx-web" width="128" />

# nginx-web for fnOS

**运行在飞牛 fnOS 上的原生 Nginx 反向代理管理器**

通过 fnOS 桌面管理 HTTP/HTTPS 代理、TCP/UDP 转发、SSL 证书、转发服务组与访问统计。

[![Release](https://img.shields.io/github/v/release/chenpingonline/nginx-web-fnos?display_name=tag)](https://github.com/chenpingonline/nginx-web-fnos/releases)
[![Downloads](https://img.shields.io/github/downloads/chenpingonline/nginx-web-fnos/total?label=downloads)](https://github.com/chenpingonline/nginx-web-fnos/releases)
![fnOS](https://img.shields.io/badge/fnOS-x86__64%20%7C%20ARM64-2ea44f)
[![NGINX](https://img.shields.io/badge/Core-NGINX%201.30.7-009639)](https://nginx.org/)
[![License](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)

[下载 Releases](https://github.com/chenpingonline/nginx-web-fnos/releases/latest) · [使用指南](docs/user-guide.md) · [问题反馈](https://github.com/chenpingonline/nginx-web-fnos/issues) · [NGINX](https://nginx.org/) · [nginx-web](https://github.com/chenpingonline/nginx-web) · [Docker Hub](https://hub.docker.com/r/chenpingonline/nginx-web) · [Docker 部署](https://github.com/chenpingonline/nginx-web/blob/master/docker/README.md)

</div>

<p align="center">
  <img src="docs/images/http-rules.png" alt="飞牛版 HTTP(S) 代理列表，显示自定义配置和未分组站点的访问入口及转发服务" width="100%" />
</p>

图中为 0.6.0 标准版的示例站点。展开「自定义配置」可查看从源文件读取的站点，点击行末的编辑按钮可打开对应规则。

---

## 项目简介

nginx-web for fnOS 是 [nginx-web](https://github.com/chenpingonline/nginx-web) 在 **飞牛 fnOS** 上的原生应用，通过结构化表单配置访问入口，将 NAS 应用、容器服务和局域网设备接入统一的域名与端口。

首次安装或配置前，请阅读 [nginx-web 使用手册](docs/user-guide.md)。

- **原生应用**：从 fnOS 桌面打开，管理界面通过统一网关访问，自动跟随平台亮暗主题。
- **独立运行**：FPK 内置 Nginx Open Source 1.30.7，使用自己的进程、配置和日志目录。
- **可视化配置**：管理代理、证书、负载均衡和访问控制，应用前自动校验，失败时尝试回滚。

> [!NOTE]
> 安装和运行无需 Docker，也无需额外安装 Go 或 Node.js。应用不读取、修改或重启飞牛系统 Nginx。仓库名为 `nginx-web-fnos`，fnOS 内的应用名称与安装标识为 `nginx-web`。

---

## 两个项目的关系

两个仓库采用 **共享核心、平台打包分仓库** 的方式维护：本项目基于公共项目构建，负责将同一套管理功能集成到飞牛 fnOS。

| 项目 | 维护范围 |
| --- | --- |
| [nginx-web（公共项目）](https://github.com/chenpingonline/nginx-web) | 通用 Go 管理服务、Vue 管理页面、Nginx 功能与二进制，以及 Linux 安装包和 Docker 构建 |
| [nginx-web-fnos（本项目）](https://github.com/chenpingonline/nginx-web-fnos) | fnOS 应用清单、桌面入口、宿主集成、访问权限、生命周期、权限修复与 FPK 打包 |

通用功能在公共项目中开发和维护，本仓库通过 [`core.lock`](core.lock) 固定公共项目的提交并组装 FPK，不另行维护核心后端、前端或 Docker 副本。应用版本统一来自公共项目的 `VERSION`。fnOS 内的应用名称、安装标识和已有用户数据保持兼容。

飞牛用户请从本项目的 [Releases](https://github.com/chenpingonline/nginx-web-fnos/releases/latest) 下载 FPK；Linux 或 Docker 部署请查看 [公共项目 nginx-web](https://github.com/chenpingonline/nginx-web)。

### Docker 双架构镜像

Docker 镜像发布在 [Docker Hub：chenpingonline/nginx-web](https://hub.docker.com/r/chenpingonline/nginx-web)。`latest` 与版本标签均支持 **Linux AMD64 / ARM64**，Docker 自动选择宿主架构，无需使用架构后缀或指定 `platform`。

可复制的 Compose 配置和快速部署步骤见 [Docker Hub Overview](https://hub.docker.com/r/chenpingonline/nginx-web)；密码初始化、端口映射、数据持久化、备份与升级说明见核心仓库的 [Docker 部署文档](https://github.com/chenpingonline/nginx-web/blob/master/docker/README.md)。Docker 版使用独立管理员账户，镜像与 Compose 配置统一在核心仓库维护。

---

## 功能

| 模块 | 功能 |
| --- | --- |
| 总览 | 查看 Nginx 运行状态、HTTP 请求趋势、连接数、错误率及规则生效状态 |
| HTTP(S) 代理 | 管理域名与路径转发、WebSocket、SSE、HTTP/2、静态文件和跳转 |
| 规则分组 | 共享监听类型、协议、监听端口、证书与 HTTP/2 默认值，支持逐项取消继承 |
| TCP/UDP 代理 | 四层转发、TLS 终止、SNI 分流、PROXY Protocol 与访问控制 |
| 转发服务组 | 管理多个节点、权重、备用节点及负载均衡策略，可供多个规则复用 |
| 飞牛网关 | 通过 fnOS 网关路径访问可信内网 HTTP(S) 服务，支持应用发现与连接检测 |
| 网络拓扑 | 查看最近 60 秒从监听端口、站点到后端的流量，点击节点查看请求数与去向 |
| WAF 防火墙 | 为 HTTP 站点配置 Coraza / OWASP CRS 请求检测、拦截和命中日志 |
| 认证策略 | 管理 Basic Auth 用户和浏览器认证提示，可在多条 HTTP(S) 规则中复用 |
| 限流策略 | 管理请求速率、突发请求、并发连接与下载速度限制 |
| SSL/TLS 证书 | 导入 PEM 证书，通过 ACME DNS-01 自动签发与续期，接入 39 个 DNS 服务商适配器 |
| 请求分析 | 按时段和规则查看 HTTP 请求与 4xx/5xx 趋势，切换到 TCP/UDP 可查看已结束会话和流量 |
| 运行日志 | 查看 HTTP、Stream、Nginx 错误及管理服务日志 |
| 备份与恢复 | 导出 JSON 备份，恢复代理、分组、证书和设置为草稿 |
| 配置历史 | 保存配置快照、查看历史并恢复为草稿 |
| Nginx 配置 | 查看生成配置，导入已有的站点和上游服务组，编辑自定义文件，校验并应用草稿 |
| 全局设置 | 管理默认端口、Worker、TLS、Gzip、Real IP、日志轮转和缓存等参数，并在「动态路由变量」管理 HTTP Map |

首次配置与排查请看 [使用指南](docs/user-guide.md)，详细配置项见 [功能与使用说明](docs/features.md)，DNS 凭据配置见 [DNS 服务商说明](docs/dns-providers.md)。

---

## Nginx 工作方式

### 独立 Nginx

安装包同时包含 Go 管理服务、编译后的管理页面和对应架构的 Nginx。管理服务通过 fnOS 统一网关提供界面与 API，Nginx 负责处理实际代理流量。

```text
管理入口：fnOS 桌面 → 统一网关 → Unix Socket → Go 管理服务
代理流量：客户端 → 应用内置 Nginx → NAS / 容器 / 局域网服务
```

### 配置应用

1. 通过表单创建或修改配置。
2. 应用时生成候选配置，并执行 `nginx -t` 校验。
3. 校验通过后替换正式配置；Nginx 运行时执行平滑重载。
4. 启动或重载失败时，尝试恢复上一份有效配置。

恢复备份或历史快照会生成草稿，检查后再应用。界面上的“保存并应用”会应用全部待生效修改。

> [!IMPORTANT]
> 同一版本提供两种权限模式：`standard` 标准版监听 **1024–65535**，生命周期和服务均以应用用户运行；`full-ports` 全端口版监听 **1–65535**，生命周期使用 root 为内置 Nginx 设置 `CAP_NET_BIND_SERVICE` 后降权。两版的管理服务和 Nginx 均以 `nginx-web` 用户运行，全端口版额外需要 `setcap`、`getcap`、`runuser` 和支持文件能力的安装文件系统。

---

## 支持平台

| fnOS 设备架构 | Release 文件 | 内置 Nginx |
| --- | --- | --- |
| Intel / AMD x86_64 | `nginx-web-<version>-standard-x86_64.fpk` 或 `nginx-web-<version>-full-ports-x86_64.fpk` | Linux AMD64 静态二进制 |
| ARM64 / aarch64 | `nginx-web-<version>-standard-arm64.fpk` 或 `nginx-web-<version>-full-ports-arm64.fpk` | Linux ARM64 静态二进制 |

运行要求：

- **fnOS 1.1.3100 或更新版本**。
- 使用 fnOS 管理员账号安装和访问管理界面。
- NAS 能够连接待代理的目标服务。

文件名中的 `x86_64` 表示 Intel / AMD 64 位，`arm64` 表示 ARM 64 位。当前不提供 32 位或 `all` 通用安装包。

> [!TIP]
> 平台自动主题需要 fnOS 1.2.0401 / App 1.34.0 及以上；旧系统或独立浏览器会跟随浏览器主题。

---

## 安装

### 从 GitHub Releases 安装

1. 打开项目的 [Releases](https://github.com/chenpingonline/nginx-web-fnos/releases/latest)。
2. 根据 NAS CPU 架构和所需权限模式下载对应的 `.fpk`：`standard` 为标准版，`full-ports` 为全端口版。
3. 进入 **fnOS → 应用中心 → 手动安装**。
4. 选择下载好的 FPK 并完成安装。
5. 从 fnOS 桌面打开 **nginx-web**。

升级时可通过手动安装选择新版 FPK，建议先在“备份与恢复”中导出配置。各版本的更新内容和验证范围以 Release 说明为准。

### SHA-256 校验

源码构建会生成 FPK 及对应的 `.sha256` 文件；`make release` 还会生成汇总文件 `SHA256SUMS.txt`。如果下载页附有校验文件，将它与对应的 FPK 放在同一目录。以标准版 x86_64 的 0.6.0 包为例，在 Linux 上执行：

```bash
sha256sum -c nginx-web-0.6.0-standard-x86_64.fpk.sha256
```

若使用汇总校验文件并下载了所有列出的安装包：

```bash
sha256sum -c SHA256SUMS.txt
```

只下载一个包时，按完整文件名筛选对应记录。例如校验标准版 x86_64 包：

```bash
grep -F 'nginx-web-0.6.0-standard-x86_64.fpk' SHA256SUMS.txt | sha256sum -c -
```

macOS 可将上述命令中的 `sha256sum` 替换为 `shasum -a 256`。历史 Release 是否附带校验文件以该版本实际附件为准。

---

## 快速上手

完整步骤见 [使用指南](docs/user-guide.md)，包含 IPv6、证书申请与重新签发、分组继承、TCP/UDP 转发及常见错误排查。

以把 `nas.example.com:9080` 转发到局域网服务 `192.168.1.10:3000` 为例：

1. 确保 NAS 能访问目标服务，并将域名解析到可访问的 NAS 地址。
2. 打开 **HTTP(S) 代理 → 添加代理规则**，保留 HTTP 默认设置，在「域名 / IP」填写 `nas.example.com`，监听端口填 `9080`，监听类型按实际网络选择 IPv4、IPv6 或双栈。
3. 后端协议选 HTTP，主机填 `192.168.1.10`，端口填 `3000`；按需开启 WebSocket 或流式传输。
4. 保存并应用配置，在总览确认规则已生效、Nginx 正在运行，然后访问 `http://nas.example.com:9080`。

需要 HTTPS 时，先在 **SSL/TLS 证书** 导入证书，或通过 ACME 申请，再为规则选择 HTTPS、证书及空闲监听端口（例如 `9443`）。通配符证书和 DNS 凭据填写方式见 [DNS 服务商说明](docs/dns-providers.md)。


---

## 配置与数据

升级前可在 **备份与恢复** 下载 JSON 备份，再通过 fnOS 安装新版本 FPK。备份包含证书私钥，应妥善保管；**不包含 ACME 账户、DNS 凭据或自动续期任务**，迁移到新设备时需重新配置续期，外部引用文件也需单独迁移。

卸载时默认选择「仅卸载，保留数据在原存储空间」。重装后如果原配置校验失败，先打开管理页，按提示修正监听端口或目录授权，再手动应用。

从旧版本升级后，如首页提示统计入口未启用，需要检查并应用一次当前草稿，才能开始采集新的统计数据。

---

## 项目结构

本项目采用 **共享核心、平台打包分仓库**。功能代码只在核心仓库修改；飞牛仓库通过固定提交构建标准版与全端口版的双架构 FPK。

```text
nginx-web/                       # 通用核心仓库
├── cmd/nginx-web/               # Go 管理服务入口
├── internal/                    # 配置、API、证书、统计和 Nginx 管理
├── web/                         # 共用 Vue 管理页面
├── third_party/nginx/           # 分架构 Nginx 与来源资料
├── linux/                       # Linux 安装包与 systemd
├── docker/                      # Docker 镜像与 Compose
└── VERSION                      # 唯一的应用版本来源

nginx-web-fnos/                  # 本仓库
├── core.lock                    # 固定核心仓库、提交与版本
├── cmd/repair-app-data/         # 飞牛专用权限修复 helper
├── packaging/fnos/              # 清单模板、图标、权限与生命周期
├── scripts/                     # 核心获取、FPK 组装、版本读取与校验
├── tests/                       # 飞牛权限、恢复与生命周期测试
├── docs/                        # 飞牛构建说明及共用手册入口
└── dist/                        # 本地 FPK 和校验文件，不提交
```

---

## 从源码构建

### 构建环境

- [fnpack 1.3.3](https://developer.fnnas.com/docs/cli/fnpack/)（加入 `PATH`）。构建默认使用本机已导入的开发者证书签名，可用 `fnpack cert status` 检查证书状态。
- Go 1.26+。
- Node.js 20.19+ 或 22.12+、npm。
- Bash、Python 3、Git、tar 和 `file` 等基础工具。
- 对应架构的 Nginx 静态二进制由核心仓库提供；重建 Nginx 时使用 Docker 隔离依赖。

### 获取源码与开发检查

```bash
git clone https://github.com/chenpingonline/nginx-web-fnos.git
cd nginx-web-fnos
make core                # 获取 core.lock 固定的核心源码
make frontend-install
make test
```

`make test` 在核心仓库构建飞牛模式前端（构建包含类型检查）、运行普通模式与 `full_ports` 的 Go 测试，再验证本仓库的安装恢复流程。前端产物嵌入管理程序，无需在 fnOS 上运行 Vite 开发服务器。

### 构建 FPK

构建脚本自动获取 [`core.lock`](core.lock) 固定的核心源码，从核心仓库组装管理程序、页面、对应架构的 Nginx 与许可证，然后加入本仓库的飞牛宿主集成文件。

```bash
make build-x86       # 标准版 x86_64
make build-arm64     # 标准版 ARM64
make build-x86 PERMISSION_MODE=full-ports  # 全端口版 x86_64
make build-all       # 同版本、两种权限、两个架构，共四个安装包
```

需要重建 Nginx 时，入口 `scripts/build-nginx-on-fnos.sh` 会转调核心仓库的 `scripts/build-nginx.sh`；静态二进制维护在核心仓库。详细步骤见 [源码构建文档](docs/build.md)。

安装包输出到 `dist/`，命名为 `nginx-web-<版本>-<standard|full-ports>-<x86_64|arm64>.fpk`。构建会检查管理程序及 Nginx 的架构、内置版本、包结构和校验和，包中的 `CORE_SOURCE.json` 记录核心提交及源码是否修改。

标准版权限入口使用 `packaging/fnos/cmd/privilege.sh`；全端口版打包时替换为 `packaging/fnos/variants/full-ports/privilege.sh`。每个包只包含所选权限脚本，标准包不携带低端口授权或降权代码。

两种模式只维护 `master`，不再在 `low-port-listen` 上单独开发。它们使用同一应用 ID，属于同一应用的替代安装包，不能并排安装。同版本切换是否允许由 fnOS 决定；不支持时应随下一共同版本升级切换。切回标准版前先将所有低位监听端口改为 1024 以上（包括分组和默认端口）。

### 功能代码只改核心一处

在核心仓库修改 Go、Vue 或共享构建脚本后，可以直接用本地源码构建 FPK：

```bash
NGINX_WEB_CORE=/path/to/nginx-web make build-arm64
```

开发构建允许未提交源码，并在包中记录 `dirty` 状态。默认构建使用 `.cache/core/<commit>` 中的固定源码，拒绝被修改的缓存；不要在缓存目录里开发。

核心代码测试、提交并推送到 `master` 后，在飞牛仓库固定新的核心提交：

```bash
python3 scripts/pin-core.py /path/to/nginx-web
make build-all
```

检查并提交 `core.lock` 的变化。固定提交必须已推送到公开核心仓库，其他机器及 CI 才能获取；不需要复制后端或前端代码。

### 统一版本号

应用版本只修改核心仓库的 [`VERSION`](https://github.com/chenpingonline/nginx-web/blob/master/VERSION)。前端、Go 服务、Linux/Docker 构建与 FPK 文件名均从它读取。飞牛清单由 [`packaging/fnos/manifest.template`](packaging/fnos/manifest.template) 自动填入核心版本，不再单独维护版本号。

`make release` 在隔离 Linux 环境中构建两种模式的两个架构，并执行本机架构两种模式的生命周期测试及标准版集成测试，生成安装包和 `SHA256SUMS.txt`；不会自动创建 GitHub Release。正式 release 要求核心源码干净且与 `core.lock` 一致。

---

## 常见问题

### 会影响飞牛自带的 Nginx 吗？

应用只使用自己的安装、配置、数据和临时目录，不操作系统 Nginx。仍需选择未被其他服务占用的监听端口。

### 需要 Docker 吗？

安装和运行 FPK 不需要。只有从官方源码编译内置 Nginx 时，构建脚本使用 Docker 隔离编译依赖。

### 可以直接编辑 nginx.conf 吗？

系统生成配置保持只读，常规修改通过结构化表单完成；高级用户可在 Nginx 配置页管理独立的 `*.conf` / `*.stream` 文件，并在应用前执行完整校验。

### 为什么没有流量数据？

统计从开始采集后积累；缺失历史保留为空。关闭访问日志会停止规则日志统计。WebSocket、SSE 和长下载在请求结束后才计入完成请求数。TCP/UDP 会话不计入 HTTP 指标。

### 支持哪些证书验证方式？

ACME 当前支持 DNS-01，尚不支持 HTTP-01、IP 地址签发或飞牛系统证书同步。已接入适配器不代表每个 DNS 服务商都经过真实账号验证。

### 为什么首次打开代理端口返回 404？

没有配置规则时，应用的默认 `9080` 端口返回 404。添加匹配域名与端口的代理规则并应用后，再使用该域名访问。

---

## 当前限制

内置 Nginx 未包含 HTTP/3/QUIC、Brotli、Lua/OpenResty、JWT、headers-more、GeoIP2、ModSecurity、第三方主动健康检查或 Prometheus 模块。Basic Auth 密码文件、客户端 CA、静态目录等外部路径需先在飞牛应用设置中授权；应用只接受授权目录内可由 `nginx-web` 用户读取或写入的路径。

每个 Release 的测试范围以发布说明为准；构建与包校验不能替代实体 fnOS 设备的安装、升级及使用验证。

---

## 开发与贡献

欢迎通过 [Issue](https://github.com/chenpingonline/nginx-web-fnos/issues) 反馈飞牛安装、权限或生命周期问题。通用功能问题与代码修改请提交到 [核心仓库](https://github.com/chenpingonline/nginx-web)，平台集成修改在本仓库提交 Pull Request。

问题反馈请尽量包含：

- 应用版本、fnOS 版本和 CPU 架构。
- 可复现的操作步骤、预期结果与实际结果。
- 脱敏后的日志或截图。

请勿上传私钥、DNS Token 或完整配置备份。代码修改请附上相关测试结果，真实 Nginx 及生命周期测试方法见 [测试说明](tests/README.md)。

---

## 致谢

感谢以下开源项目：

- [NGINX](https://nginx.org/)：HTTP 与 Stream 代理核心。
- [lego](https://github.com/go-acme/lego)：ACME 证书签发与 DNS 服务商适配器。
- [Vue](https://github.com/vuejs/core) 与 [Vite](https://github.com/vitejs/vite)：管理界面与前端构建。
- [Phosphor Icons](https://github.com/phosphor-icons/vue)：界面图标。

---

## License

项目源码采用 [GNU GPL v3](LICENSE)。

内置 Nginx 及相关组件遵循各自的许可证，来源和许可证说明见 [NGINX_LICENSE](NGINX_LICENSE)、[NOTICE](NOTICE) 与 [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md)。
