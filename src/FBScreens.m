// The pages: iOS's own bars, controls, menus and sheets as they come, nothing of them drawn or changed here.
#import "FB.h"

static UIImage *Sym(NSString *n) { return [UIImage systemImageNamed:n]; }
typedef void (^Run)(UIView *);
static NSDictionary *Row(NSString *n, NSString *more, Run r) { return @{ @"name": n, @"more": more ?: @"", @"run": [r copy] }; }
static NSDictionary *With(NSString *n, UIView *v) { return @{ @"name": n, @"view": v }; }
static void Set(id o, NSString *setter, long long v) { SEL s = NSSelectorFromString(setter); if ([o respondsToSelector:s]) ((void (*)(id, SEL, long long))objc_msgSend)(o, s, v); }

// Something with colours behind the glass, the same on every phone.
@interface FlightScenery : UIView
@end
@implementation FlightScenery
+ (Class)layerClass { return CAGradientLayer.class; }
- (instancetype)initWithFrame:(CGRect)f {
    if ((self = [super initWithFrame:f])) {
        CAGradientLayer *g = (id)self.layer; g.colors = @[ (id)[UIColor colorWithRed:.16 green:.38 blue:.78 alpha:1].CGColor, (id)[UIColor colorWithRed:.95 green:.55 blue:.3 alpha:1].CGColor, (id)[UIColor colorWithRed:.12 green:.55 blue:.42 alpha:1].CGColor ];
        g.startPoint = CGPointZero; g.endPoint = CGPointMake(1, 1);
        for (int i = 0; i < 9; i++) { UIView *b = [[UIView alloc] initWithFrame:CGRectMake(20 + 120 * (i % 3), 60 + 210 * (i / 3), 84, 84)]; b.backgroundColor = [UIColor colorWithWhite:i % 2 ? 1 : 0 alpha:1]; b.layer.cornerRadius = i % 3 * 21; [self addSubview:b]; }
    }
    return self;
}
@end

// MARK: lists

@implementation FlightList
+ (instancetype)title:(NSString *)t rows:(NSArray *)rows { FlightList *l = [[self alloc] initWithStyle:UITableViewStyleInsetGrouped]; l.title = t; l.rows = rows; return l; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return _rows.count; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)i {
    NSDictionary *r = _rows[i.row]; UITableViewCell *c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
    UIListContentConfiguration *k = UIListContentConfiguration.valueCellConfiguration; k.text = r[@"name"]; k.secondaryText = r[@"more"]; c.contentConfiguration = k;
    c.accessoryView = r[@"view"]; if (r[@"run"]) c.accessoryType = UITableViewCellAccessoryDisclosureIndicator; else c.selectionStyle = UITableViewCellSelectionStyleNone;
    return c;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)i { [t deselectRowAtIndexPath:i animated:YES]; Run r = _rows[i.row][@"run"]; if (r) r([t cellForRowAtIndexPath:i]); }
- (UISwipeActionsConfiguration *)tableView:(UITableView *)t trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)i {
    UIContextualAction *a = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive title:@"Delete" handler:^(UIContextualAction *x, UIView *v, void (^done)(BOOL)) { done(NO); }], *b = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal title:@"Flag" handler:^(UIContextualAction *x, UIView *v, void (^done)(BOOL)) { done(YES); }];
    return [UISwipeActionsConfiguration configurationWithActions:@[ a, b ]];
}
- (UIContextMenuConfiguration *)tableView:(UITableView *)t contextMenuConfigurationForRowAtIndexPath:(NSIndexPath *)i point:(CGPoint)p {
    return [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil actionProvider:^UIMenu *(NSArray *s) { return FBMenu(); }];
}
@end

UIViewController *FBLong(NSString *title) {
    NSMutableArray *r = [NSMutableArray new]; for (int i = 1; i <= 60; i++) [r addObject:Row([NSString stringWithFormat:@"Row %d", i], [NSString stringWithFormat:@"%d", i * 7], ^(UIView *v) {})];
    return [FlightList title:title rows:r];
}

