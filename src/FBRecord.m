// Writes down everything that moves, comes, goes, fades or changes its colour or glass: layer by layer, because the
// glass of iOS 26 and later is made of layers without a view. Only this app is seen, there is nothing private in it.
#import "FB.h"

BOOL FBRecording;
static NSMutableString *sText; static CFTimeInterval sBegan; static NSUInteger sMost; static int sLines;
void FBNote(NSString *line) {
    if (!FBRecording || sText.length > sMost) return;
    [sText appendFormat:@"%.0f %@\n", (CACurrentMediaTime() - sBegan) * 1000, line]; sLines++;
}

static NSString *N(CGFloat x) { return [NSString stringWithFormat:fabs(x - round(x)) < .05 ? @"%.0f" : @"%.1f", x]; }
static uint32_t Pack(CGColorRef c) {
    if (!c) return 0;
    size_t n = CGColorGetNumberOfComponents(c); const CGFloat *k = CGColorGetComponents(c); if (!k || n < 2) return 1;
    CGFloat q[4] = { k[0], n >= 4 ? k[1] : k[0], n >= 4 ? k[2] : k[0], k[n - 1] }; uint32_t v = 0;
    for (int i = 0; i < 4; i++) v = v << 8 | (uint32_t)lround(MIN(MAX(q[i], 0), 1) * 255);
    return q[3] < .004 ? 0 : v;
}
static BOOL Far(uint32_t a, uint32_t b) { for (int i = 0; i < 32; i += 8) if (abs((int)(a >> i & 255) - (int)(b >> i & 255)) > 3) return YES; return NO; }
static NSString *Hex(uint32_t c) { return c ? [NSString stringWithFormat:@"#%08x", c] : @"none"; }

