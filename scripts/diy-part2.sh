#!/bin/bash
set -euxo pipefail

# ==============================================================================
# 在 openwrt (v25.12.7) 源码根目录、复制 .config 之后、make defconfig 之前执行
# ==============================================================================

LAN_IP="${LAN_IP:-192.168.1.1}"
ROOTFS_SIZE="${ROOTFS_SIZE:-1024}"
PRESET_CLASH_CORE="${PRESET_CLASH_CORE:-true}"

# 1. 修改默认后台管理 IP（若与 192.168.1.1 不同）及主机名、默认时区
if [ -f package/base-files/files/bin/config_generate ]; then
  if [ "$LAN_IP" != "192.168.1.1" ]; then
    sed -i "s/192.168.1.1/${LAN_IP}/g" package/base-files/files/bin/config_generate
  fi
  sed -i "s/hostname='OpenWrt'/hostname='DoorNet2'/g" package/base-files/files/bin/config_generate || true
  sed -i "s/timezone='UTC'/timezone='CST-8'/g" package/base-files/files/bin/config_generate || true
fi

# 2. 更新 RootFS 分区大小配置
if [ -f .config ]; then
  if grep -q '^CONFIG_TARGET_ROOTFS_PARTSIZE=' .config; then
    sed -i "s/^CONFIG_TARGET_ROOTFS_PARTSIZE=.*/CONFIG_TARGET_ROOTFS_PARTSIZE=${ROOTFS_SIZE}/" .config
  else
    echo "CONFIG_TARGET_ROOTFS_PARTSIZE=${ROOTFS_SIZE}" >> .config
  fi
fi

# 3. 写入首次启动初始化脚本（默认密码 password、简体中文、Argon 主题、国内 NTP、关闭系统空配置 haproxy 自启）
mkdir -p files/etc/uci-defaults
cat << 'EOF' > files/etc/uci-defaults/99-doornet2-defaults
#!/bin/sh

# 设置默认 root 密码为 password（若尚未设置密码）
if grep -q '^root::' /etc/shadow || grep -q '^root:!:' /etc/shadow; then
  sed -i 's|^root:[^:]*:|root:$1$V4UetPzk$CYXluq4wUazHjmCDBCqXF.:|' /etc/shadow
fi

# 设置主机名、上海时区与国内高可用 NTP 服务器
uci -q batch << 'EOT'
set system.@system[0].hostname='DoorNet2'
set system.@system[0].timezone='CST-8'
set system.@system[0].zonename='Asia/Shanghai'
delete system.ntp.server
add_list system.ntp.server='ntp.aliyun.com'
add_list system.ntp.server='ntp.tencent.com'
add_list system.ntp.server='ntp.ntsc.ac.cn'
add_list system.ntp.server='time.apple.com'
commit system
EOT

# 设置 LuCI 默认语言为简体中文、默认主题为 Argon
if uci -q get luci.main >/dev/null 2>&1; then
  uci -q set luci.main.lang='zh_cn'
  if [ -d /www/luci-static/argon ]; then
    uci -q set luci.main.mediaurlbase='/luci-static/argon'
  fi
  uci -q commit luci
fi

# 禁用系统自带空配置 haproxy 开机自启（消除 crash loop 报错，PassWall2 启用负载均衡时会自行按需拉起）
if [ -x /etc/init.d/haproxy ]; then
  /etc/init.d/haproxy disable >/dev/null 2>&1 || true
  /etc/init.d/haproxy stop >/dev/null 2>&1 || true
fi

exit 0
EOF
chmod 0755 files/etc/uci-defaults/99-doornet2-defaults

# 4. 内置「系统 → 关机」安全关机菜单（带二次确认弹窗 + sync 落盘保护板载 eMMC）
mkdir -p files/usr/lib/lua/luci/controller files/usr/lib/lua/luci/view
cat << 'EOF' > files/usr/lib/lua/luci/controller/poweroff.lua
module("luci.controller.poweroff", package.seeall)

function index()
    entry({"admin", "system", "poweroff"}, template("poweroff"), _("关机"), 92)
    entry({"admin", "system", "poweroff", "do"}, call("action_poweroff"))
end

function action_poweroff()
    luci.http.prepare_content("application/json")
    luci.http.write_json({ status = "ok" })
    luci.sys.call("(sleep 1; sync; poweroff) >/dev/null 2>&1 &")
end
EOF

cat << 'EOF' > files/usr/lib/lua/luci/view/poweroff.htm
<%+header%>
<h2 name="content">关机</h2>
<p>点击下方按钮将安全同步数据并关闭 DoorNet2 电源（关机后需重新插拔电源才能再次开机）。</p>
<div class="cbi-page-actions">
    <input class="cbi-button cbi-button-reset" type="button" value="执行关机" onclick="do_poweroff()" />
</div>
<p id="poweroff-msg" style="margin-top:12px;font-weight:bold;"></p>
<script type="text/javascript">
function do_poweroff() {
    if (!confirm("确定要立即关闭路由器电源吗？关机后必须手动重新插拔电源才能开机！")) {
        return;
    }
    document.getElementById("poweroff-msg").innerText = "正在安全同步数据并关机，请等待约 10 秒后再拔电源...";
    fetch('<%=luci.dispatcher.build_url("admin", "system", "poweroff", "do")%>', { credentials: 'same-origin' }).catch(function() {});
}
</script>
<%+footer%>
EOF

# 5. 按需预置 OpenClash Meta (mihomo) ARM64 内核与最新 Zashboard 本地面板（免国内联网下载，开机直接秒开）
if [ "$PRESET_CLASH_CORE" = "true" ]; then
  echo "正在预下载 OpenClash Meta (ARM64) 内核..."
  mkdir -p files/etc/openclash/core
  if curl -fsSL --retry 3 \
    "https://raw.githubusercontent.com/vernesong/OpenClash/core/master/meta/clash-linux-arm64.tar.gz" \
    -o /tmp/clash_meta.tar.gz; then
    tar -zxf /tmp/clash_meta.tar.gz -C /tmp
    if [ -f /tmp/clash ]; then
      mv -f /tmp/clash files/etc/openclash/core/clash_meta
      chmod 0755 files/etc/openclash/core/clash_meta
      echo "OpenClash Meta (ARM64) 内核预置成功。"
    fi
    rm -f /tmp/clash_meta.tar.gz /tmp/clash
  else
    echo "警告：OpenClash Meta 内核下载失败，已跳过预置。"
  fi

  echo "正在预下载最新 Zashboard 本地控制面板..."
  mkdir -p /tmp/zash_extract files/usr/share/openclash/ui/zashboard
  if curl -fsSL --retry 3 \
    "https://github.com/Zephyruso/zashboard/releases/latest/download/dist.zip" \
    -o /tmp/zashboard.zip; then
    unzip -q -o /tmp/zashboard.zip -d /tmp/zash_extract
    if [ -f /tmp/zash_extract/dist/index.html ]; then
      cp -rf /tmp/zash_extract/dist/* files/usr/share/openclash/ui/zashboard/
      echo "Zashboard 面板预置成功 (dist/*)。"
    elif [ -f /tmp/zash_extract/index.html ]; then
      cp -rf /tmp/zash_extract/* files/usr/share/openclash/ui/zashboard/
      echo "Zashboard 面板预置成功。"
    fi
    rm -rf /tmp/zashboard.zip /tmp/zash_extract
  else
    echo "警告：Zashboard 面板下载失败，已跳过预置。"
  fi
fi
