# UI Redesign Tracker

Status values: DONE, PARTIAL, PENDING, REMOVED.
"Screenshot Verified" lists the widths whose rendered screenshot was actually looked at, in a browser or as a widget-harness capture (`test_visual/screens_test.dart`). Reading the code alone does not count. "Not captured" means no screenshot exists for that screen yet.

Harness notes: harness captures use system fonts, and icons appear as blank tiles because network icons are switched off in tests. Real Icons8 icons and the Outfit font were checked in the browser on the login pages only.

Style direction: "Soft modern". Rounded white cards with soft shadows, a light green-tinted background, tinted icon bubbles on every section header, and Icons8 Fluency icons through `AppIcon`.

## Startup, auth and status

| Page | File Path | Redesigned | Responsive Tested | Animation | Functionality Tested | Screenshot Verified | Status |
|---|---|---|---|---|---|---|---|
| Web loader splash | web/index.html | Green dot pops, floods the page with the centred mark, then ring, name, tagline and dots; iris exit reveals the app. Full version plays once per browser session (`sessionStorage`); after that a light tile with green dots shows | 320, 390 (iframes), desktop | Yes; honours `prefers-reduced-motion` | Local release build: hands off to login with no console errors | Yes – Chrome, full and quiet variants | DONE |
| In-app splash | lib/core/widgets/loaders/app_splash.dart (`AppSplashView`) | Same mark and dots as the web loader | 1366 harness | Yes | Harness render | Yes – 1366 (quiet frame) | DONE |
| Native launch reveal | lib/core/widgets/loaders/app_splash.dart (`AppLaunchReveal`) | Built for non-web launches | Not captured | Yes | Not run on Android | No | PARTIAL – not verified on a device |
| Sign in (shop owner + staff) | lib/features/auth/views/login_view.dart, widgets/auth_scaffold.dart, auth_hero_panel.dart, auth_form_widgets.dart | Split layout ≥960px, stacked card 600–959px, sheet over a compact hero below 600px; orbit hero with floating highlight cards | 320/390/768/1366/1920 harness; 390 + desktop in browser | Staggered entrance, orbiting hero, floating cards | Empty-submit validation checked in the browser; no credentials entered | Yes – 1366, 390 | DONE |
| Admin sign in | lib/features/auth/views/login_view.dart (admin portal) | Same layout with the admin hero | 390/1920 harness; browser 390 | As above | Harness render | Yes – 390, 1920 | DONE |
| Create account | lib/features/auth/views/register_owner_view.dart | Same scaffold with the numbered three-step hero | 390/768/1366 harness; browser 390 | As above | Harness render + validation test | Yes – 390, 768, 1366 | DONE |
| Session-expired notice | login_view.dart (`AuthBanners` notice tone) | Uses the new banner style | Not captured | AnimatedSize | Session tests cover the logic, not the look | No | PARTIAL – not captured |
| Forced password change | lib/features/auth/views/force_password_change_view.dart | Not reworked in this pass | Not captured | – | Not exercised | No | PENDING |
| Shop registration form | lib/features/shop/registration/shop_registration_view.dart | Section cards (Shop / Contact / Location) with tinted icon headers | 390/768/1366/1920 + full-height harness | AppFadeIn | Harness render; GPS and submit not exercised | Yes – 390, 1366 | DONE |
| Pending / rejected / paused status | lib/features/shop/dashboard/shop_status_view.dart | Tone-gradient header, pulsing ring while pending, three-step tracker, reason box, shop summary, Check status / Sign out | 390/768/1366/1920 harness | Pulse (reduced-motion aware), fade-in | Harness render | Yes – pending 390, rejected 1366, paused 390 | DONE |
| No access | lib/features/shared/views/no_access_view.dart | Not reworked in this pass | Not captured | – | Routing test reaches it | No | PENDING |
| Page not found | lib/core/routing/app_router.dart (`errorBuilder`, shared `AppEmpty`) | Not reworked in this pass | Not captured | – | Not exercised | No | PENDING |

## Admin panel

