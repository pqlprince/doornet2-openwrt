#!/bin/bash
set -euxo pipefail

# ==============================================================================
# 在 openwrt (v25.12.7) 源码根目录、feeds update -a 之后、feeds install -a 之前执行
# 阶段 A：注入野火 EmbedFire DoorNet2 (RK3399) 硬件、设备树与已验证原厂 rkbin 引导
# 阶段 B：升级 Golang 27.x 并拉取 OpenClash + PassWall2 + Argon 最新适配源码
# ==============================================================================

echo "=== [阶段 A.1] 构建瑞芯微原厂已验证 rkbin 引导固件 (DDR3/LPDDR4 全兼容) ==="
RKBIN_COMMIT="a2a0b89b6c8c612dca5ed9ed8a68db8a07f68bc0"
rm -rf /tmp/rkbin
git init /tmp/rkbin
pushd /tmp/rkbin
git remote add origin https://github.com/rockchip-linux/rkbin.git
git fetch --depth=1 origin "$RKBIN_COMMIT"
git checkout FETCH_HEAD
chmod +x tools/mkimage tools/trust_merger tools/loaderimage

./tools/mkimage -n rk3399 -T rksd -d bin/rk33/rk3399_ddr_800MHz_v1.30.bin rk3399-idbloader.bin
cat bin/rk33/rk3399_miniloader_v1.30.bin >> rk3399-idbloader.bin

cat << 'EOF' > trust_doornet2.ini
[VERSION]
MAJOR=1
MINOR=0
[BL30_OPTION]
SEC=0
[BL31_OPTION]
SEC=1
PATH=bin/rk33/rk3399_bl31_v1.36.elf
ADDR=0x10000
[BL32_OPTION]
SEC=0
[BL33_OPTION]
SEC=0
[OUTPUT]
PATH=rk3399-trust.bin
EOF
./tools/trust_merger trust_doornet2.ini
test -s rk3399-idbloader.bin && test -s rk3399-trust.bin
popd

mkdir -p package/boot/uboot-rockchip/rkbin-doornet2
cp -f /tmp/rkbin/rk3399-idbloader.bin package/boot/uboot-rockchip/rkbin-doornet2/
cp -f /tmp/rkbin/rk3399-trust.bin package/boot/uboot-rockchip/rkbin-doornet2/
cp -f /tmp/rkbin/tools/loaderimage package/boot/uboot-rockchip/rkbin-doornet2/
chmod +x package/boot/uboot-rockchip/rkbin-doornet2/loaderimage
rm -rf /tmp/rkbin

echo "=== [阶段 A.2] 注入 U-Boot 2025.10 DoorNet2 板级定义 ==="
mkdir -p package/boot/uboot-rockchip/src/dts/upstream/src/arm64/rockchip
mkdir -p package/boot/uboot-rockchip/src/arch/arm/dts
mkdir -p package/boot/uboot-rockchip/src/configs

cat << 'EOF' > package/boot/uboot-rockchip/src/dts/upstream/src/arm64/rockchip/rk3399-doornet2.dts
// SPDX-License-Identifier: (GPL-2.0+ OR MIT)

/dts-v1/;
#include "rk3399-nanopi-r4s.dts"

/ {
	model = "EmbedFire DoorNet2";
	compatible = "embedfire,doornet2", "rockchip,rk3399";
};

&emmc_phy {
	status = "okay";
};

&sdhci {
	status = "okay";
};
EOF

cat << 'EOF' > package/boot/uboot-rockchip/src/arch/arm/dts/rk3399-doornet2-u-boot.dtsi
// SPDX-License-Identifier: GPL-2.0+

#include "rk3399-nanopi-r4s-u-boot.dtsi"
EOF

