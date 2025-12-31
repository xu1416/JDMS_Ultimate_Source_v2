#ifndef Logger_h
#define Logger_h

#ifdef DEBUG
#define DebugLog(fmt, ...) NSLog((@"[DeviceSpoofer] " fmt), ##__VA_ARGS__)
#else
#define DebugLog(...)
#endif

#endif