| Page | File Path | Redesigned | Responsive Tested | Animation | Functionality Tested | Screenshot Verified | Status |
|---|---|---|---|---|---|---|---|
| Admin shell (sidebar, rail, bottom nav, top bar) | lib/features/admin/shell/admin_shell.dart | Settings and Profile removed from navigation; profile chip top-right | 390/768/1366/1920 | Sidebar width + hover; page entrance | Widget tests (collapse, tooltips, layouts); routing test confirms the old page is gone within two frames of switching | Yes – inside every admin capture | DONE |
| Profile sheet + sign out | lib/core/widgets/layouts/app_profile_menu.dart | Gradient header, account card, sign-out tile, Icons8 credit | 1366 (panel), 390 (bottom sheet, shop variant) | Sheet/panel transition | Profile menu widget tests | Yes – admin 1366; shop 1366 and 390 | DONE |
| Sign-out dialog | app_profile_menu.dart + app_dialogs.dart | "Sign out of Vegham?" with Stay signed in / Sign out | 390/1366 | Dialog transition | Opened via harness | Yes – 390, 1366 | DONE |
| Dashboard | lib/features/admin/dashboard/admin_dashboard_view.dart | Sales hero (figures pinned to the bottom, height matched to Top shops), KPI cards, Shops by status and Waiting for approval now use the shared section card with icons | 390/768/1366/1920 + full height harness; no-overflow test at 320/360/768/1024/1440/1920 | Count-up, fade-in | Layout test | Yes – 1366, full-height 1366 | DONE |
| Analytics | lib/features/admin/analytics/views/admin_analytics_view.dart | Total sales / Highest sales / Most customers row at equal height, KPI grid, trend + share charts, sales-by-shop leaderboard, customers by business with debounced search and filters | 390/768/1366/1920 + full height harness; no-overflow test at 320–1920 | Fade-in, count-up | Layout test; limited-role view checked | Yes – 1366, 768, full-height 1366; Sales analyst view 1366 | DONE |
| Shops list | lib/features/admin/shops/views/admin_shops_view.dart | Shared data table, filters, icon actions | 390/768/1366/1920 harness; no-overflow test at 320–1920 | Fade-in | Mobile filters send one request; read-only access hides actions | Yes – 1366 | DONE |
| Shop detail | lib/features/admin/shops/views/admin_shop_detail_view.dart | Hero card with details and actions; on phones the actions form an even grid (primary full width, labels never cut off) | 390/768/1366/1920 + full height | Fade-in | Harness render | Yes – 1366, 390 | DONE |
| Add / edit shop dialog | lib/features/shared/widgets/shop_form_dialog.dart | Sectioned form with paired fields | 390/768/1366/1920 | Dialog transition | Opened via harness; submit not exercised | Yes – 1366 | DONE |
| Reject shop dialog | lib/features/admin/shops/views/reject_reason_dialog.dart | Reason field, owner-facing explanation | 390/768/1366/1920 | Dialog transition | Opened via harness | Yes – 1366 | DONE |
| Owner sign-in dialog | lib/features/admin/shops/views/shop_owner_login_dialog.dart | Name, sign-in email, mobile, optional new password, sign-out warning | 390/768/1366/1920 | Dialog transition | Opened via harness; nothing saved | Yes – 1366 | DONE |
| Open shop account banner | lib/features/shop/widgets/view_session_banner.dart | Read-only viewing banner | 1440 widget test | – | Widget test: view session is read-only | No | PARTIAL – not captured |
| Delete shop dialog (Danger zone) | lib/features/admin/shops/views/delete_shop_dialog.dart | Built in this task | Not captured | – | Not exercised (no production deletes) | No | PARTIAL – not captured |
| Approve / activate / deactivate confirmations | admin_shop_detail_view.dart + app_dialogs.dart | Shared confirmation dialog | Not captured | – | Not exercised | No | PARTIAL – not captured |
| Shop products (admin) | lib/features/admin/shops/views/admin_shop_products_view.dart | Back button, shop name with zone/address, product table | 390/768/1366/1920 | Fade-in | Harness render | Yes – 1366 | DONE |
| Team & Roles – members | lib/features/admin/team/views/admin_team_view.dart | Member cards; Edit access button fits its space (drops icon, then shortens) | 390/768/1366/1920 harness; no-overflow test at 320–1920 | Fade-in | Layout test; access-rule unit tests | Yes – 1366, 390 | DONE |
| Team & Roles – roles | admin_team_view.dart | Role cards with page chips; Edit permissions no longer truncates | 390/768/1366/1920 harness; no-overflow test at 320–1920 | Fade-in | Layout test; access-rule unit tests (pages each role opens) | Yes – 1366, 390 | DONE |
| Role editor | lib/features/admin/team/widgets/role_editor_dialog.dart | Page and action checkboxes | 1366 | Dialog transition | Opened via harness | Yes – 1366 | DONE |
| Add member | lib/features/admin/team/widgets/member_form_dialog.dart | Details plus role checkboxes; full-height sheet on phones | 390/1366 | Dialog/sheet transition | Opened via harness | Yes – 1366, 390 | DONE |
| Reset password / sign out everywhere / delete member | lib/features/admin/team/widgets/team_dialogs.dart | Shared dialogs | Not captured | – | Not exercised | No | PARTIAL – not captured |
| Roles & access page, Settings page | (deleted) | Replaced by Team & Roles and the profile sheet; old links redirect | – | – | Routing test: old links open their replacements | – | REMOVED |

