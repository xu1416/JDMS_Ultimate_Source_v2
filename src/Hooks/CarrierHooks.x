#import <Foundation/Foundation.h>
#import <CoreTelephony/CTCarrier.h>
#import <CoreTelephony/CTTelephonyNetworkInfo.h>
#import "ConfigManager.h"

%group CarrierHooks

%hook CTCarrier

- (NSString *)carrierName {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if (![[ConfigManager sharedManager] boolForKey:@"EnableCarrierSpoofing"]) return %orig;
    
    NSString *fakeName = [[ConfigManager sharedManager] stringForKey:@"SpoofCarrierName"];
    return (fakeName && [fakeName length] > 0) ? fakeName : %orig;
}

- (NSString *)isoCountryCode {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if (![[ConfigManager sharedManager] boolForKey:@"EnableCarrierSpoofing"]) return %orig;
    
    NSString *fakeISO = [[ConfigManager sharedManager] stringForKey:@"SpoofISOCountry"];
    return (fakeISO && [fakeISO length] > 0) ? fakeISO : %orig;
}

- (NSString *)mobileCountryCode {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if (![[ConfigManager sharedManager] boolForKey:@"EnableCarrierSpoofing"]) return %orig;
    
    NSString *fakeMCC = [[ConfigManager sharedManager] stringForKey:@"SpoofMCC"];
    return (fakeMCC && [fakeMCC length] > 0) ? fakeMCC : %orig;
}

- (NSString *)mobileNetworkCode {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if (![[ConfigManager sharedManager] boolForKey:@"EnableCarrierSpoofing"]) return %orig;
    
    NSString *fakeMNC = [[ConfigManager sharedManager] stringForKey:@"SpoofMNC"];
    return (fakeMNC && [fakeMNC length] > 0) ? fakeMNC : %orig;
}

%end

%end

%ctor {
    if ([[ConfigManager sharedManager] isEnabledForCurrentApp]) {
        if ([[ConfigManager sharedManager] boolForKey:@"EnableCarrierSpoofing"]) {
            %init(CarrierHooks);
        }
    }
}
