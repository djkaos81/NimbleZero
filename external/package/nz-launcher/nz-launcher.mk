################################################################################
#
# nz-launcher
#
################################################################################

NZ_LAUNCHER_VERSION = 1.0
NZ_LAUNCHER_SITE = $(BR2_EXTERNAL_NZ_PATH)/package/nz-launcher/src
NZ_LAUNCHER_SITE_METHOD = local
NZ_LAUNCHER_LICENSE = GPL-2.0, Public Domain (font8x8, misc-fixed), OFL-1.1 (Fusion Pixel, Press Start 2P: font test)
NZ_LAUNCHER_LICENSE_FILES = fonttest/README fonttest/OFL-fusion-pixel.txt fonttest/OFL-press-start-2p.txt
NZ_LAUNCHER_INSTALL_STAGING = YES
NZ_LAUNCHER_DEPENDENCIES = nz-system-font zlib
NZ_LAUNCHER_NZUI_DIR = $(BR2_EXTERNAL_NZ_PATH)/../sdk/nzui

define NZ_LAUNCHER_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D) $(TARGET_CONFIGURE_OPTS) NZUI=$(NZ_LAUNCHER_NZUI_DIR) nz-launcher nz-pick nz-fonttest nz-screenshot
endef

define NZ_LAUNCHER_INSTALL_STAGING_CMDS
	$(INSTALL) -D -m 0644 $(NZ_LAUNCHER_NZUI_DIR)/nzui.h $(STAGING_DIR)/usr/include/nzui.h
	$(INSTALL) -D -m 0644 $(NZ_LAUNCHER_NZUI_DIR)/nzui_kit.h $(STAGING_DIR)/usr/include/nzui_kit.h
	$(INSTALL) -D -m 0644 $(NZ_LAUNCHER_NZUI_DIR)/font8x8_basic.h $(STAGING_DIR)/usr/include/font8x8_basic.h
	$(INSTALL) -D -m 0644 $(NZ_LAUNCHER_NZUI_DIR)/nzui_font_ascii.h $(STAGING_DIR)/usr/include/nzui_font_ascii.h
	$(INSTALL) -D -m 0644 $(NZ_LAUNCHER_NZUI_DIR)/nz_keymap.h $(STAGING_DIR)/usr/include/nz_keymap.h
	$(INSTALL) -D -m 0644 $(NZ_LAUNCHER_NZUI_DIR)/nzui_app.h $(STAGING_DIR)/usr/include/nzui_app.h
endef

define NZ_LAUNCHER_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/nz-launcher $(TARGET_DIR)/usr/bin/nz-launcher
	$(INSTALL) -D -m 0755 $(@D)/nz-pick $(TARGET_DIR)/usr/bin/nz-pick
	$(INSTALL) -D -m 0755 $(@D)/nz-screenshot $(TARGET_DIR)/usr/bin/nz-screenshot
	mkdir -p $(TARGET_DIR)/usr/share/applications
	$(INSTALL) -D -m 0755 $(@D)/nz-fonttest $(TARGET_DIR)/usr/bin/nz-fonttest
	$(INSTALL) -D -m 0644 $(@D)/nz-fonttest.desktop $(TARGET_DIR)/usr/share/applications/nz-fonttest.desktop
endef

$(eval $(generic-package))
