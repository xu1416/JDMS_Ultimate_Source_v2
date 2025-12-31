#import <Foundation/Foundation.h>
#import <Security/Security.h>

@interface SecurityManager : NSObject
+ (instancetype)sharedManager;
- (void)wipeKeychainForCurrentApp;
@end

@implementation SecurityManager

+ (instancetype)sharedManager {
    static SecurityManager *shared = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [[self alloc] init];
    });
    return shared;
}

- (void)wipeKeychainForCurrentApp {
    NSArray *secClasses = @[
        (__bridge id)kSecClassGenericPassword,
        (__bridge id)kSecClassInternetPassword,
        (__bridge id)kSecClassCertificate,
        (__bridge id)kSecClassKey,
        (__bridge id)kSecClassIdentity
    ];
    
    for (id secClass in secClasses) {
        NSDictionary *spec = @{(__bridge id)kSecClass: secClass};
        SecItemDelete((__bridge CFDictionaryRef)spec);
    }
    NSLog(@"[JDMS] Keychain wiped.");
}

@end
