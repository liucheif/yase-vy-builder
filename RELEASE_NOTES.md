# 亚瑟 RE-SS-01 固件 · 基于 VIKINGYFY/immortalwrt（内核 6.18）

**构建时间：2026-11-28 05:29（北京时间）**
**源仓库：VIKINGYFY/immortalwrt @ owrt，KERNEL_PATCHVER 6.18**
**Run：46063626529**

| 文件 | 体积 | MD5 |
|---|---|---|
| `vy-yase-RE-SS-01-6.18-factory.bin` | 24 MB | `56b0ebe15f9d801e2d6c8c7eb7b5c87a` |
| `vy-yase-RE-SS-01-6.18-sysupgrade.bin` | 24 MB | `0413087a24a4a70f625e50c62f5b2cca` |
| `vy-yase-RE-SS-01-6.18-manifest.txt` | 9.2 KB | 303 个包 |


## 一、适用机型

**京东云亚瑟 AX3000Pro（RE-SS-01 / IPQ6000）** 专用。
⚠️ 不要刷到太乙 ER1（RE-CS-07）、雅典娜（RE-CS-02），硬件与分区都不同。

## 二、文件说明

| 文件 | 用途 |
|---|---|
| `*factory.bin` | eMMC 首次烧写（刷机救砖、原厂转 OpenWrt） |
| `*sysupgrade.bin` | 已在 OpenWrt 上升级，LuCI 系统→备份/刷写 里刷 |
| `*manifest` | 包清单，核对插件是否都在 |

## 三、首次登录

- 地址：**http://192.168.1.1**
- 账号：`root` / 密码：`password`

## 四、默认状态

- 主题：**Argon**（开机即为 Argon，非 LuCI 自带 bootstrap）
- 语言：简体中文
- WiFi：默认关闭，进 网络→无线 手动开启
（IPQ6000 + ath11k，2.4G/5G 双频 WiFi6）

## 五、内置插件

### 界面 / 基础
| 包 | 作用 |
|---|---|
| luci-theme-argon + argon-config | 主题与主题设置 |
| luci-app-firewall | 防火墙（firewall4 / nftables） |
| luci-app-package-manager | 软件包管理 |

### 功能插件
| 包 | 作用 |
|---|---|
| luci-app-smartdns + smartdns | DNS 分流 |
| luci-app-nlbwmon + nlbwmon | 每设备流量统计 |
| luci-app-eqos | 单 IP 上下行限速（单位 Mbit/s） |
| luci-app-autoreboot | 定时重启 |
| luci-app-filemanager | 文件管理（ubus file RPC） |
| luci-app-arpbind | IP-MAC 绑定 |
| luci-app-ttyd + ttyd | 网页终端 |
| luci-app-upnp + miniupnpd-nftables | UPnP 端口映射（nftables 变体） |
| luci-app-qca-ppe-qos + qca-ppe-qos | PPE 硬件 QoS |
| luci-app-fullconenat-sonic + fullconenat-sonic | Fullcone NAT |
| luci-app-router-tool | 路由器工具箱 |

### 打印
| 包 | 作用 |
|---|---|
| cups | CUPS 打印服务（Raw Queue） |
| cups-client | lp / lpadmin / lpstat 命令行 |
| luci-app-cupsd | 打印 Web 界面（菜单：服务→CUPS打印服务器） |
| kmod-usb-printer | USB 打印类驱动，提供 /dev/usb/lp0 |

### 硬件加速 / 无线
| 包 | 作用 |
|---|---|
| nss-firmware + nss-firmware-ipq60xx | NSS 固件 |
| kmod-nss-wifi-drv | NSS WiFi host 驱动（nss-wifi 服务加载） |
| qca-ppe-qos | PPE 硬件 QoS（有线交换走 qca_edma / qca_ppe） |
| wpad-openssl | WPA2/WPA3 认证 |
| kmod-ath11k / -ahb + ipq-wifi-jdcloud_re-ss-01 | WiFi6 驱动与校准 |

## 六、打印接法（Brother HL-2240 这类 GDI 打印机）

HL-2240 是 GDI 机型，**固件里不需要 Brother 驱动，也不需要 ghostscript**，由电脑端渲染后发原始数据流。

1. USB 线接亚瑟的 USB 口，`dmesg | grep -i printer` 能看到 `usblp`
2. 浏览器开 `http://192.168.1.1:631`（CUPS 原生后台）或 LuCI「服务 → CUPS打印服务器」
3. 添加打印机：
   - 名称：`HL2240`
   - 设备：`/dev/usb/lp0`
   - Make/Model：**Raw → Raw Queue**
4. 电脑端装系统自带 Brother HL-2240 驱动，指向 `socket://192.168.1.1:9100` 或 ipp

## 七、已知说明

1. **Argon 依赖修补**：上游 `luci-theme-argon` 的 `LUCI_DEPENDS` 里写了 `+wget-any`，那是 `wget` 包的虚拟 PROVIDES 名，kconfig 解析不了会导致**整包被静默剔除**。本构建在编译前用 sed 把依赖改成实包 `+wget-ssl`。
2. **luci-app-cupsd 来自第三方**：上游 immortalwrt/openwrt 的 LuCI 早已不提供 cups 界面，本构建使用 sirpdboy 的 Lua 版插件（中文硬编码），因此固件内保留了 `luci-compat`。
3. **PPE 而非 NSS 全栈**：本线只带 `nss-firmware` + `kmod-nss-wifi-drv`，没有 LibWrt 那套 `qca-nss-drv/clients/ecm` 十余个包，所以体积小约 70MB。

## 八、校验建议

刷入后执行：

```sh
opkg list-installed | grep -E "luci-theme-argon|cups|nss-firmware|kmod-nss-wifi-drv|miniupnpd"
uci get luci.main.mediaurlbase        # 应为 /luci-static/argon
ls -l /dev/usb/lp0                   # 插打印机后应存在
```
