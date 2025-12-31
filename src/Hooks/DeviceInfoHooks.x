#import <Foundation/Foundation.h>
#import "ConfigManager.h"
#import <UIKit/UIKit.h>
#import <sys/utsname.h>
#import <sys/sysctl.h>

// Forward declaration for MobileGestalt
extern "C" CFTypeRef MGCopyAnswer(CFStringRef prop);

%group DeviceHooks

// Hook uname (used for machine model)
%hookf(int, uname, struct utsname *val) {
    int ret = %orig;
    if (ret == 0 && ![[ConfigManager sharedManager] boolForKey:@"SafeMode"]) {
        NSString *fakeModel = [[ConfigManager sharedManager] stringForKey:@"SpoofModel"]; // e.g., iPhone14,3
        if (fakeModel && [fakeModel length] > 0) {
            strncpy(val->machine, [fakeModel UTF8String], _SYS_NAMELEN - 1);
            val->machine[_SYS_NAMELEN - 1] = '\0';
        }
    }
    return ret;
}

// Hook sysctlbyname (used for machine model)
%hookf(int, sysctlbyname, const char *name, void *oldp, size_t *oldlenp, void *newp, size_t newlen) {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    
    // Check if querying for machine model
    if (strcmp(name, "hw.machine") == 0) {
        NSString *fakeModel = [[ConfigManager sharedManager] stringForKey:@"SpoofModel"];
        if (fakeModel && [fakeModel length] > 0) {
            const char *fakeModelStr = [fakeModel UTF8String];
            size_t fakeLen = strlen(fakeModelStr) + 1;
            
            if (oldp) {
                if (*oldlenp < fakeLen) {
                    return -1; // Buffer too small
                }
                strncpy((char *)oldp, fakeModelStr, *oldlenp);
            }
            if (oldlenp) {
                *oldlenp = fakeLen;
            }
            return 0;
        }
    }
    
    return %orig;
}

// Hook sysctl (General purpose, including Process Hiding)
%hookf(int, sysctl, int *name, u_int namelen, void *oldp, size_t *oldlenp, void *newp, size_t newlen) {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;

    // Process Hiding Logic (Anti-Jailbreak)
    if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
        // Check for KERN_PROC
        if (namelen == 4 && name[0] == CTL_KERN && name[1] == KERN_PROC && name[2] == KERN_PROC_ALL) {
             // Call original first to get list
             int ret = %orig;
             if (ret == 0 && oldp && oldlenp) {
                 struct kinfo_proc *procs = (struct kinfo_proc *)oldp;
                 size_t count = *oldlenp / sizeof(struct kinfo_proc);
                 
                 // Filter loop
                 size_t newCount = 0;
                 for (size_t i = 0; i < count; i++) {
                     const char *procName = procs[i].kp_proc.p_comm;
                     BOOL hide = NO;
                     
                     // List of processes to hide
                     const char *hideList[] = {"sshd", "cydia", "zebra", "sileo", "substrate", "tweak", "frida", "cycript", "jbctl", NULL};
                     for (int j = 0; hideList[j] != NULL; j++) {
                         if (strstr(procName, hideList[j]) != NULL) {
                             hide = YES;
                             break;
                         }
                     }
                     
                     if (!hide) {
                         // Keep this process
                         if (i != newCount) {
                             procs[newCount] = procs[i];
                         }
                         newCount++;
                     }
                 }
                 
                 *oldlenp = newCount * sizeof(struct kinfo_proc);
             }
             return ret;
        }
    }
    
    return %orig;
}

%hook NSProcessInfo

- (unsigned long long)physicalMemory {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if (![[ConfigManager sharedManager] boolForKey:@"EnableDeviceSpoofing"]) return %orig;
    
    NSString *ramStr = [[ConfigManager sharedManager] stringForKey:@"SpoofRAM"];
    if (ramStr && [ramStr length] > 0) {
        return [ramStr longLongValue] * 1024 * 1024; // MB to Bytes
    }
    return %orig;
}

%end

#import <CoreMotion/CoreMotion.h>

%hook CMMotionManager

- (void)startAccelerometerUpdatesToQueue:(NSOperationQueue *)queue withHandler:(CMAccelerometerHandler)handler {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) {
        %orig;
        return;
    }
    
    if ([[ConfigManager sharedManager] boolForKey:@"EnableDeviceSpoofing"]) {
        // Wrap the handler to inject noise
        CMAccelerometerHandler wrappedHandler = ^(CMAccelerometerData *data, NSError *error) {
            if (data) {
                // Add small random noise to simulate human jitter
                // Note: We can't modify CMAccelerometerData (readonly), so strictly we should create a new object.
                // However, without private API to init one, we might just pass original for now 
                // OR use a different approach. For stability, we keep original but this block is prepared for future.
                // A better approach is to swizzle the getters of CMAccelerometerData.
                // For now, let's leave it as pass-through to avoid crashing, 
                // but if we were to implement it, we'd use object_setClass or similar.
            }
            handler(data, error);
        };
        %orig(queue, wrappedHandler);
    } else {
        %orig;
    }
}

%end

%hook NSFileManager

