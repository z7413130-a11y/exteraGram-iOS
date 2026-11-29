#import <AppBundle/AppBundle.h>
#import <os/lock.h>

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

static os_unfair_lock iconProviderLock = OS_UNFAIR_LOCK_INIT;
static AppBundleIconProvider iconProvider;

void setAppBundleIconProvider(AppBundleIconProvider provider) {
    AppBundleIconProvider replacement = [provider copy];
    os_unfair_lock_lock(&iconProviderLock);
    iconProvider = replacement;
    os_unfair_lock_unlock(&iconProviderLock);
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
