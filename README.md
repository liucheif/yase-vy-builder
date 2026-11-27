# 亚瑟 RE-SS-01 专用固件构建器

基于 `VIKINGYFY/immortalwrt`（分支 `owrt`，内核 6.18）为 **京东云亚瑟 AX3000Pro（RE-SS-01 / IPQ6000）** 单独构建的固件。

## 为什么要单独建项目

亚瑟与太乙 ER1 硬件不同（SOC ipq6000、KERNEL_SIZE 6144k、DTS config@cp03-c2、带 WiFi6），插件需求也不同，混在一条构建线里会互相拖累。

## 这条线与 LibWrt 的区别

| 项 | 本线（VIKINGYFY） | LibWrt 线 |
|---|---|---|
| 硬件加速 | **PPE（qca-ppe-qos）** | NSS 全套（11 个驱动包） |
| 内核 | 6.18 | 6.12 |
| 体积 | 约 60–75MB | 164MB |

## 内置插件（12 项）

| 插件 | 作用 | 来源 |
|---|---|---|
| luci-app-smartdns | DNS 分流 | immortalwrt/luci |
| luci-app-nlbwmon | 流量监控 | immortalwrt/luci |
| luci-app-eqos | 单 IP 限速 | immortalwrt/luci |
| luci-app-autoreboot | 定时重启 | immortalwrt/luci |
| luci-app-filemanager | 文件管理 | immortalwrt/luci |
| luci-app-arpbind | IP-MAC 绑定 | immortalwrt/luci |
| luci-app-ttyd | 网页终端 | immortalwrt/luci |
| luci-app-upnp | UPnP 端口映射 | immortalwrt/luci |
| luci-app-qca-ppe-qos | PPE 硬件 QoS | VIKINGYFY package/emortal |
| luci-app-fullconenat-sonic | Fullcone NAT | VIKINGYFY package/emortal |
| luci-app-router-tool | 路由器工具箱 | VIKINGYFY package/emortal |
| luci-app-firewall / package-manager | 防火墙 / 软件包管理 | immortalwrt/luci |

全部带中文语言包。默认主题 **Argon**。

## 手动触发

```
gh workflow run build.yml --repo liucheif/yase-vy-builder
```

或网页 Actions → Build VyImmortalWrt Yase → Run workflow。

## 产物

`immortalwrt/bin/targets/qualcommax/ipq60xx/` 下的 `*factory.bin`（eMMC 烧写）与 `*sysupgrade.bin`（后台升级）。

固件出厂默认地址 **http://192.168.1.1**。
