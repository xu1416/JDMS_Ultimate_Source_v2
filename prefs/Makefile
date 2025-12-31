include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = DeviceSpooferPrefs

DeviceSpooferPrefs_FILES = DSCRootListController.m
DeviceSpooferPrefs_FRAMEWORKS = UIKit
DeviceSpooferPrefs_INSTALL_PATH = /Library/PreferenceBundles
DeviceSpooferPrefs_CFLAGS = -fobjc-arc

# Try to find Preferences framework in SDK
DeviceSpooferPrefs_LDFLAGS += -F$(THEOS)/sdks/iPhoneOS14.5.sdk/System/Library/PrivateFrameworks
DeviceSpooferPrefs_LDFLAGS += -F$(THEOS)/sdks/iPhoneOS.sdk/System/Library/PrivateFrameworks
DeviceSpooferPrefs_LDFLAGS += -F/System/Library/PrivateFrameworks

# If we can't link it, we will use runtime loading (see code changes)
# DeviceSpooferPrefs_PRIVATE_FRAMEWORKS = Preferences 

include $(THEOS_MAKE_PATH)/bundle.mk
