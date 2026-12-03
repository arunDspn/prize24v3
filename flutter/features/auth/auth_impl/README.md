# auth_impl

Auth feature implementation with SDK, router, and UI.

Contains the concrete `AuthSDK` implementation, router configuration,
presentation layer (login/register), and data layer with mock datasources.

## Architecture

- **Root**: the SDK, the `LoginRepository`, its datasource and the
  `AuthTokenStore`, registered by `AuthImplGlobalModule`. Auth is an
  eager `FeatureSDK` because it restores the session before the first screen.
- **Self-registration**: `AuthSDKImpl.create()` registers with `FeatureSDKRegistry`
- **Container**: the presentation-layer use cases live in
  `authContainer` (`lib/src/di/auth_container.dart`), built by
  `AuthShellPage`'s first lease and torn down after the last release.
  `auth_imports.dart` forwards `LoginRepository` and `AuthSDK` from the root.
  The shell builds the login and register state holders from the lease;
  pages never read GetIt. `test/src/di/auth_di_test.dart` checks the
  container.

### Why the repository is global

Token refresh is an app-lifetime concern driven by the network layer, which
runs long before and long after any auth screen. A repository that only exists
while `AuthShellPage` is mounted cannot serve it.

`AuthSDKImpl` receives the repository as a **provider**
(`LoginRepository Function()`), not an instance: resolving it during global
registration would close a DI cycle (repository -> HTTP client -> auth
interceptor -> `AuthSDK`). Deferring the lookup breaks the cycle without a
late-binding setter, and unlike a setter it is guaranteed to resolve the first
time a 401 arrives.

### Refresh

`SessionRefresher` performs at most one refresh at a time.
`AuthSDK.handleAuthenticationFailed` — the entry point a network interceptor
calls on a 401 — memoizes the in-flight attempt, so concurrent callers observe
the same outcome and its consequences (events, sign-out) fire exactly once.

`AuthImplGlobalModule` registers `AuthSessionTokenProvider` as
`network_sdk_api`'s `AuthTokenProvider`, which the generated HTTP client
resolves — so the transport attaches the bearer and calls
`handleAuthenticationFailed` on a 401 for you. No hand-written interceptor.
The registration is lazy and takes the SDK as a provider, for the same
cycle-breaking reason as the repository above.

The session endpoints (`/auth/login`, `/auth/register`, `/auth/refresh`,
`/auth/anonymous`, the phone-OTP pair) are marked `AuthExemptRequest`, so they
carry no bearer and their own 401 never enters the refresh path — a 401 from
sign-in means "wrong password", and refreshing on it would sign the user out.

### Token storage

`SecureAuthTokenStore` is the **only** class that names the `access_token` /
`refresh_token` keys, and it writes the refresh token first so a crash
mid-rotation stays recoverable. `test/src/data/store/auth_token_store_test.dart`
fails if anything else starts writing them.


### Navigation

`AuthSDKImpl` never navigates. `requireAuthentication()` publishes state; the
`AuthGuard` in `auth_api` performs the redirect.

## Dependencies

- `auth_api` — SDK contract and shared models
- `p24_ui_kit` — Design system components
- `dependencies` — GetIt, injectable re-exports
- `feature_sdk` — FeatureSDK base contract
- `router_registry` — Route registration abstraction
- `locale_core` — Shared locale state
- `network_sdk_api` — HTTP client contract
