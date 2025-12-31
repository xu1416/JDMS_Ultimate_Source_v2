#import "DSCRootListController.h"
#import <spawn.h>

@implementation DSCRootListController

- (NSArray *)specifiers {
	if (!_specifiers) {
		_specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
	}
	return _specifiers;
}

- (void)respring {
    pid_t pid;
    const char* args[] = {"killall", "-9", "SpringBoard", NULL};
    posix_spawn(&pid, "/usr/bin/killall", NULL, NULL, (char* const*)args, NULL);
}

- (void)wipeKeychain {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Keychain Wipe"
                                                                   message:@"To wipe an app's keychain, please enable 'Auto Wipe on Next Launch' in settings or use the in-app menu."
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