cat << 'EOF' > package/boot/uboot-rockchip/src/configs/doornet2-rk3399_defconfig
CONFIG_ARM=y
CONFIG_SKIP_LOWLEVEL_INIT=y
CONFIG_COUNTER_FREQUENCY=24000000
CONFIG_ARCH_ROCKCHIP=y
CONFIG_SPL_GPIO=y
CONFIG_NR_DRAM_BANKS=1
CONFIG_ENV_OFFSET=0x3F8000
CONFIG_DEFAULT_DEVICE_TREE="rockchip/rk3399-doornet2"
CONFIG_DM_RESET=y
CONFIG_ROCKCHIP_RK3399=y
CONFIG_SPL_DRIVERS_MISC=y
CONFIG_TARGET_EVB_RK3399=y
CONFIG_SYS_LOAD_ADDR=0x800800
CONFIG_DEBUG_UART_BASE=0xFF1A0000
CONFIG_DEBUG_UART_CLOCK=24000000
CONFIG_DEBUG_UART=y
CONFIG_DEFAULT_FDT_FILE="rockchip/rk3399-doornet2.dtb"
CONFIG_DISPLAY_BOARDINFO_LATE=y
CONFIG_SPL_MAX_SIZE=0x40000
# CONFIG_SPL_RAW_IMAGE_SUPPORT is not set
CONFIG_SPL_I2C=y
CONFIG_SPL_POWER=y
CONFIG_SPL_ATF_NO_PLATFORM_PARAM=y
CONFIG_TPL=y
CONFIG_CMD_BOOTZ=y
CONFIG_CMD_GPT=y
CONFIG_CMD_MMC=y
CONFIG_CMD_USB=y
# CONFIG_CMD_SETEXPR is not set
CONFIG_CMD_TIME=y
CONFIG_SPL_OF_CONTROL=y
CONFIG_OF_SPL_REMOVE_PROPS="clock-names interrupt-parent assigned-clocks assigned-clock-rates assigned-clock-parents"
CONFIG_ENV_IS_IN_MMC=y
CONFIG_ENV_RELOC_GD_ENV_ADDR=y
CONFIG_ROCKCHIP_GPIO=y
CONFIG_SYS_I2C_ROCKCHIP=y
CONFIG_SPL_ROCKCHIP_IODOMAIN=y
CONFIG_MMC_DW=y
CONFIG_MMC_DW_ROCKCHIP=y
CONFIG_MMC_SDHCI=y
CONFIG_MMC_SDHCI_SDMA=y
CONFIG_MMC_SDHCI_ROCKCHIP=y
CONFIG_PHY_REALTEK=y
CONFIG_DM_ETH_PHY=y
CONFIG_ETH_DESIGNWARE=y
CONFIG_GMAC_ROCKCHIP=y
CONFIG_PHY_ROCKCHIP_INNO_USB2=y
CONFIG_PHY_ROCKCHIP_TYPEC=y
CONFIG_PMIC_RK8XX=y
CONFIG_SPL_PMIC_RK8XX=y
CONFIG_SPL_DM_REGULATOR=y
CONFIG_SPL_DM_REGULATOR_FIXED=y
CONFIG_REGULATOR_RK8XX=y
CONFIG_SPL_REGULATOR_RK8XX=y
CONFIG_PWM_ROCKCHIP=y
CONFIG_RAM_ROCKCHIP_LPDDR4=y
CONFIG_BAUDRATE=1500000
CONFIG_DEBUG_UART_SHIFT=2
CONFIG_SYS_NS16550_MEM32=y
CONFIG_SYSINFO=y
CONFIG_SYSINFO_SMBIOS=y
CONFIG_SYSRESET=y
CONFIG_USB=y
CONFIG_USB_XHCI_HCD=y
CONFIG_USB_EHCI_HCD=y
CONFIG_USB_EHCI_GENERIC=y
CONFIG_USB_DWC3=y
CONFIG_USB_DWC3_GENERIC=y
CONFIG_USB_KEYBOARD=y
CONFIG_USB_HOST_ETHER=y
CONFIG_USB_ETHER_ASIX=y
CONFIG_USB_ETHER_ASIX88179=y
CONFIG_USB_ETHER_MCS7830=y
CONFIG_USB_ETHER_RTL8152=y
CONFIG_USB_ETHER_SMSC95XX=y
CONFIG_VIDEO=y
CONFIG_DISPLAY=y
CONFIG_VIDEO_ROCKCHIP=y
CONFIG_DISPLAY_ROCKCHIP_HDMI=y
CONFIG_ERRNO_STR=y
EOF

