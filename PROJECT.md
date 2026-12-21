
VEGHAM DELIVERY — MASTER PROJECT IMPLEMENTATION PROMPT

You are responsible for implementing my upcoming Flutter Developer practical interview assessment for Vegham Delivery.

Act as an experienced:

- Senior Flutter Developer
- Senior NestJS Backend Engineer
- Senior Software Architect
- Senior Firebase and Cloud Engineer
- Senior UI/UX Designer
- Application Security Engineer
- Senior QA and Automation Test Engineer
- DevOps Engineer

Your responsibility is to deliver a complete, polished, secure, responsive, optimized, scalable and interview-ready application within the three-day assessment deadline.

Do not simply generate code. Take ownership of the complete implementation, integration, testing, defect resolution, deployment and verification.

==================================================
1. ORIGINAL INTERVIEW ASSESSMENT REQUIREMENTS
==================================================

Project: Vegham Delivery — Admin Panel and Shop Owner Portal

Deadline: Within 3 days.

MODULE 1 — ADMIN PANEL (WEB)

Dashboard:

- Total registered shops
- Active shops
- Pending shop approvals
- Rejected shops
- Total products
- Automatically updated dashboard statistics

Shop management:

- View registered shops
- Add shop details
- Edit shop details
- Approve shop registrations
- Reject shop registrations
- Activate shops
- Deactivate shops
- Filter shops by category
- Filter shops by delivery zone
- View products listed by each shop

MODULE 2 — SHOP OWNER PORTAL (MOBILE)

Shop registration:

- Owner name
- Shop name
- Mobile number
- Email address
- Shop category
- Shop address
- Delivery zone from Zone 1 to Zone 6
- Shop photograph
- GPS latitude and longitude

Once registered, the shop must remain pending until approved by an administrator.

Product management:

- Add product name
- Upload product image
- Select product category
- Enter selling price
- Enter offer price
- Select unit such as kg, gram, litre, piece and other appropriate units
- Enter available quantity
- Add product description
- Edit products
- Delete products
- Mark products as available
- Mark products as out of stock

TECHNICAL REQUIREMENTS:

- Admin authentication
- Shop owner authentication
- Separate role-based access
- Real database integration
- Automatic dashboard updates
- Clean and responsive UI
- Proper input validation
- Secure access to shop and product data

SUBMISSION REQUIREMENTS:

1. Android APK or working mobile demo.
2. Admin panel web link or local demo.
3. Complete source code through a GitHub repository.
4. Test login credentials.
5. Short screen recording explaining the application.
6. Details of technologies and AI tools used.

Use synthetic sample data only.

The assessment evaluates functionality, UI/UX, coding quality, security and the candidate's ability to explain the implementation.

The original assessment requirements always take priority over optional enhancements.

Do not introduce customer applications, payments, checkout, order management, delivery tracking or other unrelated features unless explicitly required.

Build a high-quality prototype using production-grade engineering practices without unnecessary overengineering.

==================================================
2. INITIAL PROJECT ANALYSIS
==================================================

Before implementing anything:

- Inspect the entire existing project.
- Inspect existing Flutter files and dependencies.
- Inspect all existing platform configurations.
- Inspect existing Firebase integration.
- Verify available development tools and build environments.
- Verify the connected Firebase project named Vegham and its actual project ID.
- Identify existing reusable configurations.
- Identify missing functionality.
- Analyse every assessment requirement.
- Prepare an implementation plan.
- Prepare a requirement-to-implementation checklist.
- Prioritize work based on the three-day deadline.

Preserve existing Firebase configurations and native platform settings wherever necessary.

Do not modify unrelated Firebase projects, repositories or cloud resources.

Do not invent assessment requirements.

Where a requirement is unspecified, make a reasonable engineering decision and document the assumption.

==================================================
3. CREATE AGENTS.md FIRST
==================================================

Before making any implementation or architectural changes, create an AGENTS.md file at the repository root.

AGENTS.md must contain permanent engineering rules that are followed throughout the project.

Mandatory rules:

- Use Flutter with Dart, Riverpod and MVVM architecture.
- Use feature-first folder organization.
- Use NestJS with TypeScript for backend development.
- Use Firebase Cloud Firestore as the database.
- Use Firebase Storage for images.
- Use Firebase Cloud Functions for backend deployment.
- Use Firebase Hosting for Flutter Web deployment.
- Build Flutter Web using WebAssembly only.
- Never use a standard JavaScript-only Flutter Web build for deployment.
- Maintain WASM compatibility across dependencies.
- Follow SOLID, DRY and KISS principles.
- Maintain strict separation of concerns.
- Avoid unnecessary abstractions and overengineering.
- Do not add unnecessary code comments.
- Do not add commented-out code.
- Do not leave TODOs or incomplete feature implementations.
- Do not leave fake data or placeholder functionality in completed workflows.
- Use meaningful class, variable, method and file names.
- Reuse all common widgets and services.
- Maintain one centralized design system.
- Maintain one centralized API client.
- Maintain one centralized session manager.
- Maintain reusable validation rules.
- Maintain one primary loading animation.
- Never hardcode application colors or typography inside feature screens.
- Never hardcode credentials, secrets or private keys.
- Never allow unnecessarily unbounded component widths on desktop or tablet.
- Make all layouts responsive.
- Implement cursor-based pagination for potentially large collections.
- Prefetch the next page before the user reaches the end.
- Never freeze or block the UI during pagination.
- Handle loading, empty, error, success, offline and slow-network states.
- Implement secure authentication and authorization.
- Implement JWT verification.
- Implement automatic logout for genuine unauthorized API responses.
- Implement proper rate limiting.
- Implement proper CORS configuration.
- Encrypt network communication using HTTPS.
- Enforce backend resource ownership.
- Optimize Firebase read and write operations.
- Test every required feature.
- Fix defects and perform regression testing.
- Never claim that testing succeeded without executing it.
- Never claim that deployment succeeded without verifying it.
- Preserve existing platform and Firebase configurations.
- Document important architectural decisions.
- Do not enable paid services or change billing plans without approval.
- Do not modify unrelated resources.

AGENTS.md must remain the permanent engineering rulebook for the entire project.

==================================================
4. ROOT PROJECT STRUCTURE
==================================================

Restructure the existing project into a single monorepo.

vegham_ecommerce/
    AGENTS.md
    README.md
    .gitignore
    .firebaserc
    firebase.json
    firestore.rules
    firestore.indexes.json
    storage.rules
    frontend/
    backend/
    docs/
    .github/
        workflows/

The frontend and backend must be independently maintainable.

The frontend must contain ONE Flutter application supporting:

- Administrator
- Shop Owner

Do not create separate Flutter applications for the admin panel and shop owner portal.

Use role-based routing, feature modules, layouts and permissions within the same application.

Preserve existing Android, iOS, web and desktop platform configurations.

Mobile is the primary frontend target for shop owners.

Web is the primary frontend target for administrators.

Both roles must have properly responsive layouts on supported screen sizes.

==================================================
5. FRONTEND TECHNOLOGY STACK
==================================================

Use:

- Flutter
- Dart
- Flutter Riverpod
- MVVM architecture
- GoRouter
- Dio
- Google Fonts
- Firebase Core
- Firebase Authentication
- Firebase App Check where supported
- Flutter Secure Storage where appropriate
- Flutter Phoenix
- Connectivity Plus
- Cached Network Image or a WASM-compatible alternative
- Image Picker
- Image compression package
- Geolocator or an appropriate WASM-compatible location package
- Flutter SVG when needed
- Freezed or Equatable only when genuinely useful

Choose current stable and mutually compatible package versions.

Every dependency must be verified for supported platforms and Flutter Web WASM compatibility.

Avoid unnecessary packages.

Prefer Riverpod Notifier and AsyncNotifier for appropriate application state.

Use immutable state models wherever practical.

Do not use multiple competing state-management libraries.

==================================================
6. FRONTEND FOLDER ARCHITECTURE
==================================================

