################################################################################
#
# ymfm (Yamaha FM sound chip emulation, Aaron Giles)
#
################################################################################

# Sources only: libgme (package libgme, patch 0004) builds them into its VGM player.
# The latest commit of github.com/aaronsgiles/ymfm on 2026-11-28 (no releases since 2021).
YMFM_VERSION = 81aec25ccbb98f4873a255f7551ac4dadac59b4a
YMFM_SITE = https://github.com/aaronsgiles/ymfm.git
YMFM_SITE_METHOD = git
YMFM_LICENSE = BSD-3-Clause
YMFM_LICENSE_FILES = LICENSE
# 0001-*.patch: channel muting and output peaks, for the Media Player's voice view

$(eval $(generic-package))
