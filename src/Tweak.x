#import <Foundation/Foundation.h>
#import "ConfigManager.h"

// Hooks are initialized in their respective files:
// - DeviceInfoHooks.x (Device Info, IDFA/IDFV)
// - NetworkHooks.x (IP, WiFi, Location)
// - CarrierHooks.x (Carrier Info)
// - ScreenHooks.x (Screen W/H/Scale)
// - AntiJailbreakHooks.x (JB Blocking)
// This file checks if the tweak should be active for the current process

%ctor {
    @autoreleasepool {
        [[ConfigManager sharedManager] loadPreferences];
        
        // Check if enabled for this app
        if ([[ConfigManager sharedManager] isEnabledForCurrentApp]) {
            NSLog(@"[DeviceSpoofer] Enabled for bundle: %@", [[NSBundle mainBundle] bundleIdentifier]);
            // Hooks will be initialized by their own %ctor blocks because they check ConfigManager flags inside hooks?
            // Actually, Logos %ctor runs automatically. We need to prevent them if not enabled.
            // But since Logos hooks are grouped or separate files, they all have their own %ctor.
            // We should use a global check in ConfigManager that hooks call, OR
            // We need to modify all hooks to check `isEnabledForCurrentApp` first.
            // OR better: In each hook file's %ctor, check this condition.
        } else {
            NSLog(@"[DeviceSpoofer] Disabled for bundle: %@", [[NSBundle mainBundle] bundleIdentifier]);
        }
    }
}
