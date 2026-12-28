// Everything by itself, light and then dark, into one file.
#import "FB.h"

static NSMutableArray<NSArray *> *sSteps; static NSMutableString *sTrees; static NSString *sFolder; static BOOL sBusy;
static void Step(NSString *name, double wait, void (^b)(void)) { [sSteps addObject:@[ name, @(wait), [b copy] ]]; }
static void Picture(NSString *name) { Step([@"picture: " stringByAppendingString:name], .1, ^{ [sTrees appendString:FBTree([NSString stringWithFormat:@"%@ (picture %d)", name, FBSnap(sFolder)])]; }); }
static void Shut(void) { Step(@"close", 1, ^{ UIViewController *t = FBTop(); if (t.presentingViewController) [t.presentingViewController dismissViewControllerAnimated:YES completion:nil]; }); }
static void Show(UIViewController *c) { [FBTop() presentViewController:c animated:YES completion:nil]; }
static void Full(UIViewController *(^make)(void)) { UIViewController *c = make(); c.modalPresentationStyle = UIModalPresentationFullScreen; Show(c); }

static id Find(UIView *v, Class c, NSString *name) {
    if ([v isKindOfClass:c] && (!name || [v.accessibilityIdentifier isEqualToString:name])) return v;
    for (UIView *k in v.subviews) { id f = Find(k, c, name); if (f) return f; }
    return nil;
}
static UITabBarController *Home(void) { return (id)FBMainWindow().rootViewController; }
static UINavigationController *Nav(void) { UIViewController *t = FBTop(); if ([t isKindOfClass:UITabBarController.class]) t = ((UITabBarController *)t).selectedViewController; return [t isKindOfClass:UINavigationController.class] ? (id)t : nil; }
static UIViewController *Find4(void) { return ((UINavigationController *)Home().viewControllers[4]).topViewController; }   // an open search is a page of its own in front
static void Scroll(CGFloat y) { UIScrollView *s = Find(Nav().topViewController.view, UIScrollView.class, nil); [s setContentOffset:CGPointMake(0, y - s.adjustedContentInset.top) animated:YES]; }

