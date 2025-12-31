#import <Foundation/Foundation.h>
#import <CoreLocation/CoreLocation.h>
#import "ConfigManager.h"
#import <ifaddrs.h>
#import <arpa/inet.h>

#import <SystemConfiguration/SystemConfiguration.h>
#import <SystemConfiguration/CaptiveNetwork.h>

%group NetworkHooks

%hookf(CFDictionaryRef, CNCopyCurrentNetworkInfo, CFStringRef interfaceName) {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) {
        return %orig;
    }

    // Call original to get structure, or create new if needed
    CFDictionaryRef originalDict = %orig;
    
    if ([[ConfigManager sharedManager] boolForKey:@"EnableIPSpoofing"]) { // Using same switch or maybe new one for WiFi? Let's use IP spoofing switch or assume it's part of network simulation
        NSString *fakeSSID = [[ConfigManager sharedManager] stringForKey:@"SpoofSSID"];
        NSString *fakeBSSID = [[ConfigManager sharedManager] stringForKey:@"SpoofBSSID"];
        
        if ((fakeSSID && [fakeSSID length] > 0) || (fakeBSSID && [fakeBSSID length] > 0)) {
            NSMutableDictionary *newDict = originalDict ? [(__bridge NSDictionary *)originalDict mutableCopy] : [NSMutableDictionary dictionary];
            
            if (fakeSSID && [fakeSSID length] > 0) {
                [newDict setObject:fakeSSID forKey:(__bridge NSString *)kCNNetworkInfoKeySSID];
            }
            if (fakeBSSID && [fakeBSSID length] > 0) {
                [newDict setObject:fakeBSSID forKey:(__bridge NSString *)kCNNetworkInfoKeyBSSID];
            }
            
            if (originalDict) CFRelease(originalDict);
            return (__bridge CFDictionaryRef)newDict;
        }
    }
    
    return originalDict;
}

%hook CLLocationManager

- (CLLocation *)location {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) {
        return %orig;
    }

    if ([[ConfigManager sharedManager] boolForKey:@"EnableLocationSpoofing"]) {
        double lat = [[[ConfigManager sharedManager] stringForKey:@"SpoofLat"] doubleValue];
        double lng = [[[ConfigManager sharedManager] stringForKey:@"SpoofLng"] doubleValue];
        
        // Return a fake location
        CLLocation *fakeLoc = [[CLLocation alloc] initWithLatitude:lat longitude:lng];
        return fakeLoc;
    }
    return %orig;
}

%end

// Hooking getifaddrs to spoof IP (simplified)
%hookf(int, getifaddrs, struct ifaddrs **ifap) {
    int ret = %orig;
    
    if (ret == 0 && [[ConfigManager sharedManager] boolForKey:@"EnableIPSpoofing"] && ![[ConfigManager sharedManager] boolForKey:@"SafeMode"]) {
        NSString *fakeIP = [[ConfigManager sharedManager] stringForKey:@"SpoofIP"];
        if (fakeIP && [fakeIP length] > 0) {
            struct ifaddrs *temp = *ifap;
            while (temp) {
                if (temp->ifa_addr && temp->ifa_addr->sa_family == AF_INET) {
                    if (strcmp(temp->ifa_name, "en0") == 0) { // Main interface
                        struct sockaddr_in *pAddr = (struct sockaddr_in *)temp->ifa_addr;
                        inet_pton(AF_INET, [fakeIP UTF8String], &pAddr->sin_addr);
                    }
                }
                temp = temp->ifa_next;
            }
        }
    }
    
    return ret;
}

%end

%ctor {
    if ([[ConfigManager sharedManager] isEnabledForCurrentApp]) {
        %init(NetworkHooks);
    }
}