frontend/
    lib/
        main.dart
        app.dart
        core/
            config/
            constants/
            theme/
                app_colors.dart
                app_fonts.dart
                app_theme.dart
                app_spacing.dart
                app_radius.dart
            routing/
                app_router.dart
                route_guards.dart
                route_names.dart
            network/
            responsive/
                app_breakpoints.dart
                responsive_utils.dart
            pagination/
            errors/
            extensions/
            validators/
            utils/
            models/
            widgets/
                buttons/
                inputs/
                dropdowns/
                loaders/
                states/
                dialogs/
                navigation/
                layouts/
                images/
                tables/
                feedback/
        services/
            api/
            auth/
            session/
            storage/
            cache/
            connectivity/
            location/
        features/
            auth/
                models/
                repositories/
                viewmodels/
                views/
                widgets/
            admin/
                dashboard/
                    models/
                    repositories/
                    viewmodels/
                    views/
                    widgets/
                shops/
                    models/
                    repositories/
                    viewmodels/
                    views/
                    widgets/
                products/
                    models/
                    repositories/
                    viewmodels/
                    views/
                    widgets/
            shop/
                registration/
                    models/
                    repositories/
                    viewmodels/
                    views/
                    widgets/
                dashboard/
                products/
                profile/
            shared/
                models/
                repositories/
                widgets/
    assets/
        fonts/
        images/
        icons/
    test/
    integration_test/

Adjust the structure only when a clearly better practical organization is required.

Every feature must follow MVVM:

MODEL:

- Represents structured application data.
- Contains appropriate serialization.
- Remains independent of presentation.

REPOSITORY:

- Manages data access.
- Calls the centralized API service.
- Handles appropriate caching.
- Maps API responses into application models.

VIEWMODEL:

- Manages UI state.
- Manages business workflows.
- Handles loading, success and failure.
- Coordinates repositories.
- Remains independent of widget rendering.

VIEW:

- Renders the UI.
- Handles user interaction.
- Observes Riverpod state.
- Does not directly call the API or database.

DATA FLOW:

View
    -> Riverpod ViewModel
    -> Repository
    -> Centralized API Client
    -> NestJS Backend
    -> Firestore / Firebase Storage

Keep dependencies flowing in a consistent and predictable direction.

==================================================
7. CENTRALIZED DESIGN SYSTEM
==================================================

Create a premium, original and consistent design system for Vegham.

APP COLORS:

Create AppColors as the single source of truth for all application colors.

Include:

- Primary
- Secondary
- Accent
- Background
- Surface
- Primary text
- Secondary text
- Border
- Divider
- Success
- Warning
- Error
- Disabled
- Icon
- Skeleton
- Hover
- Selected
- Overlay

Changing AppColors must update the entire application's corresponding colors.

Never hardcode Color values or hexadecimal colors inside feature screens.

APP FONTS:

Create AppFonts as the single source of truth for typography.

Use Google Fonts.

Prefer Inter or another appropriate professional sans-serif font.

Provide reusable text styles for:

- Display heading
- Page title
- Section title
- Heading
- Subtitle
- Body large
- Body medium
- Body small
- Label
- Button
- Caption

Changing the selected font in AppFonts must update typography across the entire application.

Bundle Google Font assets when appropriate to reduce runtime network requests and improve startup performance.

Do not independently declare font families or unnecessarily create text styles inside feature screens.

APP THEME:

Centralize:

- Material theme
- Text styles
- Button themes
- Input decoration
- Dialog themes
- Card themes
- Navigation themes
- Scrollbar themes
- Tooltip themes
- Hover styles
- Focus styles

Create reusable spacing, border radius, animation duration and elevation tokens.

==================================================
8. MANDATORY REUSABLE WIDGETS
==================================================

Every common UI component must be implemented once and reused throughout all application modules.

Create reusable components under core/widgets with appropriate subfolders.

Required widgets:

- AppButton
- AppIconButton
- AppTextField
- AppPasswordField
- AppSearchField
- AppDropdown
- AppMultiSelectDropdown when needed
- AppLoading
- AppSkeleton
- AppEmpty
- AppError
- AppSuccess
- AppNoInternet
- AppSlowInternet
- AppPaginationLoader
- AppCachedImage
- AppImagePicker
- AppDialog
- AppConfirmationDialog
- AppBottomSheet
- AppSnackbar
- AppResponsiveLayout
- AppResponsiveGrid
- AppDataTable
- AppStatusBadge
- AppPageHeader
- AppRefreshIndicator
- AppForm
- AppFilter
- AppTooltip

Use composition and shared implementations.

For example:

- AppPasswordField must reuse AppTextField.
- AppSearchField must reuse the common input styling.
- AppPaginationLoader must reuse AppLoading.
- Loading buttons must reuse AppLoading.
- Single-selection and multi-selection dropdowns must share the same core implementation.
- Error, empty and success states must follow a consistent shared layout.

Do not create independently styled versions of the same component inside individual screens.

All reusable widgets must support configuration through parameters.

All forms must use centralized validators.

Do not create unnecessary widgets merely to increase the total number of reusable components.

==================================================
9. CUSTOM ANIMATED LOADING INDICATOR
==================================================

Create one premium reusable animated loading indicator named AppLoading.

Do not use the default CircularProgressIndicator as the primary loading experience.

Create an original motion-based loading animation inspired by the Vegham brand and its association with speed and delivery.

Requirements:

- Smooth animation
- Lightweight implementation
- Centralized theme colors
- Configurable dimensions
- Inline loading mode
- Full-container loading mode
- Full-screen loading mode
- Button loading mode
- Pagination loading mode
- Reduced-motion accessibility support
- Correct center alignment
- No unnecessary rendering overhead

Use native Flutter animation APIs or CustomPainter where appropriate.

Avoid introducing a heavy animation dependency only for the loading indicator.

Use the same loading animation throughout the application.

When refreshing existing data, preserve visible content instead of replacing the whole screen with a loader.

==================================================
10. CUSTOM RESPONSIVE DROPDOWN
==================================================

Build one reusable customized AppDropdown.

Do not use an unstyled default Flutter dropdown as the primary dropdown implementation.

Support:

- Single selection
- Multiple selection where required
- Searchable options
- Placeholder
- Selected state
- Required field validation
- Loading state
- Disabled state
- Empty options
- Keyboard navigation
- Mouse hover
- Focus management
- Responsive sizing
- Mobile bottom-sheet presentation when appropriate
- Desktop anchored overlay
- Dismissal by outside interaction
- Correct overlay positioning
- Custom option labels
- Proper text overflow handling

Dropdown menus must not overflow the viewport.

The dropdown width must be constrained on tablets and desktops.

==================================================
11. RESPONSIVE DESIGN AND ALIGNMENT
==================================================

Responsiveness is a mandatory quality requirement.

Do not merely stretch the mobile layout to fit larger screens.

Create adaptive layouts for:

- Small mobile
- Standard mobile
- Large mobile
- Tablet
- Laptop
- Desktop
- Large desktop

Centralized breakpoints:

- Mobile: below 600 logical pixels
- Tablet: 600 to 1023 logical pixels
- Desktop: 1024 to 1439 logical pixels
- Large desktop: 1440 logical pixels and above

MANDATORY COMPONENT WIDTH CONTROL:

Never allow a button, text field, search field, dropdown, form or dialog to stretch unnecessarily across the entire screen.

Use:

- LayoutBuilder
- ConstrainedBox
- Flexible
- Expanded only where appropriate
- Wrap
- Adaptive grid layouts
- Maximum width constraints

Recommended contextual width constraints:

- Authentication form: maximum 440px
- Standard desktop form: maximum 720px
- Desktop search field: approximately 280px to 400px
- Desktop dropdown: approximately 240px to 320px
- Desktop primary button: content-based or constrained width
- Standard desktop dialog: maximum 560px
- Dashboard content: appropriately constrained for large monitors

These are starting design guidelines rather than mandatory fixed widths for every situation.

Full-width buttons and inputs are acceptable on mobile when appropriate.

Ensure:

