#!/bin/bash
set -euxo pipefail

# 在 openwrt 源码根目录、复制 .config 之后、make defconfig 之前执行

LAN_IP="${LAN_IP:-192.168.1.1}"
ROOTFS_SIZE="${ROOTFS_SIZE:-1024}"
PRESET_CLASH_CORE="${PRESET_CLASH_CORE:-true}"

# 1. 修改默认后台管理 IP（若与默认的 192.168.1.1 不同）
if [ -f package/base-files/files/bin/config_generate ] && [ "$LAN_IP" != "192.168.1.1" ]; then
  sed -i "s/192.168.1.1/${LAN_IP}/g" package/base-files/files/bin/config_generate
fi

# 2. 修改默认主机名为 DoorNet2
if [ -f package/base-files/files/bin/config_generate ]; then
  sed -i "s/hostname='OpenWrt'/hostname='DoorNet2'/g" package/base-files/files/bin/config_generate || true
fi

# 3. 更新 RootFS 分区大小配置
if [ -f .config ]; then
  if grep -q '^CONFIG_TARGET_ROOTFS_PARTSIZE=' .config; then
    sed -i "s/^CONFIG_TARGET_ROOTFS_PARTSIZE=.*/CONFIG_TARGET_ROOTFS_PARTSIZE=${ROOTFS_SIZE}/" .config
  else
    echo "CONFIG_TARGET_ROOTFS_PARTSIZE=${ROOTFS_SIZE}" >> .config
  fi
fi

# 4. 设置 Argon 为默认 LuCI 主题
if [ -f feeds/luci/collections/luci/Makefile ]; then
  sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci/Makefile
fi

# 5. 按需预置 OpenClash Meta (mihomo) ARM64 内核（失败仅提示，不中断主编译）
if [ "$PRESET_CLASH_CORE" = "true" ]; then
  echo "正在预下载 OpenClash Meta (ARM64) 内核..."
  mkdir -p files/etc/openclash/core
  if curl -fsSL --retry 3 \
    "https://raw.githubusercontent.com/vernesong/OpenClash/core/master/meta/clash-linux-arm64.tar.gz" \
    -o /tmp/clash_meta.tar.gz; then
    tar -zxf /tmp/clash_meta.tar.gz -C /tmp
    if [ -f /tmp/clash ]; then
      mv -f /tmp/clash files/etc/openclash/core/clash_meta
      chmod +x files/etc/openclash/core/clash_meta
      echo "OpenClash Meta (ARM64) 内核预置完成。"
    else
      echo "警告：解压后未找到 clash 二进制文件，已跳过预置。"
    fi
    rm -f /tmp/clash_meta.tar.gz /tmp/clash
  else
    echo "警告：OpenClash Meta 内核下载失败，已跳过预置（刷机后可在插件内在线下载）。"
  fi
fi
