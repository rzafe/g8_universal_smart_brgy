# About Page — Design

## Purpose
Add a real "About" screen (app info only), reachable from the drawer's existing
"About" tile, which currently opens the generic Coming Soon placeholder.

## Scope
- New static-content view: app logo, name, version, short description,
  feature list, footer.
- New route (`/about`), registered in the router.
- Drawer wiring: "About" tile navigates to the new route instead of
  Coming Soon.
- Content itself is static plus one local read of `PackageInfo` (already a
  dependency: `package_info_plus`) — no new backend calls or new cubit/bloc
  are introduced for the About content. The screen does reuse the existing
  `ProfileCubit` (`loadProfile()`, an existing `get_user` call already made
  elsewhere in the app) solely to populate the shared drawer's "Hi, {name}!"
  greeting — the same mechanism `ProfileView`'s route already uses.

## UI structure
Follows the existing `ProfileView` shell:
- `Scaffold` with `endDrawer: AppDrawer(currentRoute: RoutePaths.about, ...)`
- Body: `ProfileHeader(title: 'About', onBack, onMenuTap)` then a
  `SingleChildScrollView` with:
  1. Circular logo (`AppAssets.appLogo`), centered
  2. App name ("Smart Barangay 360") + version line, populated from
     `PackageInfo.fromPlatform()` in `initState` (`v${info.version} (${info.buildNumber})`)
  3. Short description paragraph of the app's purpose
  4. "What you can do" section (`ProfileSectionHeader`-style icon rows) listing:
     - Apply for Barangay Clearance
     - Apply for Certificate of Residency
     - Apply for Certificate of Indigency
     - Apply for Barangay Certification
     - Apply for Barangay ID
     - Track requests ("My Requests")
  5. Footer: "© 2026 Smart Barangay 360"

## Files touched
- New: `lib/features/about/presentation/views/about_view.dart`
- Edit: `lib/config/routes/route_paths.dart` — add `about = '/about'`
- Edit: `lib/config/routes/route_names.dart` — add `about = 'about'`
- Edit: `lib/config/routes/app_router.dart` — register the route
- Edit: `lib/core/widgets/app_drawer.dart` — `_goToAbout` replaces
  `_openComingSoon(context, 'About')` for the About tile; add
  `active: currentRoute == RoutePaths.about`

## Error handling
`PackageInfo.fromPlatform()` can theoretically throw on an unsupported
platform; on failure the version line is simply omitted (name still shows).
No user-facing error state needed — this isn't user data, it's local device
metadata.

## Testing
Manual: navigate Dashboard → drawer → About, confirm content renders,
back button returns, drawer active-state highlights "About".