static void Open(UIViewController *c) { c.modalPresentationStyle = UIModalPresentationFullScreen; [FBTop() presentViewController:c animated:YES completion:nil]; }
static UIBarButtonItem *Close(void) { return [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose target:nil action:nil]; }
static UINavigationController *Page(UIViewController *c) {   // full screen, with a way back
    UIBarButtonItem *x = Close(); x.primaryAction = [UIAction actionWithTitle:@"Close" image:Sym(@"xmark") identifier:nil handler:^(UIAction *a) { [FBTop() dismissViewControllerAnimated:YES completion:nil]; }];
    if (!c.navigationItem.leftBarButtonItem) c.navigationItem.leftBarButtonItem = x;
    return [[UINavigationController alloc] initWithRootViewController:c];
}

// MARK: bars

UIViewController *FBTabs(int n, BOOL shrinks) {
    NSArray *names = @[ @"Home", @"Library", @"Radio", @"Saved", @"More" ], *syms = @[ @"house", @"square.stack", @"dot.radiowaves.left.and.right", @"bookmark", @"ellipsis" ];
    UITabBarController *t = [UITabBarController new]; NSMutableArray *a = [NSMutableArray new];
    for (int i = 0; i < n; i++) { UINavigationController *p = Page(FBLong(names[i])); p.navigationBar.prefersLargeTitles = YES; p.tabBarItem = [[UITabBarItem alloc] initWithTitle:names[i] image:Sym(syms[i]) tag:i]; if (i == 1) p.tabBarItem.badgeValue = @"3"; [a addObject:p]; }
    t.viewControllers = a;
    if (shrinks) {
        Set(t, @"setTabBarMinimizeBehavior:", 2);   // on scroll down
        Class c = NSClassFromString(@"UITabAccessory"); SEL s = NSSelectorFromString(@"initWithContentView:");   // the small player above it
        if ([c instancesRespondToSelector:s] && [t respondsToSelector:NSSelectorFromString(@"setBottomAccessory:")]) {
            UILabel *l = [UILabel new]; l.text = @"Now playing"; l.textAlignment = NSTextAlignmentCenter;
            id k = ((id (*)(id, SEL, id))objc_msgSend)([c alloc], s, l); [t setValue:k forKey:@"bottomAccessory"];
        }
    }
    return t;
}

UIViewController *FBNavigation(void) {
    FlightList *l = (FlightList *)FBLong(@"Large Title"); UINavigationController *n = Page(l); n.navigationBar.prefersLargeTitles = YES;
    UIBarButtonItem *more = [[UIBarButtonItem alloc] initWithImage:Sym(@"ellipsis") menu:FBMenu()], *add = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:nil action:nil];
    l.navigationItem.rightBarButtonItems = @[ l.editButtonItem, more, add ];
    __weak UINavigationController *w = n; NSMutableArray *r = [l.rows mutableCopy];
    [r insertObject:Row(@"Next page", @"small title", ^(UIView *v) {
        FlightList *x = (FlightList *)FBLong(@"Next"); x.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
        UIBarButtonItem *done = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:nil action:nil]; done.style = UIBarButtonItemStyleDone;
        x.navigationItem.rightBarButtonItems = @[ done, [[UIBarButtonItem alloc] initWithTitle:@"Text" style:UIBarButtonItemStylePlain target:nil action:nil] ];
        [w pushViewController:x animated:YES];
    }) atIndex:0]; l.rows = r;
    return n;
}

UIViewController *FBToolbar(void) {
    UIViewController *l = FBLong(@"Toolbar"); UINavigationController *n = Page(l); NSMutableArray *a = [NSMutableArray new]; NSArray *s = @[ @"square.and.arrow.up", @"bookmark", @"folder", @"trash", @"ellipsis.circle" ];
    for (int i = 0; i < 5; i++) { if (i) [a addObject:[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil]]; [a addObject:i == 4 ? [[UIBarButtonItem alloc] initWithImage:Sym(s[i]) menu:FBMenu()] : [[UIBarButtonItem alloc] initWithImage:Sym(s[i]) style:UIBarButtonItemStylePlain target:nil action:nil]]; }
    l.toolbarItems = a; n.toolbarHidden = NO;
    return n;
}