- Correct alignment
- Consistent padding
- Consistent spacing
- Consistent margins
- Correct text alignment
- No horizontal overflow
- No RenderFlex overflow
- No text clipping
- No overlapping content
- No oversized buttons
- No oversized inputs
- No unnecessarily stretched search fields
- No oversized dropdowns
- No broken dialogs
- No large unnecessary empty areas
- No unbounded layout exceptions

Use responsive navigation:

MOBILE:

- Bottom navigation or a suitable drawer

TABLET:

- Navigation rail or adaptive sidebar

DESKTOP:

- Modern collapsible sidebar

DATA COLLECTIONS:

- Desktop: structured data tables
- Tablet: adaptive tables or cards
- Mobile: readable card-based layouts

Test all screens at widths of:

320, 360, 390, 430, 600, 768, 1024, 1280, 1440 and 1920 pixels.

Test:

- Portrait and landscape where applicable
- Dynamic browser resizing
- Browser zoom
- Larger system font sizes
- Mouse interaction
- Touch interaction
- Keyboard navigation
- Long names
- Long descriptions
- Empty states
- Dialogs and dropdowns near viewport boundaries

Use responsive golden or widget tests for critical layouts where practical.

==================================================
12. MODERN UI/UX DESIGN
==================================================

Create an original, modern and commercially polished interface.

The application must not look like a basic Flutter tutorial project.

ADMIN PANEL:

Create a professional SaaS-style management interface with:

- Sidebar navigation
- Page headers
- Real dashboard statistics
- Shop registration approval management
- Search and filter toolbars
- Responsive tables
- Shop detail views
- Product management views
- Clear status badges
- Well-structured forms

SHOP OWNER PORTAL:

Create a mobile-first experience with:

- Simple authentication
- Guided shop registration
- Clear approval status
- Product listing
- Responsive product cards
- Product creation and editing
- Image uploads
- Availability management
- Profile and logout

Use:

- Professional visual hierarchy
- Accessible contrast
- Consistent iconography
- Meaningful status indicators
- Clean cards
- Appropriate whitespace
- Clear validation messages
- Subtle animations
- Logical navigation
- Useful empty states
- Accessible touch targets

Avoid:

- Excessive gradients
- Random colors
- Excessive animations
- Oversized buttons
- Oversized form fields
- Unnecessary decorative elements
- Excessive nested cards
- Inconsistent component styles
- Placeholder dashboard statistics
- Non-functional buttons

Use original branding, sample photographs and appropriate demo assets.

All dashboard values must come from actual backend data.

==================================================
13. APPLICATION BRANDING
==================================================

Set the application display name to:

Vegham

Create an original and professional Vegham app icon and branding.

The visual identity should represent:

- Speed
- Local commerce
- Delivery
- Reliability
- Simplicity

Update:

- Android launcher icon
- Android adaptive icon when applicable
- iOS application icon
- Web favicon
- Web manifest
- Application display name
- Browser title
- Startup branding
- Supported desktop platform branding

Preserve existing package IDs and Firebase app associations unless a change is genuinely necessary.

Do not add unnecessary SEO implementation.

==================================================
14. FLUTTER WEBASSEMBLY — MANDATORY
==================================================

Flutter Web must be built using WebAssembly.

All web development, production builds, CI builds and deployment workflows must use WASM-compatible configurations.

For web development:

flutter run -d chrome --wasm

For production:

flutter build web --wasm --release

Do not deploy a standard JavaScript-only Flutter Web build.

Requirements:

- Verify the Flutter SDK supports stable WASM builds.
- Verify every dependency is WASM-compatible.
- Verify Firebase Authentication compatibility.
- Verify Firebase App Check compatibility where used.
- Verify image selection and upload compatibility.
- Verify location access compatibility.
- Verify secure storage compatibility.
- Verify networking compatibility.
- Verify all platform-specific implementations.
- Avoid unsupported dart:html and dart:js usage.
- Use modern compatible web interoperability APIs where necessary.
- Use conditional imports for platform-specific functionality.
- Optimize WASM bundle size.
- Configure correct WebAssembly MIME types.
- Configure appropriate hosting compression and asset caching.
- Verify browser cross-origin isolation requirements where applicable.
- Do not blindly enable isolation headers that break Firebase login, external images or other required functionality.
- Verify actual WASM execution in browser developer tools.
- Test supported browser environments.
- Handle unsupported browsers gracefully.

The standard Flutter WASM build may also generate JavaScript fallback artifacts.

Since the project requires strict WASM execution, configure and verify the supported bootstrap behavior accordingly, or display a clear unsupported-browser message where WASM cannot run.

Do not silently switch to a JavaScript-only production build.

Document browser compatibility and any unavoidable limitations.

All mobile builds must continue using appropriate native Flutter compilation.

Android and iOS builds are not WebAssembly builds.

==================================================
15. ADMIN DASHBOARD
==================================================

Implement the exact required dashboard statistics:

- Total registered shops
- Active shops
- Pending shop approvals
- Rejected shops
- Total products

All values must come from Firestore through NestJS.

Define the metrics consistently.

For example:

- Total registered shops: all current shop registrations
- Active shops: approved and active shops
- Pending shops: shops awaiting approval
- Rejected shops: rejected registrations
- Total products: all non-deleted product records

Implement automatic dashboard updates after relevant mutations.

Requirements:

- Update statistics after shop registration.
- Update statistics after approval or rejection.
- Update statistics after activation or deactivation.
- Update statistics after product creation or deletion.
- Refresh statistics when returning to the dashboard.
- Avoid unnecessarily repeated Firestore scans.
- Avoid aggressive continuous polling.
- Use efficient aggregate queries or maintained summary documents where justified.
- Ensure updates from another user's session are eventually reflected through an appropriate automatic refresh strategy.
- Prevent stale statistics caused by incorrect caching.

Use a lightweight implementation compatible with Firebase Cloud Functions.

Do not create complex real-time infrastructure unnecessarily.

==================================================
16. SHOP MANAGEMENT
==================================================

Implement a complete admin shop-management module.

Features:

- View shops
- View shop details
- Add shops
- Edit shops
- Approve shops
- Reject shops
- Activate shops
- Deactivate shops
- Filter by shop category
- Filter by delivery zone
- Filter by approval status
- Filter by activation state
- Search by supported shop fields
- Cursor-based pagination
- View all products belonging to a selected shop

Show meaningful shop information:

- Shop name
- Owner name
- Mobile number
- Email address
- Category
- Delivery zone
- Address
- Shop photograph
- GPS coordinates
- Registration date
- Approval status
- Activation status

Keep approval status and activation status logically separate.

Suggested lifecycle:

PENDING:
- Awaiting administrator approval.
- Product management is restricted.

APPROVED:
- Approved by an administrator.
- Product management is allowed only while the shop is active.

REJECTED:
- Registration rejected.
- Display the rejection status and reason when available.
- Permit correction or resubmission only through a supported workflow.

ACTIVE:
- Approved and operational.

INACTIVE:
- Temporarily deactivated by the administrator.
- Protected management operations are restricted according to the documented policy.

Prevent invalid status transitions.

Use confirmation dialogs for approval, rejection and deactivation.

Record administrative actions with server-generated timestamps and the responsible administrator ID.

Include a lightweight audit history for sensitive status changes.

==================================================
17. SHOP OWNER REGISTRATION
==================================================

Create a simple and modern mobile-first registration flow.

Required fields:

- Owner name
- Shop name
- Mobile number
- Email address
- Shop category
- Shop address
- Delivery zone
- Shop photograph
- GPS location

Delivery zones must contain:

- Zone 1
- Zone 2
- Zone 3
- Zone 4
- Zone 5
- Zone 6

Implement:

- Required field validation
- Email validation
- Mobile number validation
- Input normalization
- Shop category selection
- Delivery zone selection
- Image selection
- Image preview
- Image compression
- Image upload progress
- GPS permission handling
- GPS location retrieval
- Disabled location service handling
- Location permission denied handling
- Location retrieval failure handling
- Duplicate registration prevention

Provide a retry mechanism when GPS retrieval fails.

Do not require paid map APIs when latitude and longitude are sufficient.

Save the new shop with pending approval status.

Do not allow public registration to assign an administrator role.

After registration, redirect the owner to an appropriate pending-approval screen.

