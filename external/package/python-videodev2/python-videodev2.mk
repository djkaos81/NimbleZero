################################################################################
#
# python-videodev2
#
################################################################################

PYTHON_VIDEODEV2_VERSION = 0.0.4
PYTHON_VIDEODEV2_SOURCE = videodev2-0.0.4.tar.gz
PYTHON_VIDEODEV2_SITE = https://files.pythonhosted.org/packages/7c/82/ffdba8838b1f24b83268863a8f66fe9334d7f28a5b9c368f9c48f7516e69
PYTHON_VIDEODEV2_SETUP_TYPE = setuptools
PYTHON_VIDEODEV2_LICENSE = BSD-3-Clause
# The archive has no licence file; the licence is the header of videodev2/videodev2.py
# (upstream says so: "See the script header for full license text").
PYTHON_VIDEODEV2_LICENSE_FILES = LICENSE

define PYTHON_VIDEODEV2_ADD_LICENCE
	sed -n '/^$$/q;p' $(@D)/videodev2/videodev2.py > $(@D)/LICENSE
endef
PYTHON_VIDEODEV2_POST_EXTRACT_HOOKS += PYTHON_VIDEODEV2_ADD_LICENCE

$(eval $(python-package))