// The numbers of a filter: those of the kinds Core Animation has.
static NSString *Filter(id f) {
    if (![f respondsToSelector:NSSelectorFromString(@"name")]) return [f description];
    NSMutableString *s = [NSMutableString stringWithFormat:@"%@", [f valueForKey:@"name"]]; id type = FBAsk(f, @"type"); if (type && ![type isEqual:[f valueForKey:@"name"]]) [s appendFormat:@"/%@", type];
    static NSArray *keys; if (!keys) keys = @[ @"inputRadius", @"inputAmount", @"inputScale", @"inputHeight", @"inputAngle", @"inputBias", @"inputBleedAmount", @"inputRefractionAmount", @"inputRefractionHeight", @"inputDepth", @"inputColor", @"inputColor0", @"inputColor1", @"inputColorMatrix", @"inputValues", @"inputReversed", @"inputQuality", @"inputNormalizeEdges", @"inputWhitePoint", @"inputBlackPoint" ];
    NSMutableArray *all = [keys mutableCopy]; id more = FBAsk(f, @"inputKeys"); if ([more isKindOfClass:NSArray.class]) for (id k in more) if (![all containsObject:k]) [all addObject:k];
    for (NSString *k in all) @try {
        id v = [f valueForKey:k]; if (!v) continue;
        NSString *d = CFGetTypeID((__bridge CFTypeRef)v) == CGColorGetTypeID() ? Hex(Pack((__bridge CGColorRef)v)) : [[v description] stringByReplacingOccurrencesOfString:@"\n" withString:@" "];
        if (d.length > 420) d = [d substringToIndex:420];
        [s appendFormat:@" %@=%@", [k hasPrefix:@"input"] ? [k substringFromIndex:5] : k, d];
    } @catch (NSException *e) {}
    return s;
}
static NSString *Effects(CALayer *l) {
    NSMutableString *s = nil;
    if (l.compositingFilter || l.filters.count || l.backgroundFilters.count || l.mask) {
        s = [NSMutableString new];
        if (l.compositingFilter) [s appendFormat:@" mix{%@}", [l.compositingFilter isKindOfClass:NSString.class] ? l.compositingFilter : Filter(l.compositingFilter)];
        for (id f in l.filters) [s appendFormat:@" {%@}", Filter(f)];
        for (id f in l.backgroundFilters) [s appendFormat:@" behind{%@}", Filter(f)];
        if (l.mask) [s appendFormat:@" mask{%@ %@}", l.mask.class, NSStringFromCGRect(l.mask.frame)];
    }
    return s;
}
// What only this kind of layer has (backdrops, the shapes and light of the glass).
static NSString *Own(CALayer *l) {
    static NSMutableDictionary<NSString *, NSArray *> *known; if (!known) known = [NSMutableDictionary new];
    NSString *k = NSStringFromClass(l.class); NSArray *names = known[k];
    if (!names) {
        NSMutableArray *a = [NSMutableArray new];
        for (Class c = l.class; c && c != CALayer.class && c != NSObject.class; c = class_getSuperclass(c)) {
            unsigned n = 0; objc_property_t *p = class_copyPropertyList(c, &n);
            for (unsigned i = 0; i < n; i++) { const char *t = property_getAttributes(p[i]); if (t && t[1] != '@' ? strchr("dfiIqQBcC{", t[1]) != NULL : t && (strstr(t, "NSNumber") || strstr(t, "NSString") || strstr(t, "NSArray") || strstr(t, "Effect"))) [a addObject:@(property_getName(p[i]))]; }
            free(p);
        }
        names = known[k] = [a subarrayWithRange:NSMakeRange(0, MIN(a.count, 40))];
    }
    if (!names.count || [l isKindOfClass:CATextLayer.class]) return @"";
    NSMutableString *s = [NSMutableString new];
    for (NSString *n in names) @try {
        id v = [l valueForKey:n]; if (!v || ([v isKindOfClass:NSNumber.class] && [v doubleValue] == 0)) continue;
        NSString *d = [[v description] stringByReplacingOccurrencesOfString:@"\n" withString:@" "]; if (d.length > 160) d = [d substringToIndex:160];
        [s appendFormat:@" %@=%@", n, d];
        if (![v isKindOfClass:NSNumber.class] && ![v isKindOfClass:NSString.class] && ![v isKindOfClass:NSArray.class] && ![v isKindOfClass:NSValue.class]) {   // an effect: one step deeper
            unsigned c = 0; objc_property_t *p = class_copyPropertyList([v class], &c);
            for (unsigned i = 0; i < c && i < 24; i++) @try { NSString *q = @(property_getName(p[i])); id w = [v valueForKey:q]; if (w) { NSString *e = [[w description] stringByReplacingOccurrencesOfString:@"\n" withString:@" "]; [s appendFormat:@" %@.%@=%@", n, q, e.length > 90 ? [e substringToIndex:90] : e]; } } @catch (NSException *e) {}
            free(p);
        }
    } @catch (NSException *e) {}
    return s.length ? [NSString stringWithFormat:@" own[%@ ]", s] : @"";
}

static NSString *Kind(CALayer *l) {
    id d = l.delegate; NSString *k = NSStringFromClass(l.class);
    if (![d isKindOfClass:UIView.class]) return k;
    return [k isEqualToString:@"CALayer"] ? NSStringFromClass([d class]) : [NSString stringWithFormat:@"%@/%@", NSStringFromClass([d class]), k];
}
static NSString *Written(CALayer *l) {
    id d = l.delegate; NSString *t = [d isKindOfClass:UILabel.class] ? ((UILabel *)d).text : [d isKindOfClass:UITextField.class] ? ((UITextField *)d).placeholder : nil;
    if ([d isKindOfClass:UIImageView.class] && ((UIImageView *)d).image.isSymbolImage) @try { t = [@"symbol " stringByAppendingString:[((UIImageView *)d).image.imageAsset valueForKey:@"assetName"] ?: @"?"]; } @catch (NSException *e) {}
    return t.length > 50 ? [t substringToIndex:50] : t;
}
static uint32_t Ink(CALayer *l) {
    id d = l.delegate;
    if ([d isKindOfClass:UILabel.class]) return Pack(((UILabel *)d).textColor.CGColor);
    if ([d isKindOfClass:UIImageView.class]) return Pack(((UIImageView *)d).tintColor.CGColor);
    if ([l isKindOfClass:CAShapeLayer.class]) return Pack(((CAShapeLayer *)l).fillColor);
    return 0;
}
static BOOL Ours(CALayer *l) { return [l.delegate isKindOfClass:UIWindow.class] && [NSStringFromClass([l.delegate class]) hasPrefix:@"FlightPill"]; }