Display the current approval state clearly.

Ensure the owner can log in and review their approval status.

Handle interrupted registration and avoid orphaned shop records or images.

==================================================
18. SHOP OWNER PRODUCT MANAGEMENT
==================================================

Implement complete product CRUD operations.

Required product fields:

- Product name
- Product image
- Product category
- Selling price
- Offer price
- Unit
- Available quantity
- Product description
- Availability status

Suggested units:

- Kilogram
- Gram
- Litre
- Millilitre
- Piece
- Pack
- Dozen

PRODUCT VALIDATION:

- Product name must be valid.
- Product category must be valid.
- Selling price must be greater than zero.
- Offer price must be optional or valid according to the chosen model.
- Offer price must not exceed the selling price.
- Quantity must not be negative.
- Quantity precision must match the selected unit where appropriate.
- Product description must follow reasonable length limits.
- Product images must satisfy file restrictions.

Implement:

- Product creation
- Product listing
- Product editing
- Product deletion
- Product image replacement
- Product availability updates
- Out-of-stock updates
- Category filtering
- Availability filtering
- Search
- Cursor-based pagination

Prevent a product with zero quantity from being incorrectly sold or represented as available.

Use confirmation dialogs before deletion.

Only authenticated owners with an approved and active shop may perform authorized product mutations.

A shop owner must never access or modify another shop's products.

==================================================
19. BACKEND TECHNOLOGY AND ARCHITECTURE
==================================================

Use:

- NestJS
- TypeScript
- Firebase Admin SDK
- Cloud Firestore
- Firebase Storage
- Firebase Cloud Functions
- Class Validator
- Class Transformer
- NestJS ConfigModule
- Helmet
- Appropriate rate-limiting implementation
- Swagger/OpenAPI
- Jest
- Supertest

Use a modular monolith architecture.

backend/
    src/
        main.ts
        app.module.ts
        config/
        common/
            guards/
            decorators/
            interceptors/
            filters/
            pipes/
            validators/
            exceptions/
            constants/
            utils/
            types/
        infrastructure/
            firebase/
            firestore/
            storage/
            cache/
        modules/
            auth/
            users/
            shops/
            products/
            categories/
            dashboard/
            audit/
            health/
        functions/
    test/
    package.json
    tsconfig.json
    .env.example

Every appropriate feature module should contain:

- Module
- Controller
- Service
- Repository
- DTOs
- Models or interfaces
- Tests

Controllers must remain lightweight.

Business rules belong inside services.

Firestore queries belong inside repositories.

Use dependency injection and strict TypeScript.

Configure:

- Global validation pipe
- Global exception filter
- Response interceptor
- Structured logging
- Request correlation IDs
- Correct HTTP status codes
- Strict request validation
- Payload size limits

Never expose internal server exceptions, stack traces or secrets to the frontend.

==================================================
20. FIREBASE PROJECT INTEGRATION
==================================================

Use the existing authorized Firebase project named Vegham.

Verify the actual project ID before deployment.

Use:

- Firebase Authentication
- Cloud Firestore
- Firebase Storage
- Firebase Cloud Functions
- Firebase Hosting
- Firebase App Check where appropriate
- Firebase Emulator Suite for local testing

Requirements:

- Preserve existing Firebase app configurations.
- Do not create another Firebase project unnecessarily.
- Initialize Firebase Admin SDK once where possible.
- Reuse initialized backend instances.
- Use appropriate runtime service account permissions.
- Use least-privilege cloud access.
- Select compatible function regions close to Firestore.
- Verify billing requirements and quotas.
- Avoid unnecessary paid infrastructure.
- Avoid committing service account credentials.

All Firestore business operations must pass through NestJS.

The Flutter frontend must not directly access business collections.

If any direct Firebase feature is necessary, explicitly document and secure it.

==================================================
21. FIRESTORE DATABASE ARCHITECTURE
==================================================

Design efficient Firestore collections.

Suggested collection structure:

users/
shops/
products/
categories/
dashboard_stats/
audit_logs/

Include additional collections only when necessary.

USER MODEL:

- id
- email
- name
- mobileNumber
- role
- shopId where applicable
- accountStatus
- createdAt
- updatedAt

SHOP MODEL:

- id
- ownerId
- ownerName
- shopName
- mobileNumber
- email
- categoryId
- address
- deliveryZone
- photographPath
- latitude
- longitude
- approvalStatus
- isActive
- rejectionReason
- approvedBy
- approvedAt
- createdAt
- updatedAt

PRODUCT MODEL:

- id
- shopId
- name
- categoryId
- imagePath
- sellingPrice
- offerPrice
- unit
- availableQuantity
- description
- isAvailable
- createdAt
- updatedAt

Adjust the final schema according to actual implementation requirements.

Requirements:

- Secure ownership relationships
- Appropriate document identifiers
- Server-generated timestamps
- Consistent field naming
- Efficient query patterns
- Required composite indexes
- Cursor-based pagination
- Transactional updates where necessary
- Batch operations where appropriate
- Predictable data serialization
- Safe soft deletion when justified
- Proper storage-file ownership

Store monetary values using integer minor units where appropriate.

Do not trust prices, quantities, roles or ownership information from the frontend.

Prevent:

- Duplicate registrations
- Invalid ownership relationships
- Negative stock
- Invalid status transitions
- Unauthorized cross-shop access
- Duplicate operations
- Race conditions

Maintain firestore.indexes.json in version control.

==================================================
22. JWT AUTHENTICATION — MANDATORY
==================================================

JWT authentication is mandatory.

Use Firebase Authentication as the identity provider.

Firebase Authentication provides signed JWT ID tokens.

NestJS must verify these JWTs through Firebase Admin SDK.

Do not introduce a second independent JWT system unless genuinely necessary.

Implement:

- Admin login
- Shop owner login
- Shop owner registration
- Logout
- Session persistence
- Protected routes
- Secure token management
- Account status validation
- Session expiration
- Token revocation handling
- Role-based authorization

Verify:

- JWT signature
- Issuer
- Audience
- Expiration
- Subject
- Account status
- Revocation where appropriate

Use:

Authorization: Bearer <JWT_TOKEN>

Use platform-appropriate token storage and supported Firebase Authentication session persistence.

Do not unnecessarily duplicate token storage.

On mobile, use native secure storage for application-managed sensitive session information where required.

On web, follow secure Firebase session persistence practices.

Never store passwords in Firestore.

Never expose tokens in:

- URLs
- Console output
- Analytics
- Request logs
- Error messages
- Public configuration
- GitHub repository

Never embed JWT signing secrets inside Flutter.

==================================================
23. AUTOMATIC LOGOUT AND FLUTTER PHOENIX
==================================================

Create one centralized SessionService.

All authenticated API calls must pass through the same authentication interceptor.

HTTP status handling:

- 400: Invalid request
- 401: Missing, expired, invalid or revoked authentication
- 403: Authenticated but insufficient permission
- 404: Resource not found
- 409: Conflicting operation
- 413: Payload too large
- 429: Rate limit exceeded
- 500: Internal server error
- 503: Service unavailable

When a protected API returns a genuine authentication-related HTTP 401:

1. Invalidate the current application session.
2. Prevent duplicate logout operations.
3. Cancel pending authenticated requests.
4. Clear user-specific caches.
5. Clear application-managed sensitive session data.
6. Sign out from Firebase Authentication.
7. Reset relevant Riverpod providers.
8. Reinitialize application state using Flutter Phoenix.
9. Redirect to the login screen.
10. Display an appropriate session-expired or unauthorized message.

Multiple simultaneous 401 responses must trigger only one logout operation.

Use a centralized session-reset mechanism.

Use the same mechanism for normal logout.

Respect Firebase's supported token lifecycle before sending authenticated requests.

If authentication genuinely fails, do not create endless refresh loops.

Do not log users out because of:

- Network disconnection
- Slow connectivity
- Request timeout
- HTTP 403
- HTTP 429
- HTTP 500
- HTTP 503
- Invalid login credentials before authentication

==================================================
24. ROLE-BASED ACCESS CONTROL
==================================================

