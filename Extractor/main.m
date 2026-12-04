//
//  main.m
//  Extractor
//
//  Created by Tom Kidd on 1/21/22.
//

#import <Cocoa/Cocoa.h>
#include <sys/resource.h>
#include <sys/sysctl.h>

// GUI apps launched from Finder/Dock get a soft limit of 256 open files, unlike a
// Terminal shell. innoextract opens every destination of a deduplicated chunk at once
// (some installers have hundreds of identical files), so raise the limit as far as allowed.
static void raiseOpenFileLimit(void) {
    struct rlimit limit;
    if (getrlimit(RLIMIT_NOFILE, &limit) != 0) {
        return;
    }
    
    int maxPerProc = 0;
    size_t size = sizeof(maxPerProc);
    rlim_t target = OPEN_MAX;
    if (sysctlbyname("kern.maxfilesperproc", &maxPerProc, &size, NULL, 0) == 0 && maxPerProc > 0) {
        target = (rlim_t)maxPerProc;
    }
    if (limit.rlim_max != RLIM_INFINITY && target > limit.rlim_max) {
        target = limit.rlim_max;
    }
    
    if (target > limit.rlim_cur) {
        limit.rlim_cur = target;
        setrlimit(RLIMIT_NOFILE, &limit);
    }
}

int main(int argc, const char * argv[]) {
    @autoreleasepool {
        // Setup code that might create autoreleased objects goes here.
        raiseOpenFileLimit();
    }
    return NSApplicationMain(argc, argv);
}
