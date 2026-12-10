################################################################################
#
# libgme (game-music-emu)
#
################################################################################

LIBGME_VERSION = 0.6.5
LIBGME_SITE = https://github.com/libgme/game-music-emu.git
LIBGME_SITE_METHOD = git
LIBGME_LICENSE = LGPL-2.1+, MIT (emu2413), BSD-3-Clause (ymfm: package ymfm)
LIBGME_LICENSE_FILES = license.txt
LIBGME_INSTALL_STAGING = YES
LIBGME_DEPENDENCIES = zlib ymfm
# YM2612 by the Nuked OPN2 emulator (LGPL-2.1+); not MAME's, which would make the library GPL
LIBGME_CONF_OPTS = -DGME_BUILD_SHARED=ON -DGME_BUILD_STATIC=OFF -DGME_BUILD_EXAMPLES=OFF \
	-DGME_BUILD_TESTING=OFF -DGME_ENABLE_UBSAN=OFF -DGME_YM2612_EMU=Nuked

# 0001-*.patch: YM2413 by emu2413 (MIT, gme/ext/), instead of the release's stub
# 0002-*.patch: gme_voice_levels(), voice meters of the Media Player for SPC, VGM and GYM
# 0003-*.patch: VGM files with the AY-3-8910 and Konami SCC (MSX), by the KSS player's emulators
# 0004-*.patch: VGM files with Yamaha FM chips (YM2151, YM2203, YM2608, YM2610/B, YM3526, YM3812,
#   Y8950, YMF262) by ymfm, whose sources (package ymfm, patched) are copied into gme/ext/ymfm

define LIBGME_COPY_YMFM
	mkdir -p $(@D)/gme/ext/ymfm
	cp $(YMFM_DIR)/src/* $(YMFM_DIR)/LICENSE $(@D)/gme/ext/ymfm/
endef
LIBGME_PRE_CONFIGURE_HOOKS += LIBGME_COPY_YMFM

$(eval $(cmake-package))
