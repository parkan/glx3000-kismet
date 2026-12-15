# device.mk -- GL-iNet GL-MT1300 (Beryl), ramips/mt7621.
#
# This is the device-specific override for the gl-mt1300-beryl branch. All
# shared work lives on main; this branch carries only this file and the
# board's README notes. See README "Device targets" on main.

OPENWRT_TARGET   := ramips-mt7621
OPENWRT_ARCH     := mipsel_24kc
OPENWRT_PROFILE  := glinet_gl-mt1300
# ramips SD-card slot host driver, for the microSD the rig logs to.
DEVICE_PACKAGES  := kmod-mmc-mtk
