#import <UIKit/UIKit.h>
#import "ConfigManager.h"

%group ScreenHooks

%hook UIScreen

- (CGRect)bounds {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if (![[ConfigManager sharedManager] boolForKey:@"EnableDeviceSpoofing"]) return %orig;
    
    // Check if we have custom resolution settings
    NSString *resString = [[ConfigManager sharedManager] stringForKey:@"SpoofResolution"]; // Format: "1170x2532"
    if (resString && [resString containsString:@"x"]) {
        NSArray *components = [resString componentsSeparatedByString:@"x"];
        if ([components count] == 2) {
            CGFloat width = [components[0] floatValue];
            CGFloat height = [components[1] floatValue];
            
            // Bounds are in points, not pixels. We need to divide by scale.
            CGFloat scale = [self scale];
            return CGRectMake(0, 0, width / scale, height / scale);
        }
    }
    return %orig;
}

- (CGRect)nativeBounds {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if (![[ConfigManager sharedManager] boolForKey:@"EnableDeviceSpoofing"]) return %orig;
    
    NSString *resString = [[ConfigManager sharedManager] stringForKey:@"SpoofResolution"];
    if (resString && [resString containsString:@"x"]) {
        NSArray *components = [resString componentsSeparatedByString:@"x"];
        if ([components count] == 2) {
            CGFloat width = [components[0] floatValue];
            CGFloat height = [components[1] floatValue];
            return CGRectMake(0, 0, width, height);
        }
    }
    return %orig;
}

- (CGFloat)scale {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if (![[ConfigManager sharedManager] boolForKey:@"EnableDeviceSpoofing"]) return %orig;
    
    NSString *scaleStr = [[ConfigManager sharedManager] stringForKey:@"SpoofScale"];
    if (scaleStr && [scaleStr length] > 0) {
        return [scaleStr floatValue];
    }
    return %orig;
}

- (CGFloat)nativeScale {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if (![[ConfigManager sharedManager] boolForKey:@"EnableDeviceSpoofing"]) return %orig;
    
    NSString *scaleStr = [[ConfigManager sharedManager] stringForKey:@"SpoofScale"];
    if (scaleStr && [scaleStr length] > 0) {
        return [scaleStr floatValue];
    }
    return %orig;
}

%end

%end

%ctor {
    if ([[ConfigManager sharedManager] isEnabledForCurrentApp]) {
        %init(ScreenHooks);
    }
}
