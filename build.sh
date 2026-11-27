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
  CONFIG_PACKAGE_miniupnpd-nftables=y ; do
  if grep -qx "$k" .config; then
    echo "    OK   $k"
  else
    echo "    MISS $k"
    MISS=$((MISS+1))
  fi
done
if [ "$MISS" -gt 0 ]; then
  echo "!! 有 $MISS 项没落到 .config，继续编译会缺插件"
fi

echo "==> [6/6] 开始编译（-j$(nproc)）"
make -j"$(nproc)" 2>&1 | tee "$ROOT/build.log"

echo "==> 产物："
ls -lh bin/targets/qualcommax/ipq60xx/*.bin 2>/dev/null || echo "未找到 bin"
