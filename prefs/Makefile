# Set target to match main project - iOS 14.0 minimum (no armv7)
TARGET := iphone:clang:latest:14.0
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = DeviceSpooferPrefs

DeviceSpooferPrefs_FILES = DSCRootListController.m
DeviceSpooferPrefs_FRAMEWORKS = UIKit
DeviceSpooferPrefs_PRIVATE_FRAMEWORKS = Preferences
DeviceSpooferPrefs_INSTALL_PATH = /Library/PreferenceBundles
DeviceSpooferPrefs_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/bundle.mk