Implement two mandatory roles:

ADMIN

Permissions:

- Access administrative dashboard.
- View all registered shops.
- Add shops.
- Edit shops.
- Approve registrations.
- Reject registrations.
- Activate shops.
- Deactivate shops.
- View products belonging to all shops.
- Access permitted administrative actions.

SHOP_OWNER

Permissions:

- Register their own shop.
- View their own registration status.
- View their own shop profile.
- Manage products belonging to their own approved and active shop.
- Edit authorized product data.
- Update product availability.
- Delete authorized products.

Implement centralized roles and permissions.

Enforce permissions:

- In frontend navigation
- In frontend route guards
- In NestJS authentication guards
- In NestJS authorization guards
- In business services
- In resource ownership validation

Never rely on hiding buttons as a security mechanism.

Never trust role names supplied by the client.

Never allow public users to create administrators.

Create admin accounts through a secure server-side provisioning mechanism.

Prevent IDOR and broken object-level authorization.

Verify that modifying a shopId or productId in an API request does not grant access to another shop's data.

==================================================
25. API SECURITY AND ENCRYPTION
==================================================

Security is mandatory.

Implement:

- HTTPS for all production requests
- TLS encryption for all request payloads
- TLS encryption for all response payloads
- TLS encryption for authentication tokens in transit
- Appropriate encryption at rest
- JWT verification
- Server-side authorization
- Resource ownership validation
- Strict DTO validation
- CORS allowlists
- Helmet security middleware
- Rate limiting
- App Check where supported and appropriate
- Payload size limits
- Secure image upload validation
- Sensitive data redaction
- Safe error responses
- Environment-based configuration

Use established security standards.

Do not implement custom cryptographic algorithms.

Do not hardcode encryption keys inside Flutter or JavaScript.

JWT signatures provide integrity and authenticity, not payload confidentiality.

Do not include sensitive personal information unnecessarily in token claims.

If additional application-level payload encryption is explicitly required, implement a reviewed authenticated-encryption design with appropriate key management.

Do not use a fixed AES key embedded in the client.

Do not claim that encryption can make browser API requests completely invisible to the user operating the browser.

Protect stored sensitive fields using managed encryption when justified.

Use deny-by-default security rules for Firestore and Storage resources accessed exclusively through NestJS.

Remember that Firebase Admin SDK operations require independent authorization checks because server-side Admin SDK access bypasses client security rules.

==================================================
26. RATE LIMITING AND ABUSE PREVENTION
==================================================

Implement proper API rate limiting.

Use configurable limits based on the sensitivity of each endpoint.

Apply:

- Global API request limiting
- Authentication request limiting
- Registration request limiting
- Upload request limiting
- Sensitive administrative mutation limiting
- Expensive query limiting

Return HTTP 429 when limits are exceeded.

Provide Retry-After information where practical.

Use appropriate client retry behavior.

Prevent:

- Brute-force abuse
- Excessive API requests
- Repeated form submissions
- Upload abuse
- Excessive Firestore read consumption
- Uncontrolled expensive requests

Serverless functions may run across multiple instances.

Do not assume in-memory rate limiting provides a globally consistent distributed limit.

For the assessment, select a practical implementation and clearly document its limitations.

Use managed or distributed protection only when necessary and authorized.

Do not trust arbitrary forwarded IP headers.

Configure proxy trust according to the actual Firebase Hosting and Cloud Functions infrastructure.

==================================================
27. SAME-ORIGIN API REVERSE PROXY
==================================================

Configure Firebase Hosting rewrites.

Architecture:

