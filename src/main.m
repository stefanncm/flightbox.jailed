#import "FB.h"
static __weak UIWindow *sMain;
UIWindow *FBMainWindow(void) { return sMain; }
UIViewController *FBTop(void) { UIViewController *c = sMain.rootViewController; while (c.presentedViewController && !c.presentedViewController.beingDismissed) c = c.presentedViewController; return c; }
id FBAsk(id o, NSString *name) { SEL s = NSSelectorFromString(name); return [o respondsToSelector:s] ? ((id (*)(id, SEL))objc_msgSend)(o, s) : nil; }

@interface FBScene : UIResponder <UIWindowSceneDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation FBScene
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)o {
    if (![scene isKindOfClass:UIWindowScene.class]) return;
    _window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene]; sMain = _window;
    _window.rootViewController = FBHome(); [_window makeKeyAndVisible];
    AFTER(.3, FBShowPill((UIWindowScene *)scene));
}
@end
@interface FBApp : UIResponder <UIApplicationDelegate>
@end
@implementation FBApp
- (BOOL)application:(UIApplication *)a didFinishLaunchingWithOptions:(NSDictionary *)o { return YES; }
@end
int main(int argc, char **argv) { @autoreleasepool { return UIApplicationMain(argc, argv, nil, @"FBApp"); } }
