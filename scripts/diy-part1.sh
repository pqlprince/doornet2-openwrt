#!/bin/bash
set -euxo pipefail

# 在 openwrt 源码根目录、./scripts/feeds update -a 之后、./scripts/feeds install -a 之前执行

# 1. 升级 Golang 至 25.x，确保新版 xray-core / sing-box 等 Go 组件正常编译
rm -rf feeds/packages/lang/golang
git clone --depth=1 https://github.com/sbwml/packages_lang_golang -b 27.x feeds/packages/lang/golang

# 2. 修复 Rust 在 GitHub Actions 上下载 CI LLVM 报 404 的问题
if [ -f feeds/packages/lang/rust/Makefile ]; then
  sed -i 's/--set=llvm\.download-ci-llvm=true/--set=llvm.download-ci-llvm=false/g' feeds/packages/lang/rust/Makefile
fi

# 3. 移除 feeds 中与第三方代理仓库重名的旧包目录，避免版本冲突
for pkg in xray-core xray-plugin v2ray-core v2ray-geodata v2ray-plugin sing-box chinadns-ng \
           dns2socks dns2tcp hysteria ipt2socks microsocks naiveproxy redsocks2 \
           shadowsocks-rust shadowsocksr-libev simple-obfs tcping trojan-plus tuic-client \
           v2dat; do
  rm -rf "feeds/packages/net/${pkg}"
done

for app in luci-app-passwall luci-app-passwall2 luci-app-ssr-plus luci-app-openclash luci-app-argon-config; do
  rm -rf "feeds/luci/applications/${app}"
done

# 4. 拉取选定的第三方插件源码到 package/community
mkdir -p package/community
pushd package/community

# SSR-Plus
git clone --depth=1 https://github.com/fw876/helloworld

# PassWall2 / SSR-Plus 依赖的最新核心组件与 PassWall2 LuCI 界面
git clone --depth=1 https://github.com/Openwrt-Passwall/openwrt-passwall-packages
git clone --depth=1 https://github.com/Openwrt-Passwall/openwrt-passwall2

# OpenClash（仅提取 luci-app-openclash 子目录）
git clone --depth=1 https://github.com/vernesong/OpenClash openclash-repo
mv openclash-repo/luci-app-openclash ./luci-app-openclash
rm -rf openclash-repo

# Argon 主题配置插件（18.06 分支适配 DHDAXCW/luci 的 Lua LuCI 架构）
git clone --depth=1 -b 18.06 https://github.com/jerrykuku/luci-app-argon-config

popd