// MARK: controls

static NSString *kSwitch = @"switch", *kSlider = @"slider";
UIViewController *FBControls(void) {
    UISwitch *a = [UISwitch new], *b = [UISwitch new]; b.on = YES; b.onTintColor = UIColor.systemOrangeColor; a.accessibilityIdentifier = kSwitch;
    UISlider *s = [[UISlider alloc] initWithFrame:CGRectMake(0, 0, 190, 34)], *q = [[UISlider alloc] initWithFrame:CGRectMake(0, 0, 190, 34)]; s.value = .4; s.accessibilityIdentifier = kSlider; q.value = .7; q.minimumValueImage = Sym(@"sun.min"); q.maximumValueImage = Sym(@"sun.max");
    UIStepper *st = [UIStepper new]; UIPageControl *p = [UIPageControl new]; p.numberOfPages = 5; p.currentPage = 1; p.pageIndicatorTintColor = UIColor.tertiaryLabelColor; p.currentPageIndicatorTintColor = UIColor.labelColor; [p sizeToFit];
    UIProgressView *g = [[UIProgressView alloc] initWithFrame:CGRectMake(0, 0, 150, 6)]; g.progress = .6; UIActivityIndicatorView *w = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium]; [w startAnimating];
    NSMutableArray *r = [@[ With(@"Switch", a), With(@"Switch, colour", b), With(@"Slider", s), With(@"Slider, pictures", q), With(@"Stepper", st) ] mutableCopy];
    for (int n = 2; n <= 4; n++) { UISegmentedControl *c = [[UISegmentedControl alloc] initWithItems:[@[ @"One", @"Two", @"Three", @"Four" ] subarrayWithRange:NSMakeRange(0, n)]]; c.selectedSegmentIndex = 0; c.frame = CGRectMake(0, 0, 62 * n, 32); [r addObject:With([NSString stringWithFormat:@"%d", n], c)]; }
    [r addObjectsFromArray:@[ With(@"Page dots", p), With(@"Progress", g), With(@"Waiting", w) ]];
    UIDatePicker *d = [UIDatePicker new]; d.preferredDatePickerStyle = UIDatePickerStyleCompact; [d sizeToFit]; UIColorWell *k = [[UIColorWell alloc] initWithFrame:CGRectMake(0, 0, 32, 32)]; k.selectedColor = UIColor.systemTealColor;
    [r addObjectsFromArray:@[ With(@"Date", d), With(@"Colour", k), Row(@"Buttons: all kinds", nil, ^(UIView *v) { Open(Page(FBButtons())); }), Row(@"Clear and tinted glass", nil, ^(UIView *v) { Open(Page(FBGlass())); }) ]];
    return [FlightList title:@"Controls" rows:r];
}