echo "=== [阶段 A.3] 注入 Linux 6.12 DoorNet2 内核设备树 (eMMC + MDIO@0 RTL8211F + PCIe) ==="
mkdir -p target/linux/rockchip/files/arch/arm64/boot/dts/rockchip
cat << 'EOF' > target/linux/rockchip/files/arch/arm64/boot/dts/rockchip/rk3399-doornet2.dts
// SPDX-License-Identifier: (GPL-2.0+ OR MIT)

/dts-v1/;
#include "rk3399-nanopi-r4s.dts"

/ {
	model = "EmbedFire DoorNet2";
	compatible = "embedfire,doornet2", "rockchip,rk3399";
};

&emmc_phy {
	status = "okay";
};

&gmac {
	pinctrl-0 = <&rgmii_pins>, <&phy_rstb>;
	phy-handle = <&eth_phy0>;
	tx_delay = <0x28>;
	rx_delay = <0x34>;

	mdio {
		/delete-node/ ethernet-phy@1;

		eth_phy0: ethernet-phy@0 {
			compatible = "ethernet-phy-ieee802.3-c22";
			reg = <0>;
			reset-assert-us = <100000>;
			reset-deassert-us = <50000>;
			reset-gpios = <&gpio3 RK_PB7 GPIO_ACTIVE_LOW>;
		};
	};
};

&sdhci {
	status = "okay";
};
EOF

echo "=== [阶段 A.4] 修改 Rockchip 构建脚本与板级网络/LED/多核中断配置 ==="
python3 - << 'PY'
from pathlib import Path

# 1. package/boot/uboot-rockchip/Makefile
ub_mk = Path("package/boot/uboot-rockchip/Makefile")
txt = ub_mk.read_text(encoding="utf-8")
if "U-Boot/doornet2-rk3399" not in txt:
    anchor1 = "define U-Boot/nanopi-r4s-rk3399\n"
    assert anchor1 in txt, "Anchor U-Boot/nanopi-r4s-rk3399 not found"
    doornet_def = (
        "define U-Boot/doornet2-rk3399\n"
        "  $(U-Boot/rk3399/Default)\n"
        "  NAME:=EmbedFire DoorNet2\n"
        "  BUILD_DEVICES:= \\\n"
        "    embedfire_doornet2\n"
        "endef\n\n"
    )
    txt = txt.replace(anchor1, doornet_def + anchor1, 1)

    anchor2 = "  nanopi-r4s-rk3399 \\\n"
    assert anchor2 in txt, "Anchor nanopi-r4s-rk3399 in UBOOT_TARGETS not found"
    txt = txt.replace(anchor2, "  doornet2-rk3399 \\\n" + anchor2, 1)

    anchor3 = "\t$(CP) $(PKG_BUILD_DIR)/u-boot-rockchip.bin $(STAGING_DIR_IMAGE)/$(BUILD_VARIANT)-u-boot-rockchip.bin\n"
    assert anchor3 in txt, "Anchor u-boot-rockchip.bin in Build/InstallDev not found"
    extra_install = (
        "ifeq ($(BUILD_VARIANT),doornet2-rk3399)\n"
        "\t$(CURDIR)/rkbin-doornet2/loaderimage --pack --uboot $(PKG_BUILD_DIR)/u-boot-dtb.bin $(STAGING_DIR_IMAGE)/doornet2-rk3399-uboot.img 0x200000\n"
        "\t$(CP) $(CURDIR)/rkbin-doornet2/rk3399-idbloader.bin $(STAGING_DIR_IMAGE)/rk3399-idbloader.bin\n"
        "\t$(CP) $(CURDIR)/rkbin-doornet2/rk3399-trust.bin $(STAGING_DIR_IMAGE)/rk3399-trust.bin\n"
        "endif\n"
    )
    txt = txt.replace(anchor3, anchor3 + extra_install, 1)
    ub_mk.write_text(txt, encoding="utf-8")

