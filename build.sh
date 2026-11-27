#!/bin/bash
# 基于 VIKINGYFY/immortalwrt（分支 owrt，内核 6.18）编译 京东云亚瑟 RE-SS-01 固件
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
SRC="$ROOT/immortalwrt"
SEED="$ROOT/config/vy_yase.config"

echo "==> [1/6] 克隆源码（分支 owrt）"
if [ ! -d "$SRC/.git" ]; then
  git clone --depth 1 -b owrt https://github.com/VIKINGYFY/immortalwrt.git "$SRC"
else
  echo "    已存在，跳过"
fi
cd "$SRC"

echo "==> [2/6] 更新 feeds"
cat > feeds.conf.default <<'FEOF'
src-git packages https://github.com/immortalwrt/packages.git
src-git luci https://github.com/immortalwrt/luci.git
src-git routing https://github.com/VIKINGYFY/routing.git
src-git telephony https://github.com/VIKINGYFY/telephony.git
src-git video https://github.com/openwrt/video.git
FEOF
./scripts/feeds clean || true
./scripts/feeds update -a
./scripts/feeds install -a

echo "==> [2.5/6] 引入 luci-app-cupsd（上游 feed 无此包，用 sirpdboy 的）"
CUPSD_SRC=/tmp/cupsd-src
rm -rf "$CUPSD_SRC" package/custom/luci-app-cupsd
git clone --depth 1 https://github.com/sirpdboy/luci-app-cupsd.git "$CUPSD_SRC"
mkdir -p package/custom
cp -r "$CUPSD_SRC/luci-app-cupsd" package/custom/
# 注意：只拷 luci-app-cupsd 这一个目录，不拷 sirpdboy 自带的 cups 本体
# （那是个 PKG_NAME:=cups 的同名包，会和 immortalwrt/packages 的 utils/cups 撞名）
ls -d package/custom/luci-app-cupsd

echo "==> [2.6/6] 修两处会让包被 kconfig 静默剔除的依赖"
# Argon：+wget-any 是 wget 的 PROVIDES 虚拟名，kconfig 解析不了 → 整包消失
ARGON_MK=feeds/luci/themes/luci-theme-argon/Makefile
if [ -f "$ARGON_MK" ]; then
  echo "    argon 原: $(grep '^LUCI_DEPENDS' $ARGON_MK)"
  sed -i 's/^LUCI_DEPENDS:=+wget-any/LUCI_DEPENDS:=+wget-ssl/' "$ARGON_MK"
  echo "    argon 改: $(grep '^LUCI_DEPENDS' $ARGON_MK)"
else
  echo "!! 没找到 $ARGON_MK"
fi

# kmod-usb-printer：DEPENDS:=printer-support 没有 + 前缀，是历史遗留的无效符号
# 导致这个包永远无法被选中；改成实包 kmod-usb-core
USB_MK=package/kernel/linux/modules/usb.mk
if [ -f "$USB_MK" ]; then
  python3 - "$USB_MK" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
old, new = 'DEPENDS:=printer-support', 'DEPENDS:=+kmod-usb-core'
if old not in s:
    print("    !! usb.mk 里没找到 printer-support 依赖")
else:
    open(p, 'w').write(s.replace(old, new, 1))
    print("    usb-printer 依赖已改为 +kmod-usb-core")
PY
  grep -A3 'KernelPackage/usb-printer$' "$USB_MK" | grep DEPENDS
else
  echo "!! 没找到 $USB_MK"
fi

echo "==> [2.7/6] 注入 Argon 为默认主题（uci-defaults）"
mkdir -p files/etc/uci-defaults
cat > files/etc/uci-defaults/99-argon-default-theme <<'AEOF'
#!/bin/sh
[ -d /www/luci-static/argon ] || exit 0
uci -q set luci.main.mediaurlbase='/luci-static/argon'
uci -q commit luci
exit 0
AEOF
chmod +x files/etc/uci-defaults/99-argon-default-theme

echo "==> [3/6] 写入 seed 配置"
cp -f "$SEED" .config

echo "==> [4/6] defconfig 展开"
make defconfig

