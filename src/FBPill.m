// The floating pill: a touch records for twelve seconds, a second one ends it sooner. Hold it to play everything.
#import "FB.h"
#define kSeconds 12

@interface FlightPillWindow : UIWindow
@end
@implementation FlightPillWindow
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e { UIView *v = [super hitTest:p withEvent:e]; return v == self || v == self.rootViewController.view ? nil : v; }
@end
@interface FlightQuiet : UIViewController   // leaves the look of the status bar to the page
@end
@implementation FlightQuiet
- (UIStatusBarStyle)preferredStatusBarStyle { return FBTop().preferredStatusBarStyle; }
@end

@interface FlightPill : NSObject
@end
static FlightPill *sPill;
@implementation FlightPill { @public FlightPillWindow *_window; UIView *_pill, *_dot; UILabel *_text; UIImpactFeedbackGenerator *_go; UINotificationFeedbackGenerator *_done; int _turn; CGPoint _from; }
- (void)say:(NSString *)t dot:(UIColor *)c { _text.text = t; _dot.backgroundColor = c; _pill.accessibilityLabel = t; _pill.layer.borderWidth = FBRecording ? 1.5 : .7; _pill.layer.borderColor = (FBRecording ? UIColor.systemRedColor : [UIColor colorWithWhite:1 alpha:.3]).CGColor; }
- (instancetype)initIn:(UIWindowScene *)scene {
    if (!(self = [super init])) return nil;
    _window = [[FlightPillWindow alloc] initWithWindowScene:scene]; _window.windowLevel = UIWindowLevelAlert + 100; _window.rootViewController = [FlightQuiet new]; _window.rootViewController.view.backgroundColor = nil;
    CGFloat W = scene.screen.bounds.size.width, top = MAX(FBMainWindow().safeAreaInsets.top, 20) + 2;
    _pill = [[UIView alloc] initWithFrame:CGRectMake(W / 2 - 56, top, 112, 36)]; _pill.backgroundColor = [UIColor colorWithWhite:0 alpha:.85]; _pill.layer.cornerRadius = 18; _pill.isAccessibilityElement = YES;
    _dot = [[UIView alloc] initWithFrame:CGRectMake(15, 12.5, 11, 11)]; _dot.layer.cornerRadius = 5.5;
    _text = [[UILabel alloc] initWithFrame:CGRectMake(33, 0, 76, 36)]; _text.textColor = UIColor.whiteColor; _text.font = [UIFont monospacedDigitSystemFontOfSize:15 weight:UIFontWeightSemibold];
    [_pill addSubview:_dot]; [_pill addSubview:_text]; [_window.rootViewController.view addSubview:_pill];
    [_pill addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapped)]];
    [_pill addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(moved:)]];
    _go = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy]; _done = [UINotificationFeedbackGenerator new];
    [self rest]; _window.hidden = NO;
    return self;
}
- (void)rest { [self say:@"Record" dot:UIColor.systemRedColor]; }
- (void)moved:(UIPanGestureRecognizer *)g {
    CGPoint p = [g translationInView:_window]; if (g.state == UIGestureRecognizerStateBegan) _from = _pill.center; CGSize z = _window.bounds.size;
    _pill.center = CGPointMake(MIN(MAX(_from.x + p.x, 60), z.width - 60), MIN(MAX(_from.y + p.y, 40), z.height - 40));
}
- (void)tapped { if (FBRecording) [self finish]; else [self start]; }
- (void)start {
    int mine = ++_turn; [_go impactOccurred]; [_done prepare]; FBBegin(300000);
    for (int i = 0; i <= kSeconds; i++) AFTER(i, if (mine != self->_turn || !FBRecording) return; if (i == kSeconds) [self finish]; else [self say:[NSString stringWithFormat:@"Stop  %d", kSeconds - i] dot:UIColor.systemRedColor]);
}
- (void)finish {
    if (_turn < 0) return;
    int mine = ++_turn;
    NSString *now = FBTree(@"at the end"), *moved = FBEnd();
    UIPasteboard.generalPasteboard.string = [moved stringByAppendingString:now];
    [_done notificationOccurred:UINotificationFeedbackTypeSuccess]; [self say:@"Copied" dot:UIColor.systemGreenColor];
    AFTER(2, if (mine == self->_turn) [self rest]);
}
@end

void FBShowPill(UIWindowScene *scene) { if (!sPill) sPill = [[FlightPill alloc] initIn:scene]; }
void FBPillSays(NSString *t, UIColor *c) { sPill->_turn++; sPill->_pill.userInteractionEnabled = t == nil; if (t) [sPill say:t dot:c]; else [sPill rest]; }
