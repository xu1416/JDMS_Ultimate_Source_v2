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
    // We can't wipe keychain of other apps from Preferences (sandboxed/entitlements).
    // We need to send a notification or IPC, but Prefs is running in Settings app.
    // Real keychain wiping needs to happen inside the target app.
    // Solution: We set a flag, and next time the target app launches, it wipes itself.
    
    // For now, let's just show an alert saying "Feature requires in-app trigger" or 
    // implement the flag logic.
    
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Keychain Wipe"
                                                                   message:@"To wipe an app's keychain, please enable 'Auto Wipe on Next Launch' in settings (not implemented yet) or use the in-app menu."
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