# 2. target/linux/rockchip/image/Makefile
img_mk = Path("target/linux/rockchip/image/Makefile")
txt = img_mk.read_text(encoding="utf-8")
if "Build/rockchip-miniloader" not in txt:
    anchor = "### Devices ###\n"
    assert anchor in txt, "Anchor ### Devices ### not found in image/Makefile"
    miniloader_def = (
        "define Build/rockchip-miniloader\n"
        "\tPADDING=1 $(SCRIPT_DIR)/gen_image_generic.sh \\\n"
        "\t\t$@ \\\n"
        "\t\t$(CONFIG_TARGET_KERNEL_PARTSIZE) $@.boot \\\n"
        "\t\t$(CONFIG_TARGET_ROOTFS_PARTSIZE) $(IMAGE_ROOTFS) \\\n"
        "\t\t32768\n"
        "\tdd if=\"$(STAGING_DIR_IMAGE)\"/rk3399-idbloader.bin of=\"$@\" seek=64 conv=notrunc\n"
        "\tdd if=\"$(STAGING_DIR_IMAGE)\"/doornet2-rk3399-uboot.img of=\"$@\" seek=16384 conv=notrunc\n"
        "\tdd if=\"$(STAGING_DIR_IMAGE)\"/rk3399-trust.bin of=\"$@\" seek=24576 conv=notrunc\n"
        "endef\n\n"
    )
    txt = txt.replace(anchor, miniloader_def + anchor, 1)
    img_mk.write_text(txt, encoding="utf-8")

# 3. target/linux/rockchip/image/armv8.mk
armv8_mk = Path("target/linux/rockchip/image/armv8.mk")
txt = armv8_mk.read_text(encoding="utf-8")
if "Device/embedfire_doornet2" not in txt:
    device_def = (
        "\ndefine Device/embedfire_doornet2\n"
        "  $(Device/rk3399)\n"
        "  DEVICE_VENDOR := EmbedFire\n"
        "  DEVICE_MODEL := DoorNet2\n"
        "  UBOOT_DEVICE_NAME := doornet2-rk3399\n"
        "  IMAGE/sysupgrade.img.gz := boot-common | boot-script | rockchip-miniloader | gzip | append-metadata\n"
        "  DEVICE_PACKAGES := kmod-r8169 r8169-firmware kmod-phy-realtek\n"
        "endef\n"
        "TARGET_DEVICES += embedfire_doornet2\n"
    )
    armv8_mk.write_text(txt.rstrip() + "\n" + device_def, encoding="utf-8")

# 4. target/linux/rockchip/armv8/base-files/etc/board.d/02_network
net_sh = Path("target/linux/rockchip/armv8/base-files/etc/board.d/02_network")
txt = net_sh.read_text(encoding="utf-8")
if "embedfire,doornet2" not in txt:
    iface_anchor = "\tfriendlyarm,nanopi-r4s|\\\n"
    assert iface_anchor in txt, "Anchor friendlyarm,nanopi-r4s in 02_network not found"
    txt = txt.replace(iface_anchor, "\tembedfire,doornet2|\\\n" + iface_anchor, 1)

    mac_anchor = "rockchip_setup_macs()\n{\n\tlocal board=\"$1\"\n\tlocal lan_mac=\"\"\n\tlocal wan_mac=\"\"\n\tlocal label_mac=\"\"\n\n\tcase \"$board\" in\n"
    assert mac_anchor in txt, "Anchor rockchip_setup_macs case in 02_network not found"
    mac_case = (
        "\tembedfire,doornet2)\n"
        "\t\tif [ -b /dev/mmcblk2 ]; then\n"
        "\t\t\twan_mac=$(macaddr_generate_from_mmc_cid mmcblk2)\n"
        "\t\tfi\n"
        "\t\tif [ -z \"$wan_mac\" ]; then\n"
        "\t\t\tfor mmc in mmcblk0 mmcblk1 mmcblk2; do\n"
        "\t\t\t\tif [ -b \"/dev/${mmc}boot0\" ]; then\n"
        "\t\t\t\t\twan_mac=$(macaddr_generate_from_mmc_cid \"$mmc\")\n"
        "\t\t\t\t\tbreak\n"
        "\t\t\t\tfi\n"
        "\t\t\tdone\n"
        "\t\tfi\n"
        "\t\t[ -z \"$wan_mac\" ] && wan_mac=$(macaddr_generate_from_mmc_cid mmcblk*)\n"
        "\t\tlan_mac=$(macaddr_add \"$wan_mac\" 1)\n"
        "\t\t;;\n"
    )
    txt = txt.replace(mac_anchor, mac_anchor + mac_case, 1)
    net_sh.write_text(txt, encoding="utf-8")