static UIViewController *Stack(NSString *title, NSArray<UIView *> *all, BOOL scenery) {
    UIViewController *c = [UIViewController new]; c.title = title; c.view.backgroundColor = UIColor.systemBackgroundColor;
    if (scenery) { FlightScenery *s = [[FlightScenery alloc] initWithFrame:c.view.bounds]; s.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight; [c.view addSubview:s]; }
    UIScrollView *v = [[UIScrollView alloc] initWithFrame:c.view.bounds]; v.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight; v.alwaysBounceVertical = YES; [c.view addSubview:v];
    UIStackView *k = [[UIStackView alloc] initWithArrangedSubviews:all]; k.axis = UILayoutConstraintAxisVertical; k.spacing = 14; k.alignment = UIStackViewAlignmentCenter; k.translatesAutoresizingMaskIntoConstraints = NO; [v addSubview:k];
    [NSLayoutConstraint activateConstraints:@[ [k.topAnchor constraintEqualToAnchor:v.contentLayoutGuide.topAnchor constant:20], [k.bottomAnchor constraintEqualToAnchor:v.contentLayoutGuide.bottomAnchor constant:-20], [k.centerXAnchor constraintEqualToAnchor:v.frameLayoutGuide.centerXAnchor], [v.contentLayoutGuide.widthAnchor constraintEqualToAnchor:v.frameLayoutGuide.widthAnchor] ]];
    return c;
}
UIViewController *FBButtons(void) {
    NSMutableArray *a = [NSMutableArray new];
    for (NSString *n in @[ @"plain", @"gray", @"tinted", @"filled", @"borderless", @"bordered", @"borderedTinted", @"borderedProminent", @"glass", @"prominentGlass", @"clearGlass", @"prominentClearGlass" ]) {
        SEL s = NSSelectorFromString([n stringByAppendingString:@"ButtonConfiguration"]); if (![UIButtonConfiguration respondsToSelector:s]) continue;
        for (int i = 0; i < 2; i++) { UIButtonConfiguration *c = ((id (*)(id, SEL))objc_msgSend)(UIButtonConfiguration.class, s); c.title = i ? nil : n; c.image = Sym(@"star"); c.imagePadding = 6; if (i) c.cornerStyle = UIButtonConfigurationCornerStyleCapsule; [a addObject:[UIButton buttonWithConfiguration:c primaryAction:nil]]; }
    }
    return Stack(@"Buttons", a, YES);
}
UIViewController *FBGlass(void) {
    NSMutableArray *a = [NSMutableArray new]; Class g = NSClassFromString(@"UIGlassEffect"); SEL make = NSSelectorFromString(@"effectWithStyle:");
    for (int i = 0; i < 6; i++) {   // regular, clear; each plain, with a colour, and one that answers to touches
        UIVisualEffect *e = nil;
        if ([g respondsToSelector:make]) { e = ((id (*)(id, SEL, long long))objc_msgSend)(g, make, i % 2); if (i / 2 == 1) [e setValue:[UIColor.systemTealColor colorWithAlphaComponent:.6] forKey:@"tintColor"]; if (i / 2 == 2) Set(e, @"setInteractive:", 1); }
        else e = [UIBlurEffect effectWithStyle:i % 2 ? UIBlurEffectStyleSystemUltraThinMaterial : UIBlurEffectStyleSystemMaterial];
        UIVisualEffectView *v = [[UIVisualEffectView alloc] initWithEffect:e]; UILabel *l = [UILabel new]; l.text = [NSString stringWithFormat:@"%@%@", i % 2 ? @"clear" : @"regular", @[ @"", @", colour", @", touch" ][i / 2]]; l.textAlignment = NSTextAlignmentCenter; l.frame = CGRectMake(0, 0, 240, 74); [v.contentView addSubview:l];
        v.layer.cornerRadius = 26; v.layer.cornerCurve = kCACornerCurveContinuous; if (!g) v.clipsToBounds = YES;
        [v.widthAnchor constraintEqualToConstant:240].active = YES; [v.heightAnchor constraintEqualToConstant:74].active = YES; [a addObject:v];
    }
    return Stack(@"Glass", a, YES);
}

// MARK: menus