static void Steps(NSString *look) {
    #define NAME(s) [NSString stringWithFormat:@"%@, %@", s, look]
    UIUserInterfaceStyle style = [look isEqualToString:@"dark"] ? UIUserInterfaceStyleDark : UIUserInterfaceStyleLight;
    Step(NAME(@"look"), 1, ^{ FBMainWindow().overrideUserInterfaceStyle = style; Home().selectedIndex = 0; });
    Picture(NAME(@"Bars"));
    for (int i = 1; i < 5; i++) { NSString *n = @[ @"", @"Controls", @"Menus", @"Sheets", @"Search" ][i]; Step(NAME(([NSString stringWithFormat:@"tab %@", n])), 1, ^{ Home().selectedIndex = i; }); Picture(NAME(n)); }
    // search
    Step(NAME(@"search opens"), 1.4, ^{ Find4().navigationItem.searchController.active = YES; }); Picture(NAME(@"search open"));
    Step(NAME(@"search closes"), 1.2, ^{ Find4().navigationItem.searchController.active = NO; });
    // bars
    for (int n = 3; n <= 5; n++) {
        Step(NAME(([NSString stringWithFormat:@"%d tabs", n])), 1.2, ^{ Full(^{ return FBTabs(n, NO); }); }); Picture(NAME(([NSString stringWithFormat:@"%d tabs", n])));
        Step(NAME(@"next tab"), .9, ^{ ((UITabBarController *)FBTop()).selectedIndex = 1; }); Step(NAME(@"last tab"), .9, ^{ ((UITabBarController *)FBTop()).selectedIndex = n - 1; }); Shut();
    }
    Step(NAME(@"tab bar that shrinks"), 1.2, ^{ Full(^{ return FBTabs(4, YES); }); }); Picture(NAME(@"tab bar with player")); Step(NAME(@"scroll down"), 1, ^{ Scroll(700); }); Picture(NAME(@"tab bar after scrolling")); Step(NAME(@"scroll up"), 1, ^{ Scroll(0); }); Shut();
    Step(NAME(@"titles"), 1.2, ^{ Full(^{ return FBNavigation(); }); }); Picture(NAME(@"large title")); Step(NAME(@"scroll down"), 1, ^{ Scroll(400); }); Picture(NAME(@"title after scrolling")); Step(NAME(@"scroll up"), 1, ^{ Scroll(0); });
    Step(NAME(@"edit"), .9, ^{ [Nav().topViewController setEditing:YES animated:YES]; }); Picture(NAME(@"editing")); Step(NAME(@"edit done"), .9, ^{ [Nav().topViewController setEditing:NO animated:YES]; });
    Step(NAME(@"next page"), 1, ^{ FlightList *l = (id)Nav().topViewController; void (^r)(UIView *) = l.rows[0][@"run"]; r(nil); }); Picture(NAME(@"small title")); Step(NAME(@"back"), 1, ^{ [Nav() popViewControllerAnimated:YES]; }); Shut();
    Step(NAME(@"toolbar"), 1.2, ^{ Full(^{ return FBToolbar(); }); }); Picture(NAME(@"toolbar")); Shut();
    // controls
    Step(NAME(@"controls"), .8, ^{ Home().selectedIndex = 1; });
    for (int on = 1; on >= 0; on--) Step(NAME(on ? @"switch on" : @"switch off"), .8, ^{ [(UISwitch *)Find(FBMainWindow(), UISwitch.class, @"switch") setOn:on animated:YES]; });
    Step(NAME(@"slider"), .8, ^{ [(UISlider *)Find(FBMainWindow(), UISlider.class, @"slider") setValue:.8 animated:YES]; });
    Step(NAME(@"choice"), .8, ^{ UISegmentedControl *c = Find(FBMainWindow(), UISegmentedControl.class, nil); [UIView animateWithDuration:0 animations:^{ c.selectedSegmentIndex = 1; }]; });
    Step(NAME(@"buttons"), 1.2, ^{ Full(^{ return (UIViewController *)[[UINavigationController alloc] initWithRootViewController:FBButtons()]; }); }); Picture(NAME(@"buttons")); Step(NAME(@"buttons, rest"), 1, ^{ Scroll(500); }); Picture(NAME(@"buttons, rest")); Shut();
    Step(NAME(@"glass"), 1.2, ^{ Full(^{ return (UIViewController *)[[UINavigationController alloc] initWithRootViewController:FBGlass()]; }); }); Picture(NAME(@"glass")); Shut();
    // menus
    Step(NAME(@"menus"), .8, ^{ Home().selectedIndex = 2; });
    Step(NAME(@"menu opens"), 1.2, ^{ UIButton *b = Find(FBMainWindow(), UIButton.class, @"menu"); SEL s = NSSelectorFromString(@"performPrimaryAction"); if ([b respondsToSelector:s]) ((void (*)(id, SEL))objc_msgSend)(b, s); }); Picture(NAME(@"menu open"));
    Step(NAME(@"menu closes"), 1, ^{ UIButton *b = Find(FBMainWindow(), UIButton.class, @"menu"); [b.contextMenuInteraction dismissMenu]; });
    for (int n = 1; n <= 4; n++) { Step(NAME(([NSString stringWithFormat:@"alert %d", n])), 1.1, ^{ Show(FBAlert(n, NO)); }); Picture(NAME(([NSString stringWithFormat:@"alert %d", n]))); Shut(); }
    Step(NAME(@"list of choices"), 1.1, ^{ UIAlertController *a = FBAlert(3, YES); UIView *v = FBMainWindow().rootViewController.view; a.popoverPresentationController.sourceView = v; a.popoverPresentationController.sourceRect = CGRectMake(v.bounds.size.width / 2, v.bounds.size.height / 2, 1, 1); Show(a); }); Picture(NAME(@"list of choices")); Shut();
    // sheets
    Step(NAME(@"sheets"), .8, ^{ Home().selectedIndex = 3; });
    for (int i = 0; i < 3; i++) { NSString *n = @[ @"small sheet", @"half sheet", @"full sheet" ][i]; Step(NAME(n), 1.2, ^{ Show(FBSheet(i)); }); Picture(NAME(n)); Shut(); }
    Step(NAME(@"sheet, all three"), 1.2, ^{ Show(FBSheet(3)); });
    for (NSString *d in @[ UISheetPresentationControllerDetentIdentifierMedium, UISheetPresentationControllerDetentIdentifierLarge, UISheetPresentationControllerDetentIdentifierMedium ]) Step(NAME(([d hasSuffix:@"large"] ? @"sheet grows" : @"sheet to half")), 1, ^{ UISheetPresentationController *s = FBTop().sheetPresentationController; [s animateChanges:^{ s.selectedDetentIdentifier = d; }]; });
    Shut();
    Step(NAME(@"share sheet"), 2, ^{ UIActivityViewController *a = [[UIActivityViewController alloc] initWithActivityItems:@[ @"Some words" ] applicationActivities:nil]; a.popoverPresentationController.sourceView = FBMainWindow(); Show(a); }); Picture(NAME(@"share sheet")); Shut();
}