## Shop owner portal

| Page | File Path | Redesigned | Responsive Tested | Animation | Functionality Tested | Screenshot Verified | Status |
|---|---|---|---|---|---|---|---|
| Shop shell (sidebar, bottom nav, More sheet, top bar) | lib/features/shop/shop_owner_shell.dart | Settings and Profile removed from navigation; profile chip top-right | 390/768/1366/1920 | Sidebar width + hover; page entrance | Shell account-menu tests | Yes – inside every shop capture | DONE |
| Dashboard | lib/features/shop/dashboard/shop_dashboard_view.dart | Today's sales hero (height matched to At a glance), icon headers on all eight section cards | 390/768/1366/1920 + full height harness; page test at 360/820/1440 | Count-up, fade-in | Page test (no overflow, every panel present); limited staff roles see only their panels | Yes – 1366, 390, full-height 1366 and 390 | DONE |
| Products list | lib/features/shop/products/views/shop_products_view.dart | Data table with availability switch, restock action | 390/768/1366/1920 harness; page test at 360/1440 | Fade-in, switch | Page test; view session is read-only | Yes – 1366 | DONE |
| Add / edit product | lib/features/shop/products/views/product_form_page.dart | Details / Price and stock / Photo / Visibility cards with tinted icons | 390/768/1366/1920 + full height | – | Harness render | Yes – 1366 | DONE |
| Delete product / unsaved changes | shop_products_view.dart, product_form_page.dart | Shared confirmation dialog | Not captured | – | Not exercised | No | PARTIAL – not captured |
| Purchases | lib/features/shop/orders/shop_orders_view.dart | Icon header, data table | 390/768/1366/1920 harness; page test at 360/820/1440 | Fade-in | Page test: row tap opens detail | Yes – 1366 | DONE |
| Order detail | lib/features/shop/orders/widgets/order_widgets.dart | Customer row, items, payment summary | 390/1366 | Dialog transition | Opened via harness | Yes – 1366 | DONE |
| Customers + purchase history | lib/features/shop/customers/shop_customers_view.dart | Icon header, segmented filter, table, history dialog | 390/768/1366/1920 harness; page test at 360/820/1440 | Fade-in, segment | Page test: row tap opens history | Yes – 1366 (list and history) | DONE |
| Analytics | lib/features/shop/analytics/shop_analytics_view.dart | Icon headers on all five chart/list cards | 390/768/1366/1920 + full height harness; page test at 360/820/1440 | Fade-in, segment | Page test renders every chart | Yes – full-height 1366 and 390 | DONE |
| Staff & roles | lib/features/shop/staff/shop_staff_view.dart | Employee and role cards; role dialog lists only real pages (Profile/Settings removed from the list; stored values are kept on save so backend access is unchanged) | 390/768/1366/1920 harness; page test at 360/820/1440 | Fade-in, checkbox states | Page test; custom-role tests, including two new ones | Yes – 1366 (page and dialog) | DONE |
| Profile sheet + edit shop details | app_profile_menu.dart, shop_owner_shell.dart (`openShopDetailsEditor`) | Account and shop cards, Edit shop details, sign-out tile | 390/1366 | Sheet transition | Shell account-menu tests | Sheet: yes – 1366, 390. Edit dialog: no | PARTIAL – edit dialog not captured |
| Change password | lib/features/auth/widgets/change_password_dialog.dart | Shared dialog | Not captured | – | Change-password tests | No | PARTIAL – not captured |
| Shop profile page, Settings page | (deleted) | Replaced by the profile sheet | – | – | – | – | REMOVED |

