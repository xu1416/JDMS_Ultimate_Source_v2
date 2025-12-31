#import <UIKit/UIKit.h>

@interface PSListController : UIViewController {
    NSMutableArray *_specifiers;
}
- (id)loadSpecifiersFromPlistName:(NSString *)name target:(id)target;
@end

@interface DSCRootListController : PSListController
@end
