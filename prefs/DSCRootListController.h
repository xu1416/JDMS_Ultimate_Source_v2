#import <UIKit/UIKit.h>

// Forward declaration of PSListController (from Preferences.framework)
// This avoids compile-time dependency on Preferences headers
@interface PSListController : UITableViewController
@property (nonatomic, retain) NSMutableArray *specifiers;
- (id)loadSpecifiersFromPlistName:(NSString *)name target:(id)target;
- (void)reloadSpecifiers;
@end

@interface PSSpecifier : NSObject
@end

@interface DSCRootListController : PSListController
@end