static NSArray<UIWindow *> *Windows(void) {
    SEL s = NSSelectorFromString(@"allWindowsIncludingInternalWindows:onlyVisibleWindows:");
    if ([UIWindow respondsToSelector:s]) return ((NSArray *(*)(id, SEL, BOOL, BOOL))objc_msgSend)(UIWindow.class, s, YES, YES);
    NSMutableArray *a = [NSMutableArray new];
    for (UIScene *c in UIApplication.sharedApplication.connectedScenes) if ([c isKindOfClass:UIWindowScene.class]) [a addObjectsFromArray:((UIWindowScene *)c).windows];
    return a;
}

// ------------------------------------------------------------ as it is now ---

static void Tree(CALayer *l, int deep, NSMutableString *o, int *left) {
    if (deep > 60 || (*left)-- <= 0 || Ours(l)) return;
    CGRect f = l.frame; uint32_t back = Pack(l.backgroundColor), line = l.borderWidth > 0 ? Pack(l.borderColor) : 0, ink = Ink(l);
    [o appendFormat:@"%*s%@ {%@ %@ %@ %@}", deep, "", Kind(l), N(f.origin.x), N(f.origin.y), N(f.size.width), N(f.size.height)];
    if (l.opacity < .995) [o appendFormat:@" a%.2f", l.opacity];
    if (l.hidden) [o appendString:@" hidden"];
    if (l.cornerRadius > 0) [o appendFormat:@" r%@%@", N(l.cornerRadius), [l.cornerCurve isEqualToString:kCACornerCurveContinuous] ? @"c" : @""];
    if (l.masksToBounds) [o appendString:@" clips"];
    if (back) [o appendFormat:@" back %@", Hex(back)];
    if (ink) [o appendFormat:@" colour %@", Hex(ink)];
    if (line) [o appendFormat:@" border %.2f %@", l.borderWidth, Hex(line)];
    if (l.shadowOpacity > 0) [o appendFormat:@" shadow %.2f r%@ %@ %@", l.shadowOpacity, N(l.shadowRadius), NSStringFromCGSize(l.shadowOffset), Hex(Pack(l.shadowColor))];
    if (!CATransform3DIsIdentity(l.transform)) [o appendFormat:@" moved %.3f %.3f %@ %@", l.transform.m11, l.transform.m22, N(l.transform.m41), N(l.transform.m42)];
    if ([l isKindOfClass:CAGradientLayer.class]) { [o appendString:@" gradient"]; for (id c in ((CAGradientLayer *)l).colors) [o appendFormat:@" %@", Hex(Pack((__bridge CGColorRef)c))]; [o appendFormat:@" at %@", [((CAGradientLayer *)l).locations componentsJoinedByString:@" "] ?: @"-"]; }
    [o appendString:Effects(l) ?: @""]; [o appendString:Own(l)];
    if ([l.delegate isKindOfClass:UILabel.class]) { UIFont *q = ((UILabel *)l.delegate).font; [o appendFormat:@" font %@ %.1f", q.fontName, q.pointSize]; }
    if (Written(l)) [o appendFormat:@" \"%@\"", Written(l)];
    [o appendString:@"\n"];
    for (CALayer *k in l.sublayers.copy) Tree(k, deep + 1, o, left);
}
NSString *FBTree(NSString *title) {
    NSMutableString *o = [NSMutableString stringWithFormat:@"\n==== %@, %@\n", title, UITraitCollection.currentTraitCollection.userInterfaceStyle == UIUserInterfaceStyleDark || FBMainWindow().overrideUserInterfaceStyle == UIUserInterfaceStyleDark ? @"dark" : @"light"]; int left = 1500;
    for (UIWindow *w in Windows()) if (!Ours(w.layer)) @try { Tree(w.layer, 0, o, &left); } @catch (NSException *e) { [o appendFormat:@"%@\n", e.reason]; }
    return o;
}

