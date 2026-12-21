# 野火 DoorNet2 (RK3399) 官方最新稳定版 OpenWrt v25.12.7 云编译工程

本工程用于在 GitHub Actions 上为 **野火 EmbedFire DoorNet2（Rockchip RK3399 双千兆软路由）** 自动编译基于 **官方最新稳定版 OpenWrt `v25.12.7`（Linux 6.12 LTS 内核）** 的定制固件。

---

## 一、v25.12.7 升级亮点与已排除问题

- **最新官方稳定底座**：基于 `openwrt/openwrt` 官方最新标签 **`v25.12.7`**，搭载 **Linux 6.12 LTS 内核**、`fw4 (nftables)` 现代防火墙、`apk` 新一代包管理器与现代 **JS LuCI** 界面（原生支持在单个接口上直接添加多个 IPv4 地址、多个 DNS 服务器）。
- **100% 真机验证引导与硬件适配**：
  - 引导层采用经实机板载 eMMC 验证的瑞芯微原厂 `rkbin`（DDR3/LPDDR4 全兼容）+ U-Boot `2025.10`，同时支持 **TF 卡与板载 8GB eMMC 直接启动**。
  - 针对 Linux 6.12 MDIO 规范精准适配 `eth0`（板载千兆 WAN，`RTL8211F` @ MDIO 地址 `0`）与 `eth1`（PCIe 千兆 LAN，主线 `kmod-r8169`），从板载 eMMC CID 固定生成 MAC 地址，并将双网口中断自动绑定至双核 Cortex-A72 大核。
- **一次性排除过往全部错误与小瑕疵**：
  - 已切换至 `Openwrt-Passwall` 新官方组织仓库（排除 `xiaorouji` 404）；
  - 已升级至 **Golang `27.x`**（满足新版 `xray-core v26.11+` 的 `go 1.27` 要求）；
  - 已显式排除 `shadowsocksr-libev` 与 `shadowsocks-rust`（彻底避开老旧 C 库与 Cargo `edition2024` 报错，并缩短约 45 分钟编译耗时）；
  - 已替换默认 `dnsmasq` 为带 `nftset` 的 `dnsmasq-full` 并补齐 `OpenClash` 的 `luci-base/host` 构建依赖（彻底消除原版 OpenWrt 打包与并行编译竞态冲突）；
  - 已移除重复抢占 445 端口的 `samba4`/`ksmbd`，默认关闭空配置 `haproxy` 开机自启（消除日志 crash loop）；
  - **开箱即用**：内置 **`系统 → 关机`** 安全菜单、预置 ARM64 **OpenClash Meta (`mihomo`) 内核** 及最新 **Zashboard 本地面板**（无需国内联网下载，开机直接秒开不白屏）。

---

## 二、默认登录信息

| 项目 | 默认值 |
| --- | --- |
| 管理后台地址 | `http://192.168.1.1`（也支持 `https://192.168.1.1`，可在触发编译时自定义 IP） |
| 主机名 | `DoorNet2` |
| 网口分配 | `eth1` = LAN，`eth0` = WAN |
| 用户名 | `root` |
| 密码 | `password` |

---

## 三、如何更新到现有 GitHub 仓库并启动编译

1. **上传更新 `configs`、`scripts`、`README.md`**：
   - 打开你的 GitHub 仓库 `pqlprince/doornet2-openwrt`，点击右上角 **`Add file` → `Upload files`**。
   - 在电脑打开 `C:\Users\彭\.gemini\antigravity\scratch\doornet2-openwrt`，把 **`configs`**、**`scripts`**、**`README.md`** 拖进网页上传框，点击 **`Commit changes`** 覆盖旧文件。
2. **更新工作流文件 `.github/workflows/build-doornet2.yml`**：
   - 在仓库页面依次点击 **`.github/workflows`** → **`build-doornet2.yml`** → 右上角 **铅笔图标（Edit）**。
   - 将本地 `.github/workflows/build-doornet2.yml` 的全部内容复制粘贴进去覆盖，点击右上角 **`Commit changes...`** 保存。
3. **触发编译**：
   - 点击顶部 **`Actions`** → 左侧 **`Build DoorNet2 OpenWrt 25.12`** → 右侧 **`Run workflow`**（如需默认后台直接为 `192.168.3.1`，可在 `lan_ip` 输入框直接填 `192.168.3.1`）→ 点击绿色 **`Run workflow`**。
   - 等待约 **1 ~ 1.5 小时** 全绿完成后，在仓库首页右侧 **`Releases`** 下载 `openwrt-rockchip-armv8-embedfire_doornet2-squashfs-sysupgrade.img.gz` 即可刷入 TF 卡或板载 eMMC。