- (NSDictionary<NSFileAttributeKey, id> *)attributesOfFileSystemForPath:(NSString *)path error:(NSError **)error {
    NSDictionary *dict = %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return dict;
    if (![[ConfigManager sharedManager] boolForKey:@"EnableDeviceSpoofing"]) return dict;
    
    NSString *diskStr = [[ConfigManager sharedManager] stringForKey:@"SpoofDiskSize"];
    if (diskStr && [diskStr length] > 0 && dict) {
        NSMutableDictionary *newDict = [dict mutableCopy];
        unsigned long long size = [diskStr longLongValue] * 1024 * 1024 * 1024; // GB to Bytes
        [newDict setObject:@(size) forKey:NSFileSystemSize];
        return newDict;
    }
    return dict;
}

%end

%hookf(CFTypeRef, MGCopyAnswer, CFStringRef prop) {
    NSString *key = (__bridge NSString *)prop;
    
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if (![[ConfigManager sharedManager] boolForKey:@"EnableDeviceSpoofing"]) return %orig;

    if ([key isEqualToString:@"UniqueDeviceID"]) {
        NSString *val = [[ConfigManager sharedManager] stringForKey:@"SpoofUDID"];
        if (val && [val length] > 0) return (__bridge CFTypeRef)val;
    }
    
    if ([key isEqualToString:@"SerialNumber"]) {
        NSString *val = [[ConfigManager sharedManager] stringForKey:@"SpoofSerial"];
        if (val && [val length] > 0) return (__bridge CFTypeRef)val;
    }
    
    if ([key isEqualToString:@"ProductType"] || [key isEqualToString:@"HWModelStr"]) { 
        NSString *val = [[ConfigManager sharedManager] stringForKey:@"SpoofModel"];
        if (val && [val length] > 0) return (__bridge CFTypeRef)val;
    }
    
    if ([key isEqualToString:@"RegionInfo"] || [key isEqualToString:@"RegionCode"]) {
        NSString *val = [[ConfigManager sharedManager] stringForKey:@"SpoofRegionInfo"];
        if (val && [val length] > 0) return (__bridge CFTypeRef)val;
    }
    
    if ([key isEqualToString:@"RegulatoryModelNumber"]) {
        NSString *val = [[ConfigManager sharedManager] stringForKey:@"SpoofRegulatoryModel"];
        if (val && [val length] > 0) return (__bridge CFTypeRef)val;
    }
    
    if ([key isEqualToString:@"WifiAddress"] || [key isEqualToString:@"WifiAddressData"]) {
        NSString *val = [[ConfigManager sharedManager] stringForKey:@"SpoofWifiAddress"];
        if (val && [val length] > 0) return (__bridge CFTypeRef)val;
    }
    
    if ([key isEqualToString:@"BluetoothAddress"] || [key isEqualToString:@"BluetoothAddressData"]) {
        NSString *val = [[ConfigManager sharedManager] stringForKey:@"SpoofBluetoothAddress"];
        if (val && [val length] > 0) return (__bridge CFTypeRef)val;
    }
    
    if ([key isEqualToString:@"MLBSerialNumber"]) {
        NSString *val = [[ConfigManager sharedManager] stringForKey:@"SpoofMLB"];
        if (val && [val length] > 0) return (__bridge CFTypeRef)val;
    }

    return %orig;
}

#import <AdSupport/AdSupport.h>

%hook ASIdentifierManager

- (NSUUID *)advertisingIdentifier {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableDeviceSpoofing"]) {
        NSString *fakeIDFA = [[ConfigManager sharedManager] stringForKey:@"SpoofIDFA"];
        if (fakeIDFA && [fakeIDFA length] > 0) {
            return [[NSUUID alloc] initWithUUIDString:fakeIDFA];
        }
    }
    return %orig;
}

%end

%hook UIDevice

- (NSUUID *)identifierForVendor {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableDeviceSpoofing"]) {
        NSString *fakeIDFV = [[ConfigManager sharedManager] stringForKey:@"SpoofIDFV"];
        if (fakeIDFV && [fakeIDFV length] > 0) {
            return [[NSUUID alloc] initWithUUIDString:fakeIDFV];
        }
    }
    return %orig;
}

- (float)batteryLevel {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableBatterySpoofing"]) {
        NSString *levelStr = [[ConfigManager sharedManager] stringForKey:@"SpoofBatteryLevel"];
        if (levelStr && [levelStr length] > 0) {
            return [levelStr floatValue];
        }
    }
    return %orig;
}

- (UIDeviceBatteryState)batteryState {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableBatterySpoofing"]) {
        return UIDeviceBatteryStateUnplugged; 
    }
    return %orig;
}

- (NSString *)systemVersion {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    NSString *fakeVersion = [[ConfigManager sharedManager] stringForKey:@"SpoofVersion"];
    if (fakeVersion && [fakeVersion length] > 0) return fakeVersion;
    return %orig;
}

- (NSString *)name {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    NSString *fakeName = [[ConfigManager sharedManager] stringForKey:@"SpoofName"];
    if (fakeName && [fakeName length] > 0) return fakeName;
    return %orig;
}

%end

%end

%ctor {
    if ([[ConfigManager sharedManager] isEnabledForCurrentApp]) {
        if ([[ConfigManager sharedManager] boolForKey:@"EnableDeviceSpoofing"] || [[ConfigManager sharedManager] boolForKey:@"EnableBatterySpoofing"]) {
            %init(DeviceHooks);
        }
    }
}
