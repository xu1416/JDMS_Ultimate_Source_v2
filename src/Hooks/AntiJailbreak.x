#import <Foundation/Foundation.h>
#import "ConfigManager.h"
#import <sys/stat.h>
#import <sys/mount.h>
#import <sys/socket.h>
#import <netinet/in.h>
#import <dlfcn.h>
#import <objc/runtime.h>
#import <spawn.h>
#import <dirent.h>

%group AntiJailbreakHooks

static NSArray *jbPaths = @[
    @"/Applications/Cydia.app",
    @"/Applications/Sileo.app",
    @"/Applications/Zebra.app",
    @"/Applications/Filza.app",
    @"/Applications/iFile.app",
    @"/Library/MobileSubstrate/MobileSubstrate.dylib",
    @"/Library/MobileSubstrate/DynamicLibraries/Veency.plist",
    @"/Library/MobileSubstrate/DynamicLibraries/LiveClock.plist",
    @"/System/Library/LaunchDaemons/com.saurik.Cydia.Startup.plist",
    @"/bin/bash",
    @"/bin/sh",
    @"/usr/sbin/sshd",
    @"/usr/libexec/sftp-server",
    @"/usr/bin/sshd",
    @"/etc/apt",
    @"/etc/ssh/sshd_config",
    @"/private/var/lib/apt",
    @"/private/var/lib/cydia",
    @"/private/var/stash",
    @"/private/var/tmp/cydia.log",
    @"/private/var/mobile/Library/SBSettings/Themes",
    @"/User/Applications/"
];

static BOOL isJailbreakPath(const char *path) {
    if (!path) return NO;
    NSString *pathStr = [NSString stringWithUTF8String:path];
    for (NSString *jbPath in jbPaths) {
        if ([pathStr hasPrefix:jbPath] || [pathStr isEqualToString:jbPath]) {
            return YES;
        }
    }
    return NO;
}

// ---------------- File System Hooks ----------------

%hookf(int, access, const char *path, int amode) {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
        if (isJailbreakPath(path)) { errno = ENOENT; return -1; }
    }
    return %orig;
}

%hookf(int, stat, const char *path, struct stat *buf) {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
        if (isJailbreakPath(path)) { errno = ENOENT; return -1; }
    }
    return %orig;
}

%hookf(int, lstat, const char *path, struct stat *buf) {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
        if (isJailbreakPath(path)) { errno = ENOENT; return -1; }
    }
    return %orig;
}

%hookf(FILE *, fopen, const char *path, const char *mode) {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
        if (isJailbreakPath(path)) { errno = ENOENT; return NULL; }
    }
    return %orig;
}

// ---------------- Directory Filtering (Advanced) ----------------

static BOOL shouldHideFile(const char *name) {
    if (!name) return NO;
    const char *blacklist[] = {
        "Cydia.app", "Sileo.app", "Zebra.app", "Filza.app", "iFile.app",
        "MobileSubstrate.dylib", "SubstrateLoader.dylib", "DeviceSpoofer.dylib",
        "TweakInject.dylib", "PreferenceLoader.dylib",
        "cydia.log", "apt", "dpkg", "jailbreak.txt",
        NULL
    };
    for (int i = 0; blacklist[i] != NULL; i++) {
        if (strstr(name, blacklist[i]) != NULL) return YES;
    }
    return NO;
}

%hookf(struct dirent *, readdir, DIR *dirp) {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if (![[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) return %orig;
    
    struct dirent *entry;
    while ((entry = %orig(dirp)) != NULL) {
        if (shouldHideFile(entry->d_name)) continue;
        return entry;
    }
    return NULL;
}

// ---------------- Execution Hooks ----------------

%hookf(int, system, const char *command) {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
        if (command) {
            if (strstr(command, "cydia") || strstr(command, "apt") || strstr(command, "dpkg") || 
                strstr(command, "ls /") || strstr(command, "uname") || strstr(command, "ps")) {
                return -1;
            }
        }
    }
    return %orig;
}

%hookf(FILE *, popen, const char *command, const char *mode) {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
        if (command) {
            if (strstr(command, "cydia") || strstr(command, "apt") || strstr(command, "dpkg") || 
                strstr(command, "uname") || strstr(command, "ps") || strstr(command, "id")) {
                return NULL;
            }
        }
    }
    return %orig;
}