int FBSnap(NSString *folder) {
    static int n; static NSString *was; if (![was isEqualToString:folder] || ![NSFileManager.defaultManager contentsOfDirectoryAtPath:folder error:nil].count) { n = 0; was = folder; }
    n++;
    UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithBounds:FBMainWindow().windowScene.screen.bounds];
    NSArray *all = [Windows() sortedArrayWithOptions:NSSortStable usingComparator:^NSComparisonResult(UIWindow *a, UIWindow *b) { return a.windowLevel < b.windowLevel ? NSOrderedAscending : a.windowLevel > b.windowLevel ? NSOrderedDescending : NSOrderedSame; }];
    NSData *d = [r JPEGDataWithCompressionQuality:.85 actions:^(UIGraphicsImageRendererContext *c) { for (UIWindow *w in all) if (!Ours(w.layer) && !w.hidden) [w drawViewHierarchyInRect:w.frame afterScreenUpdates:NO]; }];
    [d writeToFile:[folder stringByAppendingPathComponent:[NSString stringWithFormat:@"%03d.jpg", n]] atomically:YES];
    return n;
}

// -------------------------------------------------------------- what moves ---

@interface FlightSeen : NSObject { @public int number, scan; CGRect frame; CGPoint origin; float alpha, round, shade; BOOL hidden, closed, live, named; NSString *kind, *text, *way; uint32_t back, ink, line; }
@property (nonatomic, weak) FlightSeen *parent;
@end
@implementation FlightSeen
@end
static NSMapTable<CALayer *, FlightSeen *> *sKnown; static NSMutableSet<FlightSeen *> *sLive; static int sNumber, sScan, sLeft; static CADisplayLink *sLink;

static NSString *Name(FlightSeen *s) {
    if (s->named) return [NSString stringWithFormat:@"%d", s->number];
    s->named = YES; NSMutableString *n = [NSMutableString stringWithFormat:@"%d=%@", s->number, s->kind]; int i = 0;
    if (s->text) [n appendFormat:@" \"%@\"", s->text];
    for (FlightSeen *p = s.parent; p && i < 4; p = p.parent, i++) { [n appendFormat:@"<%@", p->named ? [NSString stringWithFormat:@"%d", p->number] : p->kind]; if (p->named) break; }
    return n;
}
static void Look(CALayer *l, FlightSeen *parent, BOOL first, BOOL fresh, int deep, NSMutableArray *out) {
    if (deep > 60 || sLeft-- <= 0 || Ours(l)) return;
    CALayer *p = l.presentationLayer ?: l;
    CGRect f = p.frame; CGPoint o = p.bounds.origin; float a = p.opacity, r = p.cornerRadius, shade = p.shadowOpacity; BOOL h = p.hidden;
    uint32_t back = Pack(p.backgroundColor), ink = Ink(l), line = p.borderWidth > 0 ? Pack(p.borderColor) : 0; NSString *way = Effects(p), *text = Written(l);
    FlightSeen *s = [sKnown objectForKey:l]; BOOL is = NO;
    if (!s) { s = [FlightSeen new]; s->number = ++sNumber; s->kind = Kind(l); s->live = is = YES; [sKnown setObject:s forKey:l]; [sLive addObject:s]; }
    else if (!s->live) { s->live = is = YES; [sLive addObject:s]; }
    s.parent = parent;
    if (is) {
        s->text = text;
        if (!first && !fresh) [out addObject:[NSString stringWithFormat:@"+%@ at %@ %@ %@x%@ a%.2f r%@%@%@", Name(s), N(f.origin.x), N(f.origin.y), N(f.size.width), N(f.size.height), h ? 0 : a, N(r), back ? [@" back " stringByAppendingString:Hex(back)] : @"", way ?: @""]];
        fresh = YES;
    } else {
        NSMutableString *c = [NSMutableString new];
        #define MOVED(now, old, word) if (fabs(now - old) >= .3) [c appendFormat:@" " word "%@", N(now)]; else now = old;
        MOVED(f.origin.x, s->frame.origin.x, "x") MOVED(f.origin.y, s->frame.origin.y, "y") MOVED(f.size.width, s->frame.size.width, "w") MOVED(f.size.height, s->frame.size.height, "h") MOVED(r, s->round, "r")
        if (hypot(o.x - s->origin.x, o.y - s->origin.y) >= .3) [c appendFormat:@" scrolled %@,%@", N(o.x), N(o.y)]; else o = s->origin;
        if (fabsf(a - s->alpha) >= .015) [c appendFormat:@" a%.2f", a]; else a = s->alpha;
        if (fabsf(shade - s->shade) >= .02) [c appendFormat:@" shadow %.2f", shade]; else shade = s->shade;
        if (h != s->hidden) [c appendString:h ? @" hidden" : @" shown"];
        if (Far(back, s->back)) [c appendFormat:@" back %@", Hex(back)]; else back = s->back;
        if (Far(ink, s->ink)) [c appendFormat:@" colour %@", Hex(ink)]; else ink = s->ink;
        if (Far(line, s->line)) [c appendFormat:@" border %@", Hex(line)]; else line = s->line;
        if (way != s->way && ![way isEqualToString:s->way]) [c appendFormat:@" effects%@", way ?: @" none"];
        if (text != s->text && ![text isEqualToString:s->text]) [c appendFormat:@" \"%@\"", text ?: @""];
        if (c.length) [out addObject:[Name(s) stringByAppendingString:c]];
    }
    s->frame = f; s->origin = o; s->alpha = a; s->round = r; s->shade = shade; s->hidden = h; s->back = back; s->ink = ink; s->line = line; s->way = way; s->text = text; s->scan = sScan;
    s->closed = h || a < .01;
    if (s->closed) return;
    for (CALayer *k in l.sublayers.copy) Look(k, s, first, fresh, deep + 1, out);
}

