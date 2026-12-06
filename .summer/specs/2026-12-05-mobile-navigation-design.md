# InkBay Mobile Navigation Design

## Problem

The first mobile dock enlargement still looked too small beside the CiDi Games reference: the icon strokes stayed fixed-size, and the active state only surrounded the icon. The dock needs a stronger five-tab presentation while retaining readable labels and touch targets.

## Goals

- Make the mobile tab bar visibly sized and arranged for a phone, following the reference's near-full-width bottom dock and larger labels and icons.
- Enlarge the desktop dock's icons and labels while retaining its centered layout.
- Keep all five InkBay tabs: Explore, Library, Studio, Wallet, and Profile.
- Keep the tab bar fixed and usable independently of page content or empty states.
- Preserve the warm-paper, ink, and vermilion visual identity in `.summer/GameSoul.md`.

## Out of scope

- Adding sample or simulated story content.
- Changing tab destinations.
- Changing Pi login, Profile behavior, or any business logic.

## Design

- Use the device profile to select the Mobile presentation for narrow or touch-enabled viewports.
- On mobile, use a rounded dock with 12 design pixels of side inset, a 96 design pixel height, a 720 design pixel maximum width, and five equal-width tab targets.
- On mobile, use a 42 design pixel icon slot with visibly scaled line art and a 21 design pixel label. Keep labels visible for all five tabs.
- Highlight the entire active tab with a soft accent background and give its icon a filled accent medallion.
- Use a coordinated icon set: compass, open book, pen, wallet, and profile, drawn with consistent line weight.
- Make the entire tab item a touch target at least 48 design pixels high; preserve existing tab routing for pointer and touch input.
- Keep the dock anchored to the bottom with a 12 design pixel inset. The scrollable page content must end above the dock.
- On desktop, constrain the content column to 760 design pixels and align the centered dock to that same width, with a 72 design pixel height, 28 design pixel icon slots, 20 design pixel labels, and five equal-width tab targets.
- Keep the active desktop tab highlighted across its full target.
- Keep the desktop dock anchored to the bottom with an 18 design pixel inset.
- Navigation dimensions must not depend on whether the current page has stories or other content.

## Implementation boundaries

- `scripts/presentation/mobile_shell.gd`: own Mobile dock geometry and styling.
- `scripts/presentation/desktop_shell.gd`: own Desktop dock geometry and styling.
- `scripts/app.gd`: build the five tab items and preserve tab routing and current active-tab state.
- Do not alter the page data model or add placeholder content.

## Verification

- Compare the live dock with CiDi at a 390px phone width; the browser visual check uses 390×700.
- Run the layout probe at 390×844 and 360×780 to check dock dimensions, tab labels and scaled icons, and touch targets.
- Verify the dock remains the same size with an empty Explore page.
- Verify tab switching and Profile access still work.
- At 1280×800, verify the desktop content and dock share a centered 760 design pixel width, with the dock height and enlarged icons and labels intact.
- Inspect running-game screenshots at mobile and desktop sizes before considering the work complete.
