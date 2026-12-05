# InkBay Mobile Navigation Design

## Problem

The mobile screenshot does not match the mobile navigation in the CiDi Games reference. InkBay uses the same tab item metrics on mobile and desktop: `NAV_H` is 62, labels are 9, and icon holders are 42×26. Responsive differences were applied to page content, but not to the navigation bar. The result is a short, visually small tab dock on mobile, including when Explore has no stories.

## Goals

- Make the mobile tab bar visibly sized and arranged for a phone, following the reference's near-full-width bottom dock and larger labels and icons.
- Keep all five InkBay tabs: Explore, Library, Studio, Wallet, and Profile.
- Keep the tab bar fixed and usable independently of page content or empty states.
- Leave the desktop tab bar unchanged.
- Preserve the warm-paper, ink, and vermilion visual identity in `.summer/GameSoul.md`.

## Out of scope

- Adding sample or simulated story content.
- Redesigning desktop navigation or changing tab destinations.
- Changing Pi login, Profile behavior, or any business logic.

## Design

- Use the existing mobile/desktop viewport breakpoint (`size.x < 720`) to select mobile-specific navigation geometry and typography.
- On mobile, use a rounded dock with roughly 12–16 design pixels of side inset, a target height of about 78 design pixels, and five equal-width tab targets.
- Use an icon around 22–24 design pixels and a label around 11–12 design pixels. Keep labels visible for all five tabs and preserve the existing active-tab treatment.
- Make the entire tab item a touch target at least 48 design pixels high; preserve existing tab routing for pointer and touch input.
- Keep the dock anchored to the bottom with the existing inset, respecting a browser safe-area inset if the runtime exposes one. The scrollable page content must end above the dock.
- Keep the current centered desktop dock and its sizing unchanged.
- Navigation dimensions must not depend on whether the current page has stories or other content.

## Implementation boundaries

- `scripts/app.gd`: choose the mobile-specific nav sizing in `_layout()` / `_relayout_shell()` and build tab items with mobile-appropriate icon, label, and touch-target dimensions. Preserve tab routing and current active-tab state.
- Do not alter the page data model or add placeholder content.

## Verification

- At 390×844 and 360×780 mobile viewports, verify the dock is near full width, all five labels and icons are readable, each item is tappable, and content does not scroll underneath it.
- Verify the dock remains the same size with an empty Explore page.
- Verify tab switching and Profile access still work.
- At 1280×800, verify the existing desktop dock remains centered and unchanged.
- Inspect a running-game screenshot at mobile and desktop sizes before considering the work complete.
