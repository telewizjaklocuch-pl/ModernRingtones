TARGET := iphone:clang:14.5:14.0
INSTALL_TARGET_PROCESSES = Preferences SpringBoard
ARCHS ?= arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = EncoreInfinitum

EncoreInfinitum_FILES = EIToneData.m EIPickerHooks.x EISystemHooks.x
EncoreInfinitum_CFLAGS = -fobjc-arc

ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
EncoreInfinitum_CFLAGS += -DEI_ROOTLESS=1
endif

include $(THEOS_MAKE_PATH)/tweak.mk
