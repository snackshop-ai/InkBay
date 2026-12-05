# INKBAY Desktop and Mobile Presentation Design

## Status

Approved design scope; implementation has not started.

## Goal

Evolve the existing INKBAY Godot application into two deliberately designed
presentations, Desktop and Mobile, without creating a second application or
duplicating business rules or persisted data. Edit the Godot source directly
from VS Code; do not build the interface in Summer's visual editor and do not
use `webapp/` as the replacement application.

## User-approved decisions

- Keep the current Godot application and its production data/business core.
- Preserve the currently deployed Desktop presentation.
- Give Mobile its own navigation, page layouts, forms, reader and compact
  modal/bottom-sheet behavior.
- Select Mobile when any mobile signal is present: a viewport below 960 logical
  pixels, coarse/touch input, or a mobile browser user agent, including Pi
  Browser.
- Re-evaluate the presentation when the viewport or device signals change,
  without losing the current route or in-progress UI state.
- Support and test these interface locales: `en`, `vi`, `zh`, `ja`, `ko`,
  `es`, `fr`, `de`, `pt`, `ru`, `id`, `th`.
- Keep the INKBAY visual identity and palette; require zero horizontal
  overflow, no meaning-losing text clipping, and zero audio UI components.

## Architecture

### Shared application core

The existing application root, app state, store, wallet, reader and domain
engines remain the sole owners of data, validation and business decisions.
Both presentations send actions through the same application methods and
domain engines. A presentation may format or display a result, but must not
implement a second copy of a rule, mutation or persisted model.

If a rule currently lives only in a screen callback, move that rule into one
shared application command or existing domain engine before adding its second
presentation. Keep navigation and UI state separate from business state.

### Device profile and presentation routing

Add a small device-profile service and presentation router in GDScript:

- The profile reports `mobile` or `desktop` and reevaluates when viewport,
  touch/pointer capability, or browser profile changes.
- A viewport narrower than 960 logical pixels selects Mobile. At 960 pixels or
  wider, the remaining signals still apply.
- On native targets, use the current viewport and Godot's touch/platform
  capability APIs.
- On Web, extend the existing page-to-Godot Pi bridge to publish browser
  capability data (mobile user agent, Pi Browser, coarse pointer and touch
  availability). This bridge is device metadata only; it does not render UI
  or hold application data.
- Mobile wins when any approved mobile signal is present. Otherwise use
  Desktop.
- The router keeps the active route and passes the same application instance
  and action callbacks to the selected presenter.

### Presenters and screen state

The current production-wide view is the Desktop baseline. Keep its rendering
and interaction behavior unchanged. Add Mobile-specific presentation modules
for the same route identifiers. Shared visual primitives, translations,
theme tokens and action contracts should be reused where appropriate; layout
and navigation may differ.

Before switching presentation, capture and restore the active route and
transient UI state, including scroll position, selected subtabs, text/form
drafts, selected items and open sheet/dialog state. A resize or device-profile
change must not submit, reset or mutate business data.

## Presentation scope

The route coverage is the existing application surface, not a second feature
set:

- Primary tabs: Explore, Library, Studio, Wallet and Profile.
- Story details, NOVEL reader and COMIC studio/reader.
- Publishing/editing, chapter writing, wallet flows, profile/settings and
  certification flows.
- Translation portals, moderation/review, reports and appeals.
- Unlock, report, appeal and related confirmation forms.

Desktop keeps its current full-screen navigation and dialog/page behavior.
Mobile uses a persistent bottom navigation with touch-sized controls, a
one-column content flow, one-handed actions, a NOVEL/COMIC reader tuned for
portrait screens, and compact bottom sheets for unlock/report/appeal flows.

No route may add audio controls, audio playback components or audio resources.

## Layout and localization

- Keep existing INKBAY colors, typography intent, warm paper surfaces and
  vermilion accent.
- Apply zero-minimum-width behavior to flexible rows/cards, wrap long labels
  and action rows, and allow text to wrap without truncating meaning.
- Verify each of the 12 approved locales on both presentations, including
  long labels and localized buttons.
- Keep reader text and interaction usable on narrow portrait screens.
- Device changes reflow/rebuild the presentation but do not reset user work.

## Validation and release gates

1. Validate device classification at 959/960 logical pixels, plus wide
   touch-pointer, mobile user-agent and Pi Browser profiles.
2. Verify dynamic resize and presentation switching preserve route, scroll,
   selected state, drafts and open form state.
3. Exercise every route group listed above in Desktop and Mobile profiles.
4. Run the existing layout-overflow checks and extend them to assert, for every
   approved locale and both profiles:
   - zero horizontal overflow;
   - zero labels/buttons clipping text in a way that removes meaning;
   - zero audio-related UI nodes/resources.
5. Capture and compare a Desktop screenshot against the current production
   presentation; verify Mobile screenshots on portrait and narrow viewports.
6. Run the affected GDScript and smoke suites. Do not deploy until the script
   checks and required layout assertions pass.

## Risks and boundaries

- Many current screens construct controls in screen classes. Separate layouts
  must not fork their callbacks or domain decisions.
- Rebuilding views can lose local control state; snapshot/restore is a release
  requirement, not an optional polish item.
- Web builds may not expose browser pointer and user-agent details to GDScript
  directly. Use the existing page bridge for device metadata, with viewport
  and native Godot signals as fallbacks.
- Existing workspace changes are extensive. Implementation must preserve
  unrelated modifications and limit edits to files required by this design.
