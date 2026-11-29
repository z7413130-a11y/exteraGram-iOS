#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NSBundle * _Nonnull getAppBundle(void);

typedef UIImage * _Nullable (^AppBundleIconProvider)(NSString * _Nonnull name, UIImage * _Nonnull original);
void setAppBundleIconProvider(AppBundleIconProvider _Nullable provider);
uint64_t getAppBundleIconGeneration(void);
extern NSNotificationName const _Nonnull AppBundleIconsDidChangeNotification;

@interface UIImage (AppBundle)

- (instancetype _Nullable)initWithBundleImageName:(NSString * _Nonnull)bundleImageName;

@end
