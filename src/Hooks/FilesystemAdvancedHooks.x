#import <Foundation/Foundation.h>
#import "ConfigManager.h"
#import <dirent.h>
#import <sys/types.h>

%group FilesystemAdvancedHooks

// Helper to decide if a file name should be hidden
static BOOL shouldHideFile(const char *name) {
    if (!name) return NO;
    
    // Check against blacklisted names
    const char *blacklist[] = {
        "Cydia.app", "Sileo.app", "Zebra.app", "Filza.app", "iFile.app",
        "MobileSubstrate.dylib", "SubstrateLoader.dylib", "DeviceSpoofer.dylib",
        "TweakInject.dylib", "PreferenceLoader.dylib",
        "cydia.log", "apt", "dpkg", "jailbreak.txt",
        NULL
    };
    
    for (int i = 0; blacklist[i] != NULL; i++) {
        if (strstr(name, blacklist[i]) != NULL) {
            return YES;
        }
    }
    return NO;
}

// Hook readdir - The core directory listing function
%hookf(struct dirent *, readdir, DIR *dirp) {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if (![[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) return %orig;
    
    struct dirent *entry;
    
    // Loop until we find a safe file or reach end
    while ((entry = %orig(dirp)) != NULL) {
        if (shouldHideFile(entry->d_name)) {
            // Skip this entry and get next one
            continue;
        }
        // Found safe entry, return it
        return entry;
    }
    
    return NULL;
}

// Hook getdirentries (older, but sometimes used)
%hookf(int, getdirentries, int fd, char *buf, int nbytes, long *basep) {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if (![[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) return %orig;

    int ret = %orig;
    if (ret > 0) {
        // We need to parse the buffer of dirent structs and remove bad ones.
        // This is complex because dirent entries are variable length.
        // Simplified approach: If we find a bad string in the raw buffer, we might corrupt it or blank it.
        // Safer approach is tricky without full parsing. 
        // Many apps use readdir (libc) which wraps getdirentries.
        // For now, we rely on readdir hook which covers high-level enumerators (NSFileManager etc).
    }
    return ret;
}

%end

%ctor {
    if ([[ConfigManager sharedManager] isEnabledForCurrentApp]) {
        if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
            %init(FilesystemAdvancedHooks);
        }
    }
}