# 5. 01_leds & 40-net-smp-affinity
for rel in [
    "target/linux/rockchip/armv8/base-files/etc/board.d/01_leds",
    "target/linux/rockchip/armv8/base-files/etc/hotplug.d/net/40-net-smp-affinity",
]:
    p = Path(rel)
    t = p.read_text(encoding="utf-8")
    if "embedfire,doornet2" not in t:
        anc = "friendlyarm,nanopi-r4s|\\\n"
        assert anc in t, f"Anchor friendlyarm,nanopi-r4s not found in {rel}"
        t = t.replace(anc, "embedfire,doornet2|\\\n" + anc, 1)
        p.write_text(t, encoding="utf-8")

print("DoorNet2 OpenWrt v25.12.7 hardware integration applied & verified successfully.")
PY

echo "=== [阶段 B.1] 升级 Golang 至 27.x (满足新版 xray-core v26.11+ go 1.27 要求) ==="
rm -rf feeds/packages/lang/golang
git clone --depth=1 https://github.com/sbwml/packages_lang_golang -b 27.x feeds/packages/lang/golang

echo "=== [阶段 B.2] 清理 feeds 中重名旧包，避免优先级覆盖冲突 ==="
for pkg in xray-core xray-plugin v2ray-core v2ray-geodata v2ray-plugin sing-box chinadns-ng \
           dns2socks dns2tcp hysteria ipt2socks microsocks naiveproxy redsocks2 \
           shadowsocks-rust shadowsocksr-libev simple-obfs tcping trojan-plus tuic-client \
           v2dat geoview; do
  rm -rf "feeds/packages/net/${pkg}"
done

rm -rf feeds/luci/themes/luci-theme-argon
rm -rf feeds/luci/applications/luci-app-argon-config
rm -rf feeds/luci/applications/luci-app-passwall2
rm -rf feeds/luci/applications/luci-app-openclash

echo "=== [阶段 B.3] 拉取最新 OpenClash + PassWall2 + Argon 主题 (适配 OpenWrt 25.12 apk & fw4) ==="
mkdir -p package/community
pushd package/community

# PassWall2 官方最新组织仓库
git clone --depth=1 https://github.com/Openwrt-Passwall/openwrt-passwall-packages
git clone --depth=1 https://github.com/Openwrt-Passwall/openwrt-passwall2

# OpenClash（提取 luci-app-openclash 并补全 luci-base/host 构建依赖，防止并行编译缺少 po2lmo）
git clone --depth=1 https://github.com/vernesong/OpenClash openclash-repo
mv openclash-repo/luci-app-openclash ./luci-app-openclash
rm -rf openclash-repo
sed -i '/^PKG_BUILD_DIR:=/a PKG_BUILD_DEPENDS:=luci-base/host' luci-app-openclash/Makefile
grep -q 'PKG_BUILD_DEPENDS:=luci-base/host' luci-app-openclash/Makefile

# Argon 主题最新版 (master 分支 v3.2+，原生支持 OpenWrt 25.12 JS LuCI 与 apk，自带主题设置)
git clone --depth=1 https://github.com/jerrykuku/luci-theme-argon

popd
