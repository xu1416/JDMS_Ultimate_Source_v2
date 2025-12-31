# Support iOS 14.0 - 16.x
TARGET := iphone:clang:latest:14.0
ARCHS = arm64
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = DeviceSpoofer

DeviceSpoofer_FILES = src/Tweak.x \
                      src/ConfigManager.m \
                      src/Hooks/DeviceInfoHooks.x \
                      src/Hooks/IOKitHooks.x \
                      src/Hooks/AntiJailbreak.x \
                      src/Hooks/NetworkHooks.x \
                      src/Hooks/ScreenHooks.x \
                      src/Managers/BackupManager.m \
                      src/Managers/SecurityManager.m \
                      src/Utils/Logger.h

DeviceSpoofer_CFLAGS = -fobjc-arc -Iinclude -Isrc
DeviceSpoofer_FRAMEWORKS = UIKit Foundation CoreTelephony AdSupport CoreMotion Security IOKit SystemConfiguration
DeviceSpoofer_LIBRARIES = substrate

include $(THEOS_MAKE_PATH)/tweak.mk
SUBPROJECTS += prefs
include $(THEOS_MAKE_PATH)/aggregate.mk
