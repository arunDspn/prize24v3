# home_impl

Home feature implementation with SDK, router, and UI.

Contains the concrete `HomeSDK` implementation, router configuration,
and presentation layer (dashboard, profile, settings).

## Architecture

- **Dual-GetIt**: Global scope for SDK, local scope for feature-internal deps
- **Self-registration**: `HomeSDKImpl.create()` registers with `FeatureSDKRegistry`
- **Scoped DI**: Local deps initialized on shell mount, reset on dispose
- **Cross-feature**: Uses `AuthSDK` from `auth_api` for logout functionality

## Dependencies

- `home_api` — SDK contract
- `auth_api` — Auth SDK contract for cross-feature logout
- `p24_ui_kit` — Design system components
- `dependencies` — GetIt, injectable re-exports
- `feature_sdk` — FeatureSDK base contract
- `router_registry` — Route registration abstraction
- `locale_core` — Shared locale state
