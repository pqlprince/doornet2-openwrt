# 野火 DoorNet2 (RK3399) OpenWrt 云编译工程

本仓库用于在 GitHub Actions 上为 **野火 EmbedFire DoorNet2（Rockchip RK3399 双千兆软路由）** 自动编译定制版 OpenWrt 固件，无需本地搭建 Linux 编译环境。

---

## 一、固件特性一览

- **适配机型**：野火 EmbedFire DoorNet2（`embedfire_doornet2` / RK3399）
- **上游源码**：`DHDAXCW/lede-rockchip`（`stable` 分支，**Linux 6.6 LTS 内核**）
- **网卡驱动**：原生千兆 + PCIe Realtek `kmod-r8168`（已禁用冲突的 `kmod-r8169`），附带 `kmod-usb-net-rtl8152` USB 网卡驱动
- **界面与主题**：简体中文 LuCI、默认 **Argon** 主题及配置插件、**iStore** 应用商店
- **基础实用套件**：
  - 自动挂载 (`automount`)、Samba4 共享 (`autosamba` / `luci-app-samba4`)
  - 磁盘管理 (`luci-app-diskman`)、文件传输 (`luci-app-filetransfer`)
  - 动态域名 (`luci-app-ddns`)、UPnP (`luci-app-upnp`)、ZeroTier 内网穿透 (`luci-app-zerotier`)
  - TTYD 网页终端、释放内存、定时重启、网络唤醒 (WoL)、流量监控 (`nlbwmon`)
  - TurboACC 网络加速、CPU 频率调节 (`cpufreq`)
- **代理与分流插件**：
  - **OpenClash**（默认支持预置 ARM64 Meta / `mihomo` 内核）
  - **PassWall2**（含 Haproxy / Hysteria / Shadowsocks-Libev / Shadowsocks-Rust / SSR / Simple-Obfs / Sing-Box / V2ray-Plugin）
  - **SSR-Plus**（含 ChinaDNS-NG / Hysteria / IPT2Socks / SSR / Simple-Obfs / Sing-Box / Trojan / Xray）
- **构建产物**：同时生成 `squashfs` 和 `ext4` 两种 `.img.gz` 镜像、完整 `doornet2-build.config` 快照及 `sha256sums.txt` 校验文件。

---

## 二、默认登录信息

| 项目 | 默认值 |
| --- | --- |
| 管理后台地址 | `http://192.168.1.1`（可在触发编译时修改） |
| 主机名 | `DoorNet2` |
| 用户名 | `root` |
| 密码 | `password` |

---

## 三、零基础 GitHub 网页上传与云编译步骤

