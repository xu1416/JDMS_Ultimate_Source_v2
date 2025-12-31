#import "ConfigManager.h"
#include <CoreFoundation/CoreFoundation.h>

#define PREF_PATH @"/var/mobile/Library/Preferences/com.yourname.devicespoofer.plist"
#define NOTIFY_NAME "com.yourname.devicespoofer/ReloadPrefs"

static void notificationCallback(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    [[ConfigManager sharedManager] loadPreferences];
}

@implementation ConfigManager

+ (instancetype)sharedManager {
    static ConfigManager *sharedManager = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedManager = [[self alloc] init];
        [sharedManager loadPreferences];
        
        // Register for notification
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                        NULL,
                                        notificationCallback,
                                        CFSTR(NOTIFY_NAME),
                                        NULL,
                                        CFNotificationSuspensionBehaviorCoalesce);
    });
    return sharedManager;
}

- (void)loadPreferences {
    self.preferences = [NSDictionary dictionaryWithContentsOfFile:PREF_PATH];
    if (!self.preferences) {
        self.preferences = @{};
    }
}

- (id)objectForKey:(NSString *)key {
    // No longer reloading here to improve performance
    return [self.preferences objectForKey:key];
}

- (BOOL)boolForKey:(NSString *)key {
    id val = [self objectForKey:key];
    return val ? [val boolValue] : NO;
}

- (NSString *)stringForKey:(NSString *)key {
    id value = [self objectForKey:key];
    if ([value isKindOfClass:[NSString class]]) {
        return value;
    }
    return nil;
}

- (BOOL)isEnabledForCurrentApp {
    NSString *bundleID = [[NSBundle mainBundle] bundleIdentifier];
    if (!bundleID) return NO;
    
    // Check global kill switch
    if ([self boolForKey:@"SafeMode"]) return NO;
    
    // Check if AppList logic is used.
    // AppList usually saves keys like "SpoofEnabled-com.apple.calculator" = true
    NSString *key = [NSString stringWithFormat:@"SpoofEnabled-%@", bundleID];
    return [self boolForKey:key];
}

@end