%hookf(int, posix_spawn, pid_t *pid, const char *path, const posix_spawn_file_actions_t *file_actions, const posix_spawnattr_t *attrp, char *const argv[], char *const envp[]) {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
        if (path) {
            if (strstr(path, "cydia") || strstr(path, "bash") || strstr(path, "sh") || strstr(path, "sshd")) {
                 errno = EPERM;
                 return -1;
            }
        }
    }
    return %orig;
}

// ---------------- Network Hooks ----------------

%hookf(int, connect, int sockfd, const struct sockaddr *addr, socklen_t addrlen) {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
        if (addr->sa_family == AF_INET) {
            struct sockaddr_in *sin = (struct sockaddr_in *)addr;
            int port = ntohs(sin->sin_port);
            if ((port == 22 || port == 27042 || port == 44) && sin->sin_addr.s_addr == htonl(INADDR_LOOPBACK)) {
                errno = ECONNREFUSED;
                return -1;
            }
        }
    }
    return %orig;
}

// ---------------- Runtime Hooks ----------------

%hookf(const char *, _dyld_get_image_name, uint32_t image_index) {
    const char *name = %orig;
    if (!name) return NULL;
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return name;
    
    if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
        if (strstr(name, "DeviceSpoofer") || strstr(name, "Substrate") || strstr(name, "TweakInject") || strstr(name, "Cydia")) {
            return "/usr/lib/libSystem.B.dylib";
        }
    }
    return name;
}

%hookf(char *, getenv, const char *name) {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
        if (name && strcmp(name, "DYLD_INSERT_LIBRARIES") == 0) {
            return NULL;
        }
    }
    return %orig;
}

// ---------------- Symlink Hooks ----------------

%hookf(ssize_t, readlink, const char *path, char *buf, size_t bufsiz) {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    ssize_t ret = %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
        if (path && strcmp(path, "/Applications") == 0) {
            errno = EINVAL;
            return -1;
        }
    }
    return ret;
}

// ---------------- ObjC Runtime Hooks ----------------

%hookf(Class, NSClassFromString, NSString *aClassName) {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
        if (aClassName) {
            NSArray *blockedClasses = @[@"Cydia", @"JBDO", @"Sileo", @"SBInject", @"HBForceCephei", @"Shadow"];
            if ([blockedClasses containsObject:aClassName]) {
                return nil;
            }
        }
    }
    return %orig;
}

%hook NSFileManager

- (BOOL)fileExistsAtPath:(NSString *)path {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
        if (isJailbreakPath([path UTF8String])) return NO;
    }
    return %orig;
}

- (BOOL)isReadableFileAtPath:(NSString *)path {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
        if (isJailbreakPath([path UTF8String])) return NO;
    }
    return %orig;
}

%end

%hook UIApplication

- (BOOL)canOpenURL:(NSURL *)url {
    if ([[ConfigManager sharedManager] boolForKey:@"SafeMode"]) return %orig;
    if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
        if (url) {
            NSString *scheme = [[url scheme] lowercaseString];
            if ([scheme isEqualToString:@"cydia"] || [scheme isEqualToString:@"sileo"] || [scheme isEqualToString:@"zbra"] || [scheme isEqualToString:@"filza"]) {
                return NO;
            }
        }
    }
    return %orig;
}

%end

%end

%ctor {
    if ([[ConfigManager sharedManager] isEnabledForCurrentApp]) {
        if ([[ConfigManager sharedManager] boolForKey:@"EnableAntiJailbreak"]) {
            %init(AntiJailbreakHooks);
        }
    }
}