UIMenu *FBMenu(void) {
    UIAction *(^act)(NSString *, NSString *) = ^(NSString *t, NSString *s) { return [UIAction actionWithTitle:t image:s ? Sym(s) : nil identifier:nil handler:^(UIAction *a) {}]; };
    UIAction *on = act(@"Chosen", nil), *del = act(@"Delete", @"trash"); on.state = UIMenuElementStateOn; del.attributes = UIMenuElementAttributesDestructive; UIAction *off = act(@"Not now", @"moon"); off.attributes = UIMenuElementAttributesDisabled;
    UIMenu *in = [UIMenu menuWithTitle:@"More" image:Sym(@"folder") identifier:nil options:0 children:@[ act(@"First", nil), act(@"Second", nil), act(@"Third", nil) ]];
    return [UIMenu menuWithTitle:@"" children:@[ act(@"Copy", @"doc.on.doc"), act(@"Share", @"square.and.arrow.up"), in, [UIMenu menuWithTitle:@"" image:nil identifier:nil options:UIMenuOptionsDisplayInline children:@[ on, off ]], [UIMenu menuWithTitle:@"" image:nil identifier:nil options:UIMenuOptionsDisplayInline children:@[ del ]] ]];
}
UIAlertController *FBAlert(int n, BOOL list) {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:list ? nil : @"A Title" message:@"Some words under it." preferredStyle:list ? UIAlertControllerStyleActionSheet : UIAlertControllerStyleAlert];
    if (n > 1) [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]]; if (n > 2) [a addAction:[UIAlertAction actionWithTitle:@"Delete" style:UIAlertActionStyleDestructive handler:nil]];
    if (n == 4) [a addTextFieldWithConfigurationHandler:^(UITextField *f) { f.placeholder = @"Name"; }];
    return a;
}
static void Ask(UIAlertController *a, UIView *from) { a.popoverPresentationController.sourceView = from; a.popoverPresentationController.sourceRect = from.bounds; [FBTop() presentViewController:a animated:YES completion:nil]; }
static UIButton *MenuButton(NSString *t) {
    UIButtonConfiguration *c = UIButtonConfiguration.grayButtonConfiguration; c.title = t; UIButton *b = [UIButton buttonWithConfiguration:c primaryAction:nil]; b.menu = FBMenu(); b.showsMenuAsPrimaryAction = YES; b.accessibilityIdentifier = @"menu"; [b sizeToFit]; return b;
}
static UIViewController *Menus(void) {
    UITextField *f = [[UITextField alloc] initWithFrame:CGRectMake(0, 0, 170, 34)]; f.text = @"Hold these words"; f.borderStyle = UITextBorderStyleRoundedRect;
    UIButton *pick = MenuButton(@"One"); pick.changesSelectionAsPrimaryAction = YES; pick.accessibilityIdentifier = nil; NSMutableArray *k = [NSMutableArray new]; for (NSString *t in @[ @"One", @"Two", @"Three" ]) [k addObject:[UIAction actionWithTitle:t image:nil identifier:nil handler:^(UIAction *a) {}]]; pick.menu = [UIMenu menuWithChildren:k];
    return [FlightList title:@"Menus" rows:@[ With(@"Button with a menu", MenuButton(@"Menu")), With(@"Choose one", pick), With(@"Copy / Paste menu", f), Row(@"Hold this row", @"a menu", ^(UIView *v) {}),
        Row(@"Alert, 1 button", nil, ^(UIView *v) { Ask(FBAlert(1, NO), v); }), Row(@"Alert, 2 buttons", nil, ^(UIView *v) { Ask(FBAlert(2, NO), v); }), Row(@"Alert, 3 buttons", nil, ^(UIView *v) { Ask(FBAlert(3, NO), v); }), Row(@"Alert with a field", nil, ^(UIView *v) { Ask(FBAlert(4, NO), v); }), Row(@"List of choices", nil, ^(UIView *v) { Ask(FBAlert(3, YES), v); }) ]];
}

// MARK: sheets

