/* iOS: on-screen buttons over the flight and the controller reference sheet.
 * Plain UIKit views on top of SDL's view. The container passes every touch
 * that misses a button through to the game. */

#import <UIKit/UIKit.h>

#include "ios_overlay.h"

static NSString* const kSheetText =
	@"CONTROLLER  (tap = quick press, hold = about 1/3 s)\n"
	@"\n"
	@"FLIGHT\n"
	@"Left stick      pitch / yaw\n"
	@"L3              match speed      | hold: full throttle\n"
	@"Right stick <>  roll\n"
	@"Right stick ^v  throttle up / down (hold keeps stepping)\n"
	@"R3              padlock view     | hold: cockpit / external\n"
	@"R2              fire\n"
	@"R1              change weapon    | hold: firing mode\n"
	@"L1              countermeasure   | hold: beam on/off\n"
	@"L2              target in sights | hold: second layer\n"
	@"Cross           nearest fighter  | hold: craft attacking me\n"
	@"Circle          next target      | hold: previous target\n"
	@"Square          attacker of target | hold: incoming warhead\n"
	@"Triangle        mission objective  | hold: wingman orders\n"
	@"D-pad up        laser recharge   | hold: shields -> lasers\n"
	@"D-pad down      shield recharge  | hold: lasers -> shields\n"
	@"D-pad left      shield settings  | hold: beam recharge\n"
	@"D-pad right     laser convergence | hold: all lasers -> shields\n"
	@"Options         game menu        Share: buttons | hold: this sheet\n"
	@"\n"
	@"HOLD L2\n"
	@"Cross newest craft    Circle next nav buoy\n"
	@"Square next friendly (hold: previous)   Triangle next enemy (hold: previous)\n"
	@"D-pad <> target components   ^ map   v wingman display\n"
	@"R1 gunner / pilot seat   L1 S-foils   R3 centre view\n"
	@"Right stick ^ full throttle  v zero   Options pause\n"
	@"\n"
	@"HOLD TRIANGLE: WINGMAN ORDERS\n"
	@"Cross attack my target   Circle cover me   Square ignore target\n"
	@"D-pad ^ report in   v wait   < evade   > go ahead\n"
	@"R1 reinforcements   L1 head home   L3 board to reload\n"
	@"\n"
	@"ON SCREEN (flight)\n"
	@"? this sheet  Approve/Hyperspace  Gear  Dock  Pick up  Release  Eject (tap twice)\n"
	@"\n"
	@"MENUS: left stick pointer, Cross click, Circle back, Square right-click\n"
	@"Three-finger tap: keyboard.      Tap here or press Circle to close.";

@interface IosOverlayView : UIView
@property(nonatomic, strong) NSArray<UIButton*>* buttons;
@property(nonatomic, strong) UIView* sheet;
@end

@implementation IosOverlayView
- (UIView*)hitTest:(CGPoint)point withEvent:(UIEvent*)event {
	UIView* hit = [super hitTest:point withEvent:event];
	return hit == self ? nil : hit;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	UIEdgeInsets safe = self.safeAreaInsets;
	const CGFloat size = 42, gap = 8;
	const CGFloat count = (CGFloat)self.buttons.count;
	const CGFloat column = count * size + (count - 1) * gap;
	CGFloat x = self.bounds.size.width - safe.right - size - 6;
	CGFloat y = (self.bounds.size.height - column) * 0.5f;
	for (UIButton* button in self.buttons) {
		button.frame = CGRectMake(x, y, size, size);
		y += size + gap;
	}
	CGRect inner = UIEdgeInsetsInsetRect(self.bounds, safe);
	self.sheet.frame = CGRectInset(inner, 12, 8);
}
@end

static IosOverlayView* g_view;
static int g_in_flight;
static int g_buttons_on = 1;
static int g_faded;
static NSTimeInterval g_eject_armed;

@interface IosOverlayTarget : NSObject
@end

@implementation IosOverlayTarget
- (void)pressed:(UIButton*)button {
	g_faded = 0;
	if (button.tag < 0) {
		IosOverlay_ToggleSheet();
		return;
	}
	if (button.tag == IOS_OVERLAY_EJECT) {
		/* Eject: a second tap within 2 s. */
		NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
		if (now - g_eject_armed > 2.0) {
			g_eject_armed = now;
			[button setTitle:@"Eject?" forState:UIControlStateNormal];
			dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
				[button setTitle:@"Eject" forState:UIControlStateNormal];
			});
			return;
		}
		g_eject_armed = 0;
		[button setTitle:@"Eject" forState:UIControlStateNormal];
	}
	IosOverlay_ButtonPressed((IosOverlayButton)button.tag);
}

