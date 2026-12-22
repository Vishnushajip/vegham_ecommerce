# UI Redesign Tracker

Status values: PENDING, IN PROGRESS, DONE, N/A (not implemented in the app).
"Screenshot Verified" means a rendered screenshot was inspected (browser or rendered widget capture), not code review.

## Startup, auth and status

| Page | File Path | Old UI Reviewed | Redesigned | Responsive Tested | Animation Added | Functionality Tested | Screenshot Verified | Status |
|---|---|---|---|---|---|---|---|---|
| Startup splash | lib/core/widgets/loaders/app_splash.dart, web/index.html | | | | | | | PENDING |
| Sign in (shop owner + staff) | lib/features/auth/views/login_view.dart | | | | | | | PENDING |
| Admin sign in | lib/features/auth/views/login_view.dart (isAdminPortal) | | | | | | | PENDING |
| Auth brand panel | lib/features/auth/widgets/auth_hero_panel.dart | | | | | | | PENDING |
| Create account | lib/features/auth/views/register_owner_view.dart | | | | | | | PENDING |
| Forgot password | not implemented | | | | | | | N/A |
| Session expired notice | login_view.dart notice banner + session_service.dart | | | | | | | PENDING |
| Shop registration form | lib/features/shop/registration/shop_registration_view.dart | | | | | | | PENDING |
| Pending / rejected / deactivated | lib/features/shop/dashboard/shop_status_view.dart | | | | | | | PENDING |
| Page not found | lib/core/routing/app_router.dart errorBuilder | | | | | | | PENDING |

## Admin panel

| Page | File Path | Old UI Reviewed | Redesigned | Responsive Tested | Animation Added | Functionality Tested | Screenshot Verified | Status |
|---|---|---|---|---|---|---|---|---|
| Admin shell (sidebar, rail, bottom nav, top bar) | lib/features/admin/shell/admin_shell.dart | Yes | Yes – moved to shared AppSidebar/AppShellTopBar | 390/768/1366/1920 | Sidebar width + hover | Widget tests (collapse, tooltips, layouts) | Yes (harness) | IN PROGRESS |
| Profile menu | lib/core/widgets/layouts/app_profile_menu.dart | | | | | | | PENDING |
| Admin dashboard + charts | lib/features/admin/dashboard/admin_dashboard_view.dart | | | | | | | PENDING |
| Shop management list (table, cards, toolbar, filters, filter sheet) | lib/features/admin/shops/views/admin_shops_view.dart | | | | | | | PENDING |
| Shop details panel | lib/features/admin/shops/views/shop_details_sheet.dart (new view of existing data) | | | | | | | PENDING |
| Add / edit shop dialog | lib/features/admin/shops/views/shop_form_dialog.dart | | | | | | | PENDING |
| Reject shop dialog | lib/features/admin/shops/views/shop_form_dialog.dart | | | | | | | PENDING |
| Approve / activate / deactivate dialogs | admin_shops_view.dart + app_dialogs.dart | | | | | | | PENDING |
| Shop products (admin) | lib/features/admin/shops/views/admin_shop_products_view.dart | | | | | | | PENDING |
| Roles & access | lib/features/shared/views/roles_access_view.dart | | | | | | | PENDING |
| Settings (admin) | lib/features/shared/views/settings_view.dart | | | | | | | PENDING |

## Shop owner portal

| Page | File Path | Old UI Reviewed | Redesigned | Responsive Tested | Animation Added | Functionality Tested | Screenshot Verified | Status |
|---|---|---|---|---|---|---|---|---|
| Shop shell (sidebar, bottom nav, More sheet, top bar) | lib/features/shop/shop_owner_shell.dart | Yes | Yes – shared AppSidebar/AppShellTopBar, breadcrumbs, collapsible | 390/768/1366/1920 | Sidebar width + hover | Render only | Yes (harness) | IN PROGRESS |
| Shop dashboard | lib/features/shop/dashboard/shop_dashboard_view.dart | Yes | Yes – flat KPI cards, date subtitle, ₹ legend, skeleton, fewer subtitles | 390/768/1366/1920 | Fade-in, KPI count-up | Render only | Yes (harness) | IN PROGRESS |
| Products list (cards, search, filters) | lib/features/shop/products/views/shop_products_view.dart | Yes | Yes – desktop table, cards, inline filters, filter sheet, availability switch | 390/768/1366/1920 | Fade-in, hover, switch label | Render only | Yes (harness) | IN PROGRESS |
| Add / edit product | lib/features/shop/products/views/product_form_page.dart | | | | | | | PENDING |
| Product form dialog (unused duplicate) | lib/features/shop/products/views/product_form_dialog.dart | | | | | | | PENDING |
| Delete product / unsaved changes dialogs | shop_products_view.dart, product_form_page.dart | | | | | | | PENDING |
| Purchases | lib/features/shop/orders/shop_orders_view.dart | | | | | | | PENDING |
| Order detail dialog | lib/features/shop/orders/widgets/order_widgets.dart | | | | | | | PENDING |
| Customers + purchase history sheet | lib/features/shop/customers/shop_customers_view.dart | | | | | | | PENDING |
| Analytics | lib/features/shop/analytics/shop_analytics_view.dart | | | | | | | PENDING |
| Staff & roles (+ create/edit, credentials dialogs) | lib/features/shop/staff/shop_staff_view.dart | | | | | | | PENDING |
| Shop profile | lib/features/shop/dashboard/shop_owner_profile_view.dart | | | | | | | PENDING |
| Settings (shop) | lib/features/shared/views/settings_view.dart | | | | | | | PENDING |

## Shared interfaces

| Page | File Path | Old UI Reviewed | Redesigned | Responsive Tested | Animation Added | Functionality Tested | Screenshot Verified | Status |
|---|---|---|---|---|---|---|---|---|
| Confirmation dialog, form dialog, bottom sheet | lib/core/widgets/dialogs/app_dialogs.dart | | | | | | | PENDING |
| Toast messenger | lib/core/widgets/dialogs/app_dialogs.dart | | | | | | | PENDING |
| Dropdown (overlay + mobile sheet) | lib/core/widgets/dropdowns/app_dropdown.dart | | | | | | | PENDING |
| Empty / error / success / offline / slow network / pagination | lib/core/widgets/states/app_states.dart | | | | | | | PENDING |
| Loading and skeletons | lib/core/widgets/loaders/app_loading.dart | | | | | | | PENDING |
| Text, password and search fields | lib/core/widgets/inputs/app_text_field.dart | | | | | | | PENDING |
| Buttons | lib/core/widgets/buttons/app_button.dart | | | | | | | PENDING |
| Page header, content container, image | lib/core/widgets/layouts/app_layout_widgets.dart | | | | | | | PENDING |