UIViewController *FBSheet(int kind) {
    UIViewController *l = FBLong(@[ @"Small", @"Half", @"Full", @"All Three" ][kind]); UINavigationController *n = Page(l); n.modalPresentationStyle = UIModalPresentationPageSheet;
    l.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:nil action:nil];
    UISheetPresentationController *s = n.sheetPresentationController; s.prefersGrabberVisible = YES; id small = UISheetPresentationControllerDetent.mediumDetent;
    if (@available(iOS 16.0, *)) small = [UISheetPresentationControllerDetent customDetentWithIdentifier:@"small" resolver:^CGFloat(id<UISheetPresentationControllerDetentResolutionContext> c) { return 180; }];
    s.detents = kind == 0 ? @[ small ] : kind == 1 ? @[ UISheetPresentationControllerDetent.mediumDetent ] : kind == 2 ? @[ UISheetPresentationControllerDetent.largeDetent ] : @[ small, UISheetPresentationControllerDetent.mediumDetent, UISheetPresentationControllerDetent.largeDetent ];
    return n;
}
@interface FlightPop : NSObject <UIPopoverPresentationControllerDelegate>
@end
@implementation FlightPop
- (UIModalPresentationStyle)adaptivePresentationStyleForPresentationController:(UIPresentationController *)c traitCollection:(UITraitCollection *)t { return UIModalPresentationNone; }
@end
static UIViewController *Sheets(void) {
    static FlightPop *pop; if (!pop) pop = [FlightPop new];
    NSMutableArray *r = [NSMutableArray new]; NSArray *n = @[ @"Small sheet", @"Half sheet", @"Full sheet", @"Sheet with all three" ];
    for (int i = 0; i < 4; i++) [r addObject:Row(n[i], nil, ^(UIView *v) { [FBTop() presentViewController:FBSheet(i) animated:YES completion:nil]; })];
    [r addObject:Row(@"Share sheet", nil, ^(UIView *v) { UIActivityViewController *a = [[UIActivityViewController alloc] initWithActivityItems:@[ @"Some words to share" ] applicationActivities:nil]; a.popoverPresentationController.sourceView = v; [FBTop() presentViewController:a animated:YES completion:nil]; })];
    [r addObject:Row(@"Pop-over", nil, ^(UIView *v) { UIViewController *c = [UIViewController new]; c.preferredContentSize = CGSizeMake(220, 140); c.modalPresentationStyle = UIModalPresentationPopover; c.popoverPresentationController.sourceView = v; c.popoverPresentationController.sourceRect = CGRectMake(v.bounds.size.width - 40, 0, 20, v.bounds.size.height); c.popoverPresentationController.delegate = pop; [FBTop() presentViewController:c animated:YES completion:nil]; })];
    [r addObject:Row(@"Colours", nil, ^(UIView *v) { [FBTop() presentViewController:[UIColorPickerViewController new] animated:YES completion:nil]; })];
    return [FlightList title:@"Sheets" rows:r];
}

// MARK: the app itself

static UIViewController *Bars(void) {
    NSMutableArray *r = [@[ Row(@"Play All", @"by itself", ^(UIView *v) { FBPlay(); }) ] mutableCopy];
    for (int n = 3; n <= 5; n++) [r addObject:Row([NSString stringWithFormat:@"Tab bar, %d tabs", n], nil, ^(UIView *v) { Open(FBTabs(n, NO)); })];
    [r addObjectsFromArray:@[ Row(@"Tab bar that shrinks", nil, ^(UIView *v) { Open(FBTabs(4, YES)); }), Row(@"Titles and their buttons", nil, ^(UIView *v) { Open(FBNavigation()); }), Row(@"Toolbar, 5 buttons", nil, ^(UIView *v) { Open(FBToolbar()); }),
        Row(@"Light or dark", nil, ^(UIView *v) { UIWindow *w = FBMainWindow(); w.overrideUserInterfaceStyle = w.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark ? UIUserInterfaceStyleLight : UIUserInterfaceStyleDark; }) ]];
    return [FlightList title:@"Bars" rows:r];
}
UITabBarController *FBHome(void) {
    UITabBarController *t = [UITabBarController new]; NSMutableArray *a = [NSMutableArray new]; UIViewController *find = FBLong(@"Search");
    UISearchController *s = [[UISearchController alloc] initWithSearchResultsController:nil]; s.obscuresBackgroundDuringPresentation = NO; s.searchBar.scopeButtonTitles = @[ @"All", @"Some" ]; find.navigationItem.searchController = s; find.navigationItem.hidesSearchBarWhenScrolling = NO; find.definesPresentationContext = YES;
    NSArray *pages = @[ Bars(), FBControls(), Menus(), Sheets(), find ], *syms = @[ @"menubar.dock.rectangle", @"switch.2", @"filemenu.and.selection", @"rectangle.bottomthird.inset.filled", @"magnifyingglass" ];
    for (int i = 0; i < 5; i++) { UIViewController *c = pages[i]; UINavigationController *n = [[UINavigationController alloc] initWithRootViewController:c]; n.navigationBar.prefersLargeTitles = YES; n.tabBarItem = [[UITabBarItem alloc] initWithTitle:c.title image:Sym(syms[i]) tag:i]; [a addObject:n]; }
    t.viewControllers = a;
    return t;
}