static void Finish(void) {
    NSString *all = [FBEnd() stringByAppendingString:sTrees]; sTrees = nil; sSteps = nil;
    FBMainWindow().overrideUserInterfaceStyle = UIUserInterfaceStyleUnspecified;
    [[UINotificationFeedbackGenerator new] notificationOccurred:UINotificationFeedbackTypeSuccess]; FBPillSays(nil, nil);
    UIApplication.sharedApplication.idleTimerDisabled = NO;
    [all writeToFile:[sFolder stringByAppendingPathComponent:@"moved.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    // iOS packs a folder itself when it is asked for one to upload.
    NSURL *zip = [NSURL fileURLWithPath:[sFolder stringByAppendingPathExtension:@"zip"]]; __block BOOL packed = NO;
    [[NSFileCoordinator new] coordinateReadingItemAtURL:[NSURL fileURLWithPath:sFolder] options:NSFileCoordinatorReadingForUploading error:nil byAccessor:^(NSURL *u) { [NSFileManager.defaultManager removeItemAtURL:zip error:nil]; packed = [NSFileManager.defaultManager copyItemAtURL:u toURL:zip error:nil]; }];
    UIActivityViewController *a = [[UIActivityViewController alloc] initWithActivityItems:@[ packed ? zip : [NSURL fileURLWithPath:[sFolder stringByAppendingPathComponent:@"moved.txt"]] ] applicationActivities:nil]; a.popoverPresentationController.sourceView = FBMainWindow();
    AFTER(.5, Show(a); sBusy = NO);
}
static void Next(NSUInteger i) {
    if (i >= sSteps.count) { Finish(); return; }
    NSArray *s = sSteps[i]; FBPillSays([NSString stringWithFormat:@"%d / %d", (int)i + 1, (int)sSteps.count], UIColor.systemOrangeColor);
    FBNote([@"## " stringByAppendingString:s[0]]);
    @try { ((void (^)(void))s[2])(); } @catch (NSException *e) { FBNote([@"!! " stringByAppendingString:e.reason ?: e.name]); }
    AFTER([s[1] doubleValue], Next(i + 1));
}
void FBPlay(void) {
    if (sBusy || FBRecording) return;
    sBusy = YES; sSteps = [NSMutableArray new]; sTrees = [NSMutableString new];
    sFolder = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"flightbox-ios%@", UIDevice.currentDevice.systemVersion]];
    [NSFileManager.defaultManager removeItemAtPath:sFolder error:nil]; [NSFileManager.defaultManager createDirectoryAtPath:sFolder withIntermediateDirectories:YES attributes:nil error:nil];
    Steps(@"light"); Steps(@"dark");
    UIApplication.sharedApplication.idleTimerDisabled = YES;
    [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy] impactOccurred];
    FBBegin(9000000); Next(0);
}
