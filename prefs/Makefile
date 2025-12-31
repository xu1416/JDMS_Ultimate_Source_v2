# Support iOS 14.0 - 16.x
TARGET := iphone:clang:latest:14.0
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = DeviceSpooferPrefs

DeviceSpooferPrefs_FILES = DSCRootListController.m
DeviceSpooferPrefs_FRAMEWORKS = UIKit
DeviceSpooferPrefs_INSTALL_PATH = /Library/PreferenceBundles
DeviceSpooferPrefs_CFLAGS = -fobjc-arc

# Use weak linking for Preferences framework (loaded at runtime on device)
DeviceSpooferPrefs_LDFLAGS = -weak_framework Preferences

include $(THEOS_MAKE_PATH)/bundle.mk