### 第一步：新建 GitHub 公开仓库
1. 登录 [GitHub](https://github.com/)，点击右上角 **`+`** -> **`New repository`**。
2. 填写仓库名称（例如 `doornet2-openwrt`），选择 **`Public`（公开仓库）**（公开仓库可免费无限制使用 GitHub Actions 编译时长）。
3. 其他保持默认，点击 **`Create repository`**。

### 第二步：上传本工程全部文件
1. 在新建的空仓库页面，点击页面中间的 **`uploading an existing file`** 链接。
2. 在 Windows 文件资源管理器中打开本目录：`C:\Users\彭\.gemini\antigravity\scratch\doornet2-openwrt`。
3. **重要**：在资源管理器顶部菜单点击 **查看 -> 显示 -> 隐藏的项目**（Win10 为“查看 -> 勾选隐藏的项目”），确保能看到 **`.github`** 文件夹和 **`.gitattributes`** 文件。
4. 全选所有内容（`.github`、`configs`、`scripts`、`.gitattributes`、`README.md`）并拖拽到 GitHub 网页上传框中。
5. 等待文件上传完成后，点击底部的 **`Commit changes`** 保存。

> **备用小贴士**：如果在网页拖拽上传时漏掉了 `.github` 文件夹，只需点击仓库顶部的 **`Actions`** -> **`set up a workflow yourself`**，将文件名改为 `build-doornet2.yml`，然后把本地 `.github/workflows/build-doornet2.yml` 的全部内容复制粘贴进去并点击 **`Commit changes`** 即可。

### 第三步：启动云端编译
1. 点击仓库顶部的 **`Actions`** 标签页。
2. 在左侧列表点击 **`Build DoorNet2 OpenWrt`**。
3. 点击右侧的 **`Run workflow`** 下拉按钮，按需调整参数（也可直接保持默认）：
   - `lan_ip`：后台管理 IP（默认 `192.168.1.1`）
   - `rootfs_size`：根分区大小 MB（默认 `1024`）
   - `preset_openclash_core`：是否预置 OpenClash Meta 内核（默认勾选）
   - `publish_release`：是否自动发布到 Releases（默认勾选）
4. 点击绿色 **`Run workflow`** 按钮，等待约 **1.5 ~ 2.5 小时** 编译完成。

### 第四步：下载固件
编译成功后（状态变为绿色对勾）：
- **推荐方式**：回到仓库首页，在右侧 **`Releases`** 区域点击最新版本即可下载所有 `.img.gz` 固件和校验文件。
- **备用方式**：点进该次 Actions 运行记录，在页面最底部 **`Artifacts`** 区域下载打包好的固件。

---

## 四、固件文件说明与刷机指南

### 镜像选择
- **`openwrt-rockchip-armv8-embedfire_doornet2-squashfs-sysupgrade.img.gz`（推荐）**
  - 支持在后台执行“恢复出厂设置”和保留配置的在线升级，稳定不易损坏文件系统。
- **`openwrt-rockchip-armv8-embedfire_doornet2-ext4-sysupgrade.img.gz`**
  - 根分区为标准 ext4 格式，适合需要自行用分区工具扩容占满整张 MicroSD (TF) 卡空间的高级用户。

### 写入 MicroSD (TF) 卡启动
1. 准备一张容量 ≥ 4GB 的 MicroSD (TF) 卡并插入读卡器。
2. 使用以下任一工具烧录：
   - **BalenaEtcher（推荐）**：直接选择 `.img.gz` 压缩镜像文件，无需手动解压，选择目标 TF 卡后点击 `Flash!`。
   - **Rufus**：先将 `.img.gz` 解压为 `.img` 文件，再选择目标 TF 卡和 `.img` 写入。
3. 写入完成后，将 TF 卡插入 DoorNet2 卡槽，接好网线与电源上电即可启动。
4. 启动约 1 分钟后，电脑浏览器访问 `http://192.168.1.1`，使用账号 `root`、密码 `password` 登录。

### 刷入板载 eMMC（可选）
- **方法 A（系统内写入）**：先用 TF 卡启动 DoorNet2 并进入 SSH 或后台 TTYD 终端，将固件上传至 `/tmp` 后使用 `gzip -dc <固件名>.img.gz | dd of=/dev/mmcblkX bs=4M status=progress && sync` 写入板载 eMMC（操作前务必用 `lsblk` 确认 eMMC 设备名，避免误覆盖正在运行的 TF 卡！）。
- **方法 B（线刷工具）**：使用野火官方提供的瑞芯微 **`RKDevTool`**，按住设备上的 Maskrom/Loader 键连接电脑 USB 烧录解压后的 `.img` 镜像。

---

## 五、如何自定义增删插件

只需在 GitHub 网页上直接编辑 [`configs/doornet2.config`](configs/doornet2.config)：
- **启用插件**：添加 `CONFIG_PACKAGE_插件包名=y`（例如 `CONFIG_PACKAGE_luci-app-dockerman=y`）
- **禁用插件**：改为 `# CONFIG_PACKAGE_插件包名 is not set`
- 保存提交后，重新在 **`Actions`** -> **`Run workflow`** 中触发编译即可。