@interface FlightTick : NSObject
@end
@implementation FlightTick
+ (void)tick:(CADisplayLink *)link {
    static int wait; if (sScan && wait-- > 0) return;
    CFTimeInterval t = CACurrentMediaTime(); BOOL first = !sScan++; sLeft = 5000;
    @autoreleasepool { @try {
        NSMutableArray *out = [NSMutableArray new];
        for (UIWindow *w in Windows()) Look(w.layer, nil, first, NO, 0, out);
        if (sLeft > 0) for (FlightSeen *s in sLive.allObjects) if (s->scan != sScan) {
            FlightSeen *p = s.parent;
            if (p && p->scan == sScan && p->closed) continue;
            s->live = NO; [sLive removeObject:s];
            if (!p || p->scan == sScan) [out addObject:[@"-" stringByAppendingString:Name(s)]];
        }
        if (out.count) FBNote([out componentsJoinedByString:@"; "]);
    } @catch (NSException *e) {} }
    wait = (int)((CACurrentMediaTime() - t) * 1000 / 8);   // it must not make the animations stutter that it measures
}
@end

void FBBegin(NSUInteger most) {
    if (FBRecording) return;
    sText = [NSMutableString new]; sMost = most; sLines = 0; sBegan = CACurrentMediaTime(); sKnown = [NSMapTable weakToStrongObjectsMapTable]; sLive = [NSMutableSet new]; sNumber = sScan = 0; FBRecording = YES;
    sLink = [CADisplayLink displayLinkWithTarget:FlightTick.class selector:@selector(tick:)]; [sLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}
NSString *FBEnd(void) {
    if (!FBRecording) return @"";
    [sLink invalidate]; sLink = nil; FBRecording = NO;
    UIScreen *s = FBMainWindow().windowScene.screen; UIEdgeInsets e = FBMainWindow().safeAreaInsets; NSDictionary *i = NSBundle.mainBundle.infoDictionary;
    NSString *all = [NSString stringWithFormat:@"Flightbox %@, iOS %@, %@, screen %@ @%.0fx, edges %.0f %.0f, built with %@\n-- recorded %d lines, %d looks%@\n%@", i[@"CFBundleShortVersionString"], UIDevice.currentDevice.systemVersion, UIDevice.currentDevice.model, NSStringFromCGSize(s.bounds.size), s.scale, e.top, e.bottom, i[@"DTSDKName"] ?: @"?", sLines, sScan, sText.length > sMost ? @", full" : @"", sText];
    sText = nil; sKnown = nil; sLive = nil;
    return all;
}
