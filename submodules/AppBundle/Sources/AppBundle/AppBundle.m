#import <AppBundle/AppBundle.h>
#import <os/lock.h>
#import <stdatomic.h>

NSBundle * _Nonnull getAppBundle() {
    static NSBundle *appBundle = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSBundle *bundle = [NSBundle mainBundle];
        if ([[bundle.bundleURL pathExtension] isEqualToString:@"appex"]) {
            bundle = [NSBundle bundleWithURL:[[bundle.bundleURL URLByDeletingLastPathComponent] URLByDeletingLastPathComponent]];
        } else if ([[bundle.bundleURL pathExtension] isEqualToString:@"framework"]) {
            bundle = [NSBundle bundleWithURL:[[bundle.bundleURL URLByDeletingLastPathComponent] URLByDeletingLastPathComponent]];
        } else if ([[bundle.bundleURL pathExtension] isEqualToString:@"Frameworks"]) {
            bundle = [NSBundle bundleWithURL:[bundle.bundleURL URLByDeletingLastPathComponent]];
        }
        appBundle = bundle;
    });
    
    return appBundle;
}

NSNotificationName const AppBundleIconsDidChangeNotification = @"AppBundleIconsDidChangeNotification";

static os_unfair_lock iconProviderLock = OS_UNFAIR_LOCK_INIT;
static AppBundleIconProvider iconProvider;
static _Atomic(uint64_t) iconGeneration = 0;

void setAppBundleIconProvider(AppBundleIconProvider provider) {
    AppBundleIconProvider replacement = [provider copy];
    os_unfair_lock_lock(&iconProviderLock);
    BOOL changed = iconProvider != replacement;
    if (changed) {
        iconProvider = replacement;
        atomic_fetch_add_explicit(&iconGeneration, 1, memory_order_release);
    }
    os_unfair_lock_unlock(&iconProviderLock);
    if (changed) {
        void (^notify)(void) = ^{
            [NSNotificationCenter.defaultCenter postNotificationName:AppBundleIconsDidChangeNotification object:nil];
        };
        if ([NSThread isMainThread]) {
            notify();
        } else {
            dispatch_async(dispatch_get_main_queue(), notify);
        }
    }
}

uint64_t getAppBundleIconGeneration(void) {
    return atomic_load_explicit(&iconGeneration, memory_order_acquire);
}

@implementation UIImage (AppBundle)

- (instancetype _Nullable)initWithBundleImageName:(NSString * _Nonnull)bundleImageName {
    UIImage *original = [UIImage imageNamed:bundleImageName inBundle:getAppBundle() compatibleWithTraitCollection:nil];
    if (original == nil) {
        return nil;
    }
    os_unfair_lock_lock(&iconProviderLock);
    AppBundleIconProvider provider = iconProvider;
    os_unfair_lock_unlock(&iconProviderLock);
    UIImage *replacement = provider == nil ? nil : provider(bundleImageName, original);
    return replacement ?: original;
}

@end
