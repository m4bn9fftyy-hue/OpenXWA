#pragma once

/* iOS: native on-screen buttons over the game in flight, and the controller
 * reference sheet (ios_overlay.m). Called from the game loop's thread, which
 * on iOS is the main thread. */

#ifdef __cplusplus
extern "C" {
#endif

typedef enum IosOverlayButton {
	IOS_OVERLAY_APPROVE,
	IOS_OVERLAY_GEAR,
	IOS_OVERLAY_DOCK,
	IOS_OVERLAY_PICK_UP,
	IOS_OVERLAY_RELEASE,
	IOS_OVERLAY_EJECT,
} IosOverlayButton;

/* Pressed on screen; defined in main.c. */
void IosOverlay_ButtonPressed(IosOverlayButton button);

/* uiwindow: the game's UIWindow (SDL_PROP_WINDOW_UIKIT_WINDOW_POINTER). */
void IosOverlay_Attach(void* uiwindow);
/* The buttons are there only in flight. */
void IosOverlay_SetFlight(int in_flight);
/* The controller was used: the buttons fade out. */
void IosOverlay_ControllerUsed(void);
/* The screen was touched: the buttons come back. */
void IosOverlay_Touched(void);
/* Share tap: the buttons on or off. */
void IosOverlay_ToggleButtons(void);
void IosOverlay_ToggleSheet(void);
void IosOverlay_HideSheet(void);
int IosOverlay_SheetVisible(void);

#ifdef __cplusplus
}
#endif