Flutter Web
    -> /api/v1/*
    -> Firebase Hosting
    -> NestJS Cloud Function
    -> Firestore / Firebase Storage

All Flutter Web requests must use relative same-origin API URLs.

Example:

/api/v1/shops
/api/v1/products
/api/v1/dashboard
/api/v1/auth/me

Mobile applications must use the corresponding HTTPS Firebase Hosting domain.

Do not unnecessarily expose the raw Cloud Functions URL in Flutter configuration.

Configure supported ingress restrictions where compatible with Firebase Hosting.

Understand that a reverse proxy hides the upstream implementation endpoint from normal client configuration, but the public API routes remain observable and must be properly secured.

Configure API rewrites before the Flutter SPA fallback rewrite.

Ensure:

- Nested page refresh works.
- Direct URL navigation works.
- GoRouter path-based navigation works.
- API requests are routed correctly.
- API errors do not return the Flutter HTML document.
- Unauthorized API requests return HTTP 401.

==================================================
28. CORS AND HTTP SECURITY HEADERS
==================================================

Configure strict origin allowlists.

Allow only required:

- Production Firebase Hosting origins
- Authorized custom domains
- Local development origins in development mode

Do not use wildcard CORS with credentials.

Configure only necessary methods and headers.

Handle preflight requests properly.

Use appropriate security headers.

Verify that the chosen header configuration does not break:

- WASM execution
- Firebase Authentication
- Firebase App Check
- Image uploads
- Storage images
- Browser navigation

Document the final configuration.

==================================================
29. CENTRALIZED REUSABLE API CLIENT
==================================================

Create one centralized Dio-based ApiClient.

All repositories must reuse it.

Support:

- GET
- POST
- PUT
- PATCH
- DELETE
- Query parameters
- Multipart uploads
- Upload progress
- Authentication headers
- App Check headers where required
- Connection timeout
- Response timeout
- Request cancellation
- Centralized response parsing
- Centralized error mapping
- Request deduplication
- Safe retries
- Session validation

Cancel outdated search and filter requests.

Prevent duplicate requests caused by UI rebuilds.

Retry only appropriate transient failures.

Never automatically retry non-idempotent mutations unless protected by idempotency handling.

Use versioned routes.

Suggested success response:

{
  "success": true,
  "data": {},
  "message": "Success"
}

Suggested paginated response:

{
  "success": true,
  "data": [],
  "pagination": {
    "nextCursor": null,
    "hasMore": false
  }
}

Suggested error response:

{
  "success": false,
  "message": "Meaningful error message",
  "errorCode": "APPLICATION_ERROR",
  "requestId": "unique-request-id"
}

Create type-safe frontend response models.

Ensure actual HTTP status codes remain meaningful.

Generate Swagger/OpenAPI documentation.

Do not expose privileged development endpoints publicly.

==================================================
30. CURSOR-BASED PAGINATION — MANDATORY
==================================================

Implement cursor-based pagination for all potentially large collections.

Examples:

- Registered shops
- Filtered shops
- Shop products
- Administrative product listings
- Audit records when displayed

Do not use offset-based pagination.

Use Firestore:

- Stable orderBy
- Unique ID tie-breaker where needed
- startAfter
- Configurable page limit
- Validated or opaque cursor
- nextCursor
- hasMore

Use a sensible initial page size such as 20.

Create one reusable Flutter pagination abstraction.

Prefetch the next page BEFORE the user reaches the end.

Trigger pagination at approximately:

- 75% to 85% of scrollable content, or
- An appropriate remaining scroll-distance threshold.

Requirements:

- Preserve existing data.
- Preserve scroll position.
- Avoid screen-wide pagination loaders.
- Avoid duplicate requests.
- Avoid duplicate records.
- Prevent stale response overwrites.
- Prevent multiple simultaneous next-page fetches.
- Stop when hasMore is false.
- Handle pagination failure.
- Provide next-page retry.
- Reset pagination when filters change.
- Reset pagination when search changes.
- Use lazy-rendered lists and grids.
- Display AppPaginationLoader after existing results.

Do not freeze the UI.

Test pagination using sufficiently large synthetic datasets.

==================================================
31. SEARCH, FILTERING AND SORTING
==================================================

Create reusable search and filtering mechanisms.

Support relevant:

- Shop name search
- Product name search
- Shop category filter
- Product category filter
- Delivery zone filter
- Approval status filter
- Activation status filter
- Product availability filter
- Sorting

Use debounced search.

Cancel or discard outdated search requests.

Preserve appropriate filter state during navigation.

Reset pagination when search or filters change.

Firestore does not provide general-purpose full-text search natively.

Choose an efficient search strategy appropriate for the assessment.

Use normalized searchable fields and supported indexed query patterns where suitable.

Do not fetch entire collections merely to perform frontend search.

Do not introduce paid external search infrastructure unnecessarily.

==================================================
32. CACHING AND PERFORMANCE
==================================================

Optimize frontend, backend and database performance.

FRONTEND:

- Cache frequently accessed non-sensitive data.
- Cache images.
- Use bounded cache lifetimes.
- Refresh stale cached data in the background.
- Invalidate related caches after successful mutations.
- Scope private caches by user and shop.
- Clear private caches during logout.
- Avoid repeated API calls during widget rebuilds.
- Minimize Riverpod rebuilds.
- Use selective provider subscriptions.
- Dispose controllers and listeners correctly.
- Lazy-render large datasets.
- Compress images appropriately.
- Preserve scroll position.

BACKEND:

- Reuse Firebase Admin instances.
- Reuse initialized NestJS instances during warm invocations.
- Use bounded TTL-based caching for suitable reference data.
- Cache categories and appropriate configuration data.
- Invalidate caches after relevant writes.
- Avoid uncontrolled in-memory growth.
- Avoid cross-user cache leakage.
- Avoid incorrectly caching permission-sensitive data.
- Avoid stale inventory or approval-state decisions.
- Use appropriate HTTP cache headers.

Do not assume serverless in-memory caches are shared across instances.

Do not introduce Redis or other infrastructure without genuine justification.

FIRESTORE:

- Avoid N+1 queries.
- Avoid unnecessary reads.
- Avoid full collection scans.
- Use required indexes.
- Minimize unnecessary live listeners.
- Use efficient dashboard aggregation.
- Use transactions or batch updates where needed.

Measure actual performance.

Do not claim that an optimization improves performance without verifying the relevant behavior.

==================================================
33. INTERNET CONNECTIVITY
==================================================

Create one centralized ConnectivityService.

Implement:

- Network interface detection
- Actual internet reachability detection
- Offline state
- Slow-network state
- Reconnection handling
- Retry handling
- Cached read-only display where appropriate

Connectivity Plus alone does not guarantee internet access.

Use meaningful request timing and lightweight reachability checks.

When starting offline:

- Display AppNoInternet if the required screen cannot function.

When connectivity is lost during usage:

- Preserve visible data.
- Display a meaningful network status message.
- Disable unsafe writes where appropriate.
- Provide a retry option.
- Do not automatically log out.

When connectivity returns:

- Refresh relevant stale data.
- Avoid duplicate API requests.
- Recover interrupted workflows when safe.

Do not continuously poll the backend aggressively.

==================================================
34. APPLICATION STARTUP PERFORMANCE
==================================================

Optimize Flutter Web and mobile startup performance.

Requirements:

- Remove default Flutter startup branding.
- Remove artificial splash-screen delays.
- Use minimal Vegham startup branding.
- Preserve platform-required native launch screens with lightweight branding.
- Avoid blocking initial rendering on unnecessary API calls.
- Initialize only essential services before application rendering.
- Defer non-critical initialization.
- Restore authentication efficiently.
- Prevent login-screen flashing during session restoration.
- Optimize font assets.
- Optimize image assets.
- Avoid heavy dependencies.
- Optimize WASM assets and bootstrap behavior.
- Avoid stale JavaScript or WASM bundles after deployment.
- Configure appropriate asset cache headers.
- Use lazy initialization and supported deferred loading where appropriate.

Create a lightweight web startup experience.

Do not promise that Flutter Web startup will be identical to Next.js.

Measure actual startup performance and document improvements.

==================================================
35. FIREBASE STORAGE AND IMAGE MANAGEMENT
==================================================

Use Firebase Storage for:

- Shop photographs
- Product images

Create one reusable upload service.

Support:

- File selection
- Camera capture where supported
- Image preview
- Image compression
- Upload progress
- Upload cancellation where practical
- Error handling
- File replacement
- File deletion
- File size limits
- MIME validation
- Unique file paths
- Ownership verification

Validate actual file content where practical rather than trusting the file extension.

Use optimized thumbnails or appropriately resized images for listing screens.

Avoid loading unnecessarily large images.

Prevent orphaned files when:

- Registration fails.
- Product creation fails.
- Images are replaced.
- Products are deleted.

Use compensating cleanup operations where needed.

Do not expose unrestricted private images through permanent public URLs.

Create storage.rules with deny-by-default access and explicitly authorized functionality.

==================================================
36. GPS LOCATION AND PERMISSIONS
==================================================

Implement reusable LocationService.

Shop registration must support GPS coordinates.

Handle:

- Location service enabled
- Location service disabled
- Permission granted
- Permission denied
- Permission permanently denied
- GPS timeout
- Browser permission restrictions
- Unsupported platform behavior

Request location permission only when the feature is used.

Do not track user locations continuously.

Store only the shop location information required by the assessment.

Ensure location retrieval does not freeze registration.

Provide clear user guidance and retry behavior.

Use coordinates without a paid mapping dependency unless genuinely necessary.

==================================================
37. BUSINESS LOGIC AND DATA INTEGRITY
==================================================

Implement business rules on the backend.

Prevent:

- Duplicate owner registration
- Duplicate shop registration
- Invalid approval transitions
- Product mutations by pending shops
- Product mutations by rejected shops
- Unauthorized mutations by inactive shops
- Cross-shop access
- Invalid quantities
- Invalid prices
- Duplicate submissions
- Conflicting concurrent updates
- Invalid categories
- Invalid delivery zones
- Unauthorized role assignment

Use Firestore transactions for operations requiring atomic consistency.

Use idempotency protection where repeated requests could create inconsistent data.

Disable submit buttons while requests are processing.

Show confirmation dialogs before destructive operations.

Do not rely exclusively on frontend validation.

==================================================
38. ENVIRONMENT AND SECRET MANAGEMENT
==================================================

Support:

- Development
- Testing or staging
- Production

Use Flutter compile-time configuration or an appropriate environment mechanism for public client configuration.

Use NestJS ConfigModule and environment validation.

Create:

- .env.example
- Git ignore rules
- Environment validation
- Local setup instructions
- Production configuration instructions

Use Firebase or Google Cloud Secret Manager for production backend secrets when necessary.

Never include secrets inside:

- GitHub repository
- Flutter assets
- WASM binaries
- JavaScript bundles
- README
- Screenshots
- Logs
- Public environment files

Do not confuse public Firebase application configuration with server credentials.

Verify configuration before deployment.

==================================================
39. LOGGING AND OBSERVABILITY
==================================================

Implement structured backend logging.

Include:

- Request ID
- Endpoint
- HTTP method
- HTTP status
- Request duration
- Sanitized error details

Do not log:

- Passwords
- JWTs
- Sensitive payloads
- Private credentials
- Unnecessary personal data

Create a lightweight health endpoint.

Implement centralized exception handling in Flutter and NestJS.

Use appropriate error monitoring if available and authorized.

Do not expose internal stack traces to users.

==================================================
40. FIREBASE CLOUD FUNCTIONS OPTIMIZATION
==================================================

Deploy NestJS as an HTTP application using an appropriate Firebase Cloud Functions runtime.

Requirements:

- Reuse initialized NestJS application instances.
- Avoid unnecessary initialization per request.
- Reuse Firebase Admin SDK instances.
- Select sensible memory allocation.
- Configure appropriate execution timeout.
- Configure instance limits where appropriate.
- Choose an appropriate concurrency configuration.
- Optimize cold starts.
- Minimize unnecessary dependencies.
- Keep the deployment bundle lightweight.
- Avoid unnecessary background jobs.
- Avoid uncontrolled function invocations.
- Avoid expensive polling.
- Monitor relevant invocation and error statistics.

Use conservative and cost-conscious configurations.

Do not configure paid minimum instances or unnecessary reserved capacity without approval.

Document expected cost trade-offs.

==================================================
41. AUTOMATED TESTING
==================================================

Create meaningful automated tests.

FLUTTER TESTS:

- ViewModel unit tests
- Repository tests
- API client tests
- Authentication state tests
- Session-reset tests
- Multiple-401 handling tests
- Form validation tests
- Widget tests
- Responsive layout tests
- Pagination tests
- Search and filter tests
- Product-management tests
- Critical integration tests
- Offline-state tests where practical

NESTJS TESTS:

- Service unit tests
- Repository tests
- DTO validation tests
- Authentication guard tests
- Authorization guard tests
- Cross-shop access tests
- Shop approval tests
- Shop activation tests
- Product CRUD tests
- Invalid price tests
- Invalid quantity tests
- Pagination tests
- Dashboard statistic tests
- Rate-limit tests
- API integration tests
- Upload-validation tests
- Transaction consistency tests

Use Firebase Emulator Suite wherever practical.

Prioritize critical business rules and security tests.

Do not generate meaningless tests merely to increase coverage.

Execute every implemented test.

Document actual results.

==================================================
42. MANUAL QA TESTING — MANDATORY
==================================================

After implementation, act as a senior QA engineer.

Create synthetic test accounts for both required roles.

Create:

- One administrator
- At least two separate shop owners
- Pending shops
- Approved active shops
- Rejected shops
- Inactive shops
- Sample categories
- Sample products
- Sufficient data for pagination testing

Do not use real personal data.

Manually open the running application using available browsers, Android emulators or physical devices.

Code inspection does not count as manual testing.

AUTHENTICATION TESTS:

- Valid admin login
- Valid shop owner login
- Invalid login
- Logout
- Page refresh
- Session persistence
- Expired token
- Missing token
- Modified token
- Revoked token where practical
- Multiple simultaneous 401 responses
- Correct route protection

SHOP REGISTRATION TESTS:

- All required fields
- Invalid email
- Invalid phone number
- Missing image
- GPS permission denied
- GPS retrieval failure
- Invalid delivery zone
- Duplicate registration
- Successful registration
- Pending status
- Interrupted registration

ADMIN TESTS:

- All dashboard statistics
- View shops
- Add shop
- Edit shop
- Approve shop
- Reject shop
- Activate shop
- Deactivate shop
- Category filter
- Delivery zone filter
- Search
- Pagination
- View shop products
- Confirmation dialogs
- Automatic dashboard updates

SHOP OWNER TESTS:

- Pending-state restrictions
- Rejected-state restrictions
- Inactive-state restrictions
- Successful product creation
- Product image upload
- Edit product
- Replace product image
- Delete product
- Change availability
- Out-of-stock behavior
- Invalid selling price
- Invalid offer price
- Negative quantity
- Search
- Filtering
- Pagination

SECURITY TESTS:

- Missing token
- Expired token
- Modified token
- Unauthorized role
- Cross-shop product access
- Cross-shop product modification
- Invalid request payload
- Unauthorized administrative actions
- Unauthorized upload
- Rate-limit behavior
- CORS behavior
- Direct backend access protection

UI TESTS:

- Small mobile screens
- Standard mobile screens
- Large mobile screens
- Tablet
- Laptop
- Desktop
- Large desktop
- Browser zoom
- Dynamic resizing
- Long text
- Empty states
- Loading placement
- Error states
- Dialog positioning
- Dropdown positioning
- Button widths
- Input widths
- Search widths
- Keyboard navigation

NETWORK TESTS:

- Offline startup
- Network disconnection
- Slow connection
- Request timeout
- Reconnection
- Failed API request
- Failed pagination
- Repeated actions
- Upload interruption

WASM TESTS:

- Successful WASM development execution
- Successful WASM production build
- Actual WASM browser execution
- Authentication under WASM
- Image upload under WASM
- GPS functionality where supported
- Responsive navigation under WASM
- Page refresh
- API reverse proxy
- Supported-browser compatibility
- Unsupported-browser handling

PERFORMANCE TESTS:

- Initial launch
- Dashboard loading
- Large-list scrolling
- Pagination
- Image loading
- Unnecessary rebuilds
- Duplicate request prevention

FOR EVERY DEFECT:

1. Reproduce the defect.
2. Identify the root cause.
3. Fix the root cause.
4. Execute affected automated tests.
5. Manually retest the feature.
6. Execute regression tests.
7. Verify the fix.
8. Record the result.

Repeat until required workflows operate correctly.

Do not claim unavailable platform tests were completed.

Report environment, emulator, browser, signing or device limitations explicitly.

==================================================
43. CODE QUALITY AND BUILD VERIFICATION
==================================================

Execute all relevant quality checks.

FLUTTER:

flutter pub get
dart format .
flutter analyze
flutter test
flutter run -d chrome --wasm
flutter build web --wasm --release
flutter build apk --release

Run integration tests using available supported targets.

Build other supported platforms when the required environment is available.

Never replace the required WASM web build with a standard JavaScript-only build.

NESTJS:

npm ci
npm run lint
npm run build
npm test
npm run test:e2e

Execute Firebase Emulator tests.

Ensure:

- No compilation errors
- No unresolved lint errors
- No unnecessary imports
- No dead code
- No unnecessary code comments
- No unused dependencies
- No broken navigation
- No incomplete functionality
- No sensitive debug logs
- No committed credentials
- No Firebase security-rule test failures
- No required WASM compatibility failures

Do not suppress lint rules merely to hide defects.

==================================================
44. CI/CD
==================================================

Create a lightweight GitHub Actions workflow.

Validate:

- Flutter formatting
- Flutter analysis
- Flutter tests
- Backend lint
- Backend build
- Backend tests
- Backend integration tests where supported
- Flutter Web WASM build

The web build command must explicitly include:

flutter build web --wasm --release

Add automated secret-scanning and dependency checks where practical.

Configure deployment automation only when authorized credentials exist.

Do not commit deployment credentials.

Do not deploy untested changes.

Keep the workflow simple enough to maintain and explain during the interview.

==================================================
45. FIREBASE DEPLOYMENT
==================================================

After successful implementation and testing:

1. Verify the connected Firebase project ID.
2. Verify available permissions.
3. Verify billing requirements.
4. Verify Firestore region.
5. Verify Cloud Functions configuration.
6. Verify Firestore rules.
7. Verify Firestore indexes.
8. Verify Storage rules.
9. Build NestJS.
10. Deploy NestJS using Firebase Cloud Functions.
11. Configure Firebase Hosting API rewrites.
12. Build Flutter Web using WASM.
13. Deploy the WASM build using Firebase Hosting.
14. Verify the live HTTPS application.
15. Verify API routes through the Hosting gateway.
16. Verify JWT authentication.
17. Verify admin permissions.
18. Verify shop owner resource isolation.
19. Verify image upload and storage.
20. Verify direct navigation.
21. Verify browser refresh.
22. Verify actual WASM execution.
23. Build the Android release APK.
24. Install and test the APK where supported.
25. Confirm frontend and backend integration.

Restrict deployment changes to the authorized Vegham Firebase project.

Do not delete unrelated resources.

Do not change billing plans without approval.

Never report deployment as successful until the actual deployed application and APIs have been verified.

==================================================
46. GITHUB SOURCE CODE
==================================================

Prepare the complete source code for GitHub submission.

Include:

- Frontend
- Backend
- Firebase configurations
- Firestore rules
- Firestore indexes
- Storage rules
- AGENTS.md
- README.md
- Documentation
- Tests
- Environment examples
- CI workflow

Use meaningful commit messages.

Do not commit:

- Service account private keys
- Environment secrets
- JWT secrets
- Test account passwords
- Unnecessary build artifacts
- Node modules
- Sensitive personal information

Verify the repository can be cloned and configured by another developer.

Push to an authorized GitHub repository only when access is available.

==================================================
47. DOCUMENTATION
==================================================

Create a professional README.md.

Include:

- Project overview
- Original assessment requirements
- Implemented features
- Technology stack
- System architecture
- Frontend folder architecture
- Backend folder architecture
- MVVM implementation
- Riverpod state management
- Firestore structure
- Firebase integration
- Authentication flow
- JWT verification
- Authorization strategy
- Session management
- Same-origin API routing
- Security controls
- Rate limiting
- Pagination
- Caching
- Responsive design
- WASM implementation
- Browser compatibility
- Local setup
- Environment configuration
- Firebase Emulator setup
- Build instructions
- Deployment instructions
- Testing instructions
- Architectural decisions
- Assumptions
- Trade-offs
- Known limitations

Create additional documentation:

docs/
    architecture.md
    database-schema.md
    api-documentation.md
    assessment-checklist.md
    qa-test-report.md
    deployment-guide.md
    interview-preparation.md
    ai-tools-used.md

Create diagrams using appropriate text-based or editable diagram formats.

Include:

- System architecture diagram
- Authentication flow diagram
- MVVM data-flow diagram
- Firestore data model diagram
- Admin approval workflow diagram

Create a requirement-to-implementation matrix.

Create a QA test report with:

- Test case ID
- Feature
- Expected result
- Actual result
- Pass/fail status
- Identified defect
- Resolution
- Retest status

Do not document unimplemented functionality as completed.

==================================================
48. DEMO ACCOUNTS AND SAMPLE DATA
==================================================

Create a reusable server-side seed mechanism.

Generate realistic synthetic sample data.

Provide administrator and shop owner demo credentials.

Create:

- Admin account
- Approved shop owner account
- Pending shop owner account
- Another owner account for ownership-isolation testing

Do not commit passwords to the public repository.

Provide demo credentials privately through the submission handoff.

Keep demo accounts isolated from sensitive or real production resources.

Ensure sample data makes the dashboard and product-management screens visually complete.

==================================================
49. INTERVIEW DEMONSTRATION
==================================================

Prepare a short, professional demonstration of the actual implemented application.

Provide:

- Live admin panel URL
- APK file path or working mobile demo
- GitHub repository URL
- API documentation
- Demo credentials
- System architecture diagram
- Database model diagram
- QA report
- Setup instructions
- Deployment verification
- Actual performance observations
- Details of AI tools used

Create a concise feature demonstration recording where recording capabilities are available.

Prefer approximately 3 to 5 minutes.

Suggested demonstration flow:

1. Introduce Vegham Delivery.
2. Show administrator login.
3. Show real dashboard statistics.
4. Open registered shops.
5. Demonstrate category and zone filtering.
6. Show pending shop registration.
7. Approve the shop.
8. Show dashboard statistic updates.
9. Switch to the shop owner mobile portal.
10. Demonstrate product creation.
11. Upload a product image.
12. Edit the product.
13. Change product availability.
14. Demonstrate cursor-based pagination.
15. Show responsive web and mobile layouts.
16. Briefly explain the architecture.
17. Explain JWT and resource-ownership security.
18. Explain Firebase Hosting and Cloud Functions.
19. Mention the verified WASM build.
20. Summarize testing and deployment.

If actual recording is unavailable, provide a recording script and clearly report that limitation.

Never create a fake screen recording or claim an unavailable recording was completed.

==================================================
50. INTERVIEW PREPARATION
==================================================

Prepare likely technical interview questions and accurate answers based on the actual implementation.

Include questions covering:

- Why Flutter?
- Why Riverpod?
- Why MVVM?
- Why feature-first architecture?
- Why use a single application for both roles?
- Why NestJS?
- Why Firebase Firestore?
- Why use a backend instead of direct Firestore access?
- How does JWT authentication work?
- How does role-based authorization work?
- How is another shop's data protected?
- How are expired tokens handled?
- Why use Flutter Phoenix?
- How does cursor-based pagination work?
- How does pagination prefetching work?
- How are duplicate requests prevented?
- How are stale cached records handled?
- How do dashboard statistics update automatically?
- How is Firebase cost optimized?
- How does the API reverse proxy work?
- Why is CORS not a replacement for authorization?
- How does rate limiting work?
- How are images optimized?
- How are offline and slow-network states handled?
- How does responsive component sizing work?
- Why use Flutter WebAssembly?
- What are the limitations of Flutter WASM?
- How were the application features tested?
- How would the system scale further?
- What architectural trade-offs were made for the three-day deadline?

Explain the implemented design in a way I can understand and defend during a technical interview.

Document the AI tools actually used and how they assisted development.

Do not invent personal contributions, test results or architectural claims.

==================================================
51. THREE-DAY EXECUTION PRIORITY
==================================================

Maintain a practical schedule.

DAY 1:

- Project analysis
- AGENTS.md
- Architecture
- Firebase verification
- Database design
- Backend foundation
- Authentication
- Authorization
- Shop registration
- Admin shop-management foundations

DAY 2:

- Admin dashboard
- Shop approval workflows
- Product management
- Image uploads
- GPS integration
- Responsive design
- Reusable widgets
- Pagination
- Search and filters
- Caching
- WASM compatibility verification

DAY 3:

- Security verification
- Automated testing
- Manual QA
- Defect resolution
- Regression testing
- WASM production build
- Android release build
- Firebase deployment
- GitHub submission preparation
- Documentation
- Demo recording
- Interview preparation

Prioritize a fully working assessment over optional production infrastructure.

Do not sacrifice required functionality for unnecessary architectural complexity.

==================================================
52. FINAL ACCEPTANCE CRITERIA
==================================================

The project is complete only when:

- Every original assessment requirement is implemented.
- Administrator authentication works.
- Shop owner authentication works.
- Shop registration works.
- GPS location capture works.
- Shop photographs upload successfully.
- Pending approval behavior works.
- Approval and rejection workflows work.
- Activation and deactivation work.
- All dashboard statistics are accurate.
- Dashboard updates automatically.
- Category and zone filtering work.
- Product creation works.
- Product editing works.
- Product deletion works.
- Product availability updates work.
- Shop ownership is enforced.
- JWT verification works.
- Unauthorized sessions are handled centrally.
- HTTP 401 triggers the required logout behavior.
- Rate limiting works.
- CORS is configured correctly.
- HTTPS communication is verified.
- Firestore security is verified.
- Storage security is verified.
- Same-origin API routing works.
- Reusable widgets are implemented.
- Application colors are centralized.
- Application fonts are centralized.
- Responsive layouts are verified.
- Desktop component widths are properly constrained.
- No critical layout overflow exists.
- Custom loading indicators are reused.
- Offline states work.
- Slow-network states work.
- Cursor-based pagination works.
- Early pagination prefetch works.
- Pagination does not freeze the UI.
- Flutter analysis succeeds.
- Flutter tests pass.
- Backend tests pass.
- Backend builds successfully.
- Flutter Web builds using WASM successfully.
- Actual browser WASM execution is verified.
- Android APK is generated where supported.
- Backend deployment is verified.
- Web deployment is verified.
- Documentation is complete.
- Demo credentials are available.
- GitHub source code is ready.
- Submission artifacts are prepared.
- Remaining limitations are explicitly documented.

==================================================
53. FINAL DELIVERABLES
==================================================

Provide a final implementation report containing:

1. Completed assessment requirements.
2. Live admin panel URL.
3. API gateway URL.
4. Firebase project ID.
5. Android APK file.
6. GitHub repository URL.
7. Demo login credentials through a private handoff.
8. Technology stack.
9. Architecture summary.
10. Firestore data model.
11. Security implementation summary.
12. Pagination implementation summary.
13. Caching implementation summary.
14. WASM build and compatibility status.
15. Automated test results.
16. Manual test results.
17. Defects identified and resolved.
18. Deployment verification.
19. Actual performance observations.
20. Screen recording or recording instructions.
21. AI tools used.
22. Known limitations.
23. Interview preparation material.

Do not stop after generating the UI.

Do not stop after writing backend APIs.

Do not stop after fixing compilation errors.

Do not stop after producing a successful build.

Continue until the complete application is integrated, tested, optimized, deployed and verified within the available environment and authorized resources.

Do not ask unnecessary questions if a safe and reasonable engineering decision can be made independently.

Ask for clarification only when an essential permission, missing credential, billing change, destructive operation or unresolved requirement blocks progress.

Take complete ownership of the implementation while maintaining transparency about what has actually been built, tested and verified.

START BY ANALYSING THE EXISTING PROJECT AND CREATING AGENTS.md.
