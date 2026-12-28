#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#define AFTER(s, ...) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((s) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ __VA_ARGS__; })

// FBRecord.m
extern BOOL FBRecording;
void FBNote(NSString *line);          // a line of our own among what moves
void FBBegin(NSUInteger most);        // at most so many characters
NSString *FBEnd(void);
NSString *FBTree(NSString *title);    // everything on the screen as it is now, with what the glass is made of

int FBSnap(NSString *folder);         // a picture of it, numbered

// FlightPill.m
void FBShowPill(UIWindowScene *scene);
void FBPillSays(NSString *text, UIColor *dot);   // nil: as usual
UIWindow *FBMainWindow(void);
UIViewController *FBTop(void);        // the page in front

// FBScreens.m
@interface FlightList : UITableViewController
@property (nonatomic, copy) NSArray<NSDictionary *> *rows;   // name, more, view, run (void (^)(UIView *))
+ (instancetype)title:(NSString *)t rows:(NSArray *)rows;
@end
UITabBarController *FBHome(void);
UIViewController *FBTabs(int n, BOOL shrinks);
UIViewController *FBNavigation(void);
UIViewController *FBToolbar(void);
UIViewController *FBLong(NSString *title);
UIViewController *FBControls(void);
UIViewController *FBButtons(void);
UIViewController *FBGlass(void);
UIViewController *FBSheet(int kind);  // 0 small, 1 half, 2 full, 3 all three
UIAlertController *FBAlert(int buttons, BOOL list);
UIMenu *FBMenu(void);
id FBAsk(id o, NSString *name);       // a method without arguments, if there is one

// FBPlay.m
void FBPlay(void);
