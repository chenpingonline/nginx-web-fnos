# 飞牛版使用指南

## 安装与首次访问

1. 打开 [FPK 下载页](https://github.com/chenpingonline/nginx-web-fnos/releases/latest)，选择与 NAS 架构匹配的安装包。监听 9080、9443 等高位端口可用标准版，需要应用直接监听 80 或 443 时选全端口版。
2. 在 **fnOS → 应用中心 → 手动安装** 中选择 FPK。安装完成后，用管理员账户从 fnOS 桌面打开 **nginx-web**。
3. 打开 **HTTP(S) 代理 → 添加代理规则**，填写客户端访问的域名和监听端口，在「默认路径」中填写 NAS 能访问的目标主机与端口。点击「保存并应用」，到总览确认规则已生效，再从客户端访问该域名。

如果希望通过 fnConnect 打开可信内网服务，进入侧栏的 **飞牛网关**，在已识别的应用旁点击「接入」，也可以手动添加服务路径和转发地址。保存后通过该服务的网关入口访问。

## 升级、卸载与重装

- **升级**前在「备份与恢复」导出 JSON，再手动安装同架构的新版 FPK。备份含证书私钥，跨设备迁移还需要另行处理 DNS 凭据、ACME 续期任务和外部文件。
- **暂时卸载**时，向导默认选择「仅卸载，保留数据在原存储空间」。重装到原存储空间后若提示原配置校验失败，打开管理页按提示修复，再手动应用。
- **删除应用数据**会清除配置、证书、ACME 任务、历史版本和运行统计。选择前请确认需要保留的数据已备份。

## 继续配置

| 任务 | 共用手册 |
| --- | --- |
| 分清访问域名、监听地址与后端地址 | [第一条 HTTP 代理](https://github.com/chenpingonline/nginx-web/blob/master/docs/user-guide.md#4-创建第一条-http-代理) · [IPv6 与监听地址](https://github.com/chenpingonline/nginx-web/blob/master/docs/user-guide.md#6-使用-ipv6-或双栈) |
| 为站点启用 HTTPS | [证书导入、签发与续期](https://github.com/chenpingonline/nginx-web/blob/master/docs/user-guide.md#5-配置-https-和证书) |
| 导入已有站点或迁移 Map | [全局设置与自定义配置](https://github.com/chenpingonline/nginx-web/blob/master/docs/user-guide.md#14-全局设置与自定义配置) |
| 追踪请求去向与错误 | [总览、请求分析与日志](https://github.com/chenpingonline/nginx-web/blob/master/docs/user-guide.md#11-总览请求分析与日志) |
| 配置网关路径与证书信任 | [飞牛网关路径代理](https://github.com/chenpingonline/nginx-web/blob/master/docs/user-guide.md#飞牛网关路径代理) |

[返回项目首页](../README.md) · [完整使用手册](https://github.com/chenpingonline/nginx-web/blob/master/docs/user-guide.md)
