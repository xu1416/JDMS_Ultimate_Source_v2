#import <Foundation/Foundation.h>

@interface ConfigManager : NSObject

@property (nonatomic, strong) NSDictionary *preferences;

+ (instancetype)sharedManager;
- (void)loadPreferences;
- (id)objectForKey:(NSString *)key;
- (BOOL)boolForKey:(NSString *)key;
- (NSString *)stringForKey:(NSString *)key;
- (BOOL)isEnabledForCurrentApp;
- (void)wipeKeychainForCurrentApp;

@end
