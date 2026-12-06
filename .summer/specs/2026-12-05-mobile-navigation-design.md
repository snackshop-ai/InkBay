# InkBay Mobile Navigation Design

## Problem

The first mobile dock enlargement was too tall compared with the CiDi Games reference at phone size. The dock should match the reference's compact, near-full-width five-tab bar while retaining readable labels and touch targets.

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

- Use the device profile to select the Mobile presentation for narrow or touch-enabled viewports.
- On mobile, use a rounded dock with 24 design pixels of side inset, a 64 design pixel height, a 720 design pixel maximum width, and five equal-width tab targets.
- Use an icon around 22–24 design pixels and a label around 11–12 design pixels. Keep labels visible for all five tabs and preserve the existing active-tab treatment.
- Make the entire tab item a touch target at least 48 design pixels high; preserve existing tab routing for pointer and touch input.
- Keep the dock anchored to the bottom with a 12 design pixel inset. The scrollable page content must end above the dock.
- Keep the current centered desktop dock and its sizing unchanged.
- Navigation dimensions must not depend on whether the current page has stories or other content.

## Implementation boundaries

- `scripts/presentation/mobile_shell.gd`: own Mobile dock geometry and styling.
- `scripts/presentation/desktop_shell.gd`: preserve Desktop dock geometry and styling.
- `scripts/app.gd`: build the five tab items and preserve tab routing and current active-tab state.
- Do not alter the page data model or add placeholder content.

## Verification

- Compare the live dock with CiDi at a 390px phone width; the browser visual check uses 390×700.
- Run the layout probe at 390×844 and 360×780 to check dock dimensions, tab labels and icons, and touch targets.
- Verify the dock remains the same size with an empty Explore page.
- Verify tab switching and Profile access still work.
- At 1280×800, verify the existing desktop dock remains centered and unchanged.
- Inspect running-game screenshots at mobile and desktop sizes before considering the work complete.