## Shared components

| Component | File Path | Change | Verified |
|---|---|---|---|
| Buttons | lib/core/widgets/buttons/app_button.dart | New `AppFittedButton`: fills its width, drops the icon and then switches to a short label instead of truncating. `AppButton` exposes its inset and icon constants so the measurement matches | 4 widget tests; seen in team cards and shop detail captures |
| Section cards | lib/core/widgets/layouts/app_insight_widgets.dart | Every `AppSectionCard` in the app now has an icon. `AppChartCard` (old bordered card, one use) removed in favour of it | Inside page captures |
| Equal-height rows | app_layout_widgets.dart (`AppResponsiveGrid.equalHeightRows`), app_insight_widgets.dart (`AppTwoColumn.equalHeight`) | Opt-in; used for the analytics leader row and both dashboard hero rows. Not used next to charts, because charts measure themselves with LayoutBuilder | Inside page captures |
| Data table | lib/core/widgets/data/app_data_table.dart | White card, uppercase muted headers, hover rows | Inside page captures |
| Dropdown trigger | lib/core/widgets/dropdowns/app_dropdown.dart | Matches the text fields (sunken fill, height 50) | Inside page captures |
| Toast messenger, empty / error / offline states | lib/core/widgets/dialogs/app_dialogs.dart, states/app_states.dart | Not changed in this pass | Not captured |

## Behaviour fixes

- **Old page visible after switching:** shell pages now use `NoTransitionPage` plus `AppPageEntrance`. A new routing test fails when the old animated page type is restored, and passes with the fix.
- **Truncated buttons:** "Edit access", "Edit permissions" and "Owner sign-in" no longer show "…" at 1366 or 390.

## Startup measurements (local only)

Measured on the local release build (`flutter build web --wasm --release`) served from 127.0.0.1, warm cache, Chrome. These are not production numbers.

- Flutter view attached: about 196–317 ms after navigation.
- First visit in a session (full splash): loader removed at 2131 ms and 2164 ms. This is by design, because the splash animation has a 1.4 s minimum plus a 0.66 s iris exit.
- Later visits in the same session (quiet loader): loader removed at 669 ms and 690 ms.

An earlier pass recorded 3.6 s with a different build and splash, so the two figures are not directly comparable.

## Last verification run

- `dart format lib test test_visual`: no changes.
- `flutter analyze`: 75 infos, all the same `package:flutter/material.dart` deprecation notice (one per importing file). No errors or warnings.
- `flutter test`: 137 passed.
- Visual harness: 34 screens × 4 widths = 136 renders, no exceptions; 7 long pages also captured at full height.
- `flutter build web --wasm --release`: built.
- Backend: not changed in this pass. Last run: `npm run lint`, `npm run build` and `npm test` (120 tests) passed.

## Not done

- Not captured: page not found, no access, forced password change, session-expired notice, delete shop, team member dialogs, approve/activate/deactivate confirmations, delete product / unsaved changes, edit shop details, change password, view-session banner, toast messenger.
- Not run on a device: the native launch reveal.
- Not exercised: sign-in and data-changing flows against production. No credentials were used and nothing was deleted.