- (void)sheetTapped:(UITapGestureRecognizer*)tap {
	(void)tap;
	IosOverlay_HideSheet();
}
@end

static IosOverlayTarget* g_target;

static void IosOverlay_Update(void) {
	if (!g_view)
		return;
	/* SDL can add its Metal view again (the Duo folding, say): stay on top. */
	[g_view.superview bringSubviewToFront:g_view];
	const BOOL show = g_in_flight && g_buttons_on;
	const CGFloat alpha = !show ? 0.0f : g_faded ? 0.0f : 1.0f;
	[UIView animateWithDuration:0.25
					 animations:^{
					   for (UIButton* button in g_view.buttons)
						   button.alpha = alpha;
					 }];
	for (UIButton* button in g_view.buttons)
		button.userInteractionEnabled = show && !g_faded;
}

static UIButton* IosOverlay_MakeButton(NSString* title, NSInteger tag) {
	UIButton* button = [UIButton buttonWithType:UIButtonTypeSystem];
	[button setTitle:title forState:UIControlStateNormal];
	button.tag = tag;
	button.titleLabel.font = [UIFont boldSystemFontOfSize:tag < 0 ? 20 : 10];
	button.titleLabel.adjustsFontSizeToFitWidth = YES;
	button.titleLabel.numberOfLines = 2;
	button.titleLabel.textAlignment = NSTextAlignmentCenter;
	button.tintColor = [UIColor whiteColor];
	button.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.35];
	button.layer.cornerRadius = 21;
	button.layer.borderWidth = 1;
	button.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.45].CGColor;
	[button addTarget:g_target action:@selector(pressed:) forControlEvents:UIControlEventTouchUpInside];
	return button;
}

void IosOverlay_Attach(void* uiwindow) {
	if (g_view || !uiwindow)
		return;
	UIWindow* window = (__bridge UIWindow*)uiwindow;
	UIView* host = window.rootViewController.view ? window.rootViewController.view : window;
	g_target = [IosOverlayTarget new];
	g_view = [[IosOverlayView alloc] initWithFrame:host.bounds];
	g_view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	g_view.backgroundColor = [UIColor clearColor];
	g_view.buttons = @[
		IosOverlay_MakeButton(@"?", -1),
		IosOverlay_MakeButton(@"Approve\nHyper", IOS_OVERLAY_APPROVE),
		IosOverlay_MakeButton(@"Gear", IOS_OVERLAY_GEAR),
		IosOverlay_MakeButton(@"Dock", IOS_OVERLAY_DOCK),
		IosOverlay_MakeButton(@"Pick up", IOS_OVERLAY_PICK_UP),
		IosOverlay_MakeButton(@"Release", IOS_OVERLAY_RELEASE),
		IosOverlay_MakeButton(@"Eject", IOS_OVERLAY_EJECT),
	];
	for (UIButton* button in g_view.buttons) {
		button.alpha = 0;
		[g_view addSubview:button];
	}

	UITextView* text = [[UITextView alloc] init];
	text.editable = NO;
	text.selectable = NO;
	text.text = kSheetText;
	text.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular];
	text.textColor = [UIColor whiteColor];
	text.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.85];
	text.layer.cornerRadius = 10;
	text.textContainerInset = UIEdgeInsetsMake(10, 10, 10, 10);
	text.hidden = YES;
	[text addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:g_target
																	  action:@selector(sheetTapped:)]];
	g_view.sheet = text;
	[g_view addSubview:text];

	[host addSubview:g_view];
	IosOverlay_Update();
}

void IosOverlay_SetFlight(int in_flight) {
	in_flight = in_flight != 0;
	if (in_flight == g_in_flight)
		return;
	g_in_flight = in_flight;
	g_faded = 0;
	IosOverlay_Update();
}

void IosOverlay_ControllerUsed(void) {
	if (g_faded)
		return;
	g_faded = 1;
	IosOverlay_Update();
}

void IosOverlay_Touched(void) {
	if (!g_faded)
		return;
	g_faded = 0;
	IosOverlay_Update();
}

void IosOverlay_ToggleButtons(void) {
	g_buttons_on = !g_buttons_on || g_faded;
	g_faded = 0;
	IosOverlay_Update();
}

void IosOverlay_ToggleSheet(void) {
	if (!g_view)
		return;
	g_view.sheet.hidden = !g_view.sheet.hidden;
	if (!g_view.sheet.hidden)
		[g_view bringSubviewToFront:g_view.sheet];
}

void IosOverlay_HideSheet(void) {
	if (g_view)
		g_view.sheet.hidden = YES;
}

int IosOverlay_SheetVisible(void) { return g_view && !g_view.sheet.hidden; }