echo "==> [5/6] 校验关键项是否真的落在 .config 里"
MISS=0
for k in \
  CONFIG_TARGET_qualcommax_ipq60xx_DEVICE_jdcloud_re-ss-01=y \
  CONFIG_PACKAGE_luci-app-smartdns=y \
  CONFIG_PACKAGE_luci-app-nlbwmon=y \
  CONFIG_PACKAGE_luci-app-eqos=y \
  CONFIG_PACKAGE_luci-app-autoreboot=y \
  CONFIG_PACKAGE_luci-app-filemanager=y \
  CONFIG_PACKAGE_luci-app-arpbind=y \
  CONFIG_PACKAGE_luci-app-ttyd=y \
  CONFIG_PACKAGE_luci-app-upnp=y \
  CONFIG_PACKAGE_luci-app-qca-ppe-qos=y \
  CONFIG_PACKAGE_luci-app-fullconenat-sonic=y \
  CONFIG_PACKAGE_luci-app-router-tool=y \
  CONFIG_PACKAGE_cups=y \
  CONFIG_PACKAGE_cups-client=y \
  CONFIG_PACKAGE_luci-app-cupsd=y \
  CONFIG_PACKAGE_kmod-usb-printer=y \
  CONFIG_PACKAGE_nss-firmware=y \
  CONFIG_PACKAGE_nss-firmware-ipq60xx=y \
  CONFIG_PACKAGE_kmod-nss-wifi-drv=y \
  CONFIG_PACKAGE_miniupnpd-nftables=y \
  CONFIG_PACKAGE_luci-theme-argon=y \
  CONFIG_PACKAGE_luci-i18n-argon-config-zh-cn=y \
  CONFIG_PACKAGE_luci-app-firewall=y \
  CONFIG_PACKAGE_luci-app-package-manager=y \
  CONFIG_PACKAGE_qca-ppe-qos=y \
  CONFIG_PACKAGE_fullconenat-sonic=y \
  CONFIG_PACKAGE_wpad-openssl=y \
  CONFIG_PACKAGE_kmod-ath11k=y \
  CONFIG_PACKAGE_ipq-wifi-jdcloud_re-ss-01=y \
  CONFIG_PACKAGE_luci-i18n-smartdns-zh-cn=y \
  CONFIG_PACKAGE_luci-i18n-nlbwmon-zh-cn=y \
  CONFIG_PACKAGE_luci-i18n-eqos-zh-cn=y \
  CONFIG_PACKAGE_luci-i18n-autoreboot-zh-cn=y \
  CONFIG_PACKAGE_luci-i18n-filemanager-zh-cn=y \
  CONFIG_PACKAGE_luci-i18n-arpbind-zh-cn=y \
  CONFIG_PACKAGE_luci-i18n-ttyd-zh-cn=y \
  CONFIG_PACKAGE_luci-i18n-upnp-zh-cn=y \
  CONFIG_PACKAGE_luci-i18n-firewall-zh-cn=y \
  CONFIG_PACKAGE_luci-i18n-package-manager-zh-cn=y \
  CONFIG_PACKAGE_luci-i18n-qca-ppe-qos-zh-cn=y \
  CONFIG_PACKAGE_luci-i18n-fullconenat-sonic-zh-cn=y \
  CONFIG_PACKAGE_luci-i18n-router-tool-zh-cn=y \
  CONFIG_LUCI_LANG_zh_Hans=y ; do
  if grep -qx "$k" .config; then
    echo "    OK   $k"
  else
    echo "    MISS $k"
    MISS=$((MISS+1))
  fi
done
if [ "$MISS" -gt 0 ]; then
  echo "!! 有 $MISS 项没落到 .config —— 直接终止，不浪费 1 小时去编缺包的固件"
  exit 1
fi

echo "==> [6/6] 开始编译（-j$(nproc)）"
make -j"$(nproc)" 2>&1 | tee "$ROOT/build.log"

echo "==> 产物："
ls -lh bin/targets/qualcommax/ipq60xx/*.bin 2>/dev/null || echo "未找到 bin"
