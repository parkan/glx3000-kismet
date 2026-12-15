# device.mk -- GL-iNet GL-X3000 (Spitz AX), mediatek/filogic.
#
# This is the device-specific override for the gl-x3000-spitz branch. All
# shared work lives on main; this branch carries only this file and the
# board's README notes. See README "Device targets" on main.

OPENWRT_TARGET   := mediatek-filogic
OPENWRT_ARCH     := aarch64_cortex-a53
OPENWRT_PROFILE  := glinet_gl-x3000
# filogic has the MMC/eMMC host driver built into the kernel, so there is no
# SD kmod to add (unlike ramips kmod-mmc-mtk); eMMC + kmod-usb-storage suffice.
DEVICE_PACKAGES  :=
