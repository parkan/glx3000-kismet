# device.mk -- the ONLY device-specific build knobs.
#
# The shared trunk (main) ships this file UNSET. Each device branch overrides
# it with that board's values; everything in the Makefile derives from these.
# See README "Device targets".
#
#   OPENWRT_TARGET   -- openwrt target,  e.g. ramips-mt7621    / mediatek-filogic
#   OPENWRT_ARCH     -- package arch,    e.g. mipsel_24kc      / aarch64_cortex-a53
#   OPENWRT_PROFILE  -- device profile,  e.g. glinet_gl-mt1300 / glinet_gl-x3000
#   DEVICE_PACKAGES  -- board-specific extra packages appended to the image's
#                       shared package set, e.g. kmod-mmc-mtk for the ramips SD slot

OPENWRT_TARGET   :=
OPENWRT_ARCH     :=
OPENWRT_PROFILE  :=
DEVICE_PACKAGES  :=
