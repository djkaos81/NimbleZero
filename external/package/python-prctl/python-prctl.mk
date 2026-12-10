################################################################################
#
# python-prctl
#
################################################################################

PYTHON_PRCTL_VERSION = 1.8.1
PYTHON_PRCTL_SOURCE = python-prctl-1.8.1.tar.gz
PYTHON_PRCTL_SITE = https://files.pythonhosted.org/packages/c0/99/be5393cfe9c16376b4f515d90a68b11f1840143ac1890e9008bc176cf6a6
PYTHON_PRCTL_SETUP_TYPE = setuptools
PYTHON_PRCTL_LICENSE = GPL-3.0+
# The PyPI archive has no licence file.  COPYING is upstream's (github.com/seveas/python-prctl,
# commit 9d4b8215fef64a236f0eb8e7f814ec355f9863c8); GPL-3.0.txt is the licence text it refers to.
PYTHON_PRCTL_LICENSE_FILES = COPYING GPL-3.0.txt

define PYTHON_PRCTL_ADD_LICENCE
	$(INSTALL) -m 0644 $(PYTHON_PRCTL_PKGDIR)/COPYING $(PYTHON_PRCTL_PKGDIR)/GPL-3.0.txt $(@D)/
endef
PYTHON_PRCTL_POST_EXTRACT_HOOKS += PYTHON_PRCTL_ADD_LICENCE
PYTHON_PRCTL_DEPENDENCIES = libcap

$(eval $(python-package))
