# auth_api

Auth feature SDK contract and shared models for the Archipelago template.

## Overview

This package defines the public API contract for the authentication feature. Other features depend on `auth_api` (not `auth_impl`) for cross-feature communication, following the API/Impl split pattern.

## Contents

- **AuthSDK** — Abstract interface extending `FeatureSDK` with auth-specific methods.
  Every member is genuinely implemented; optional capabilities (anonymous
  sign-in, phone OTP) are generated only when their brick variable is on,
  never as stubs that always fail.
- **AuthStatus** — Enum representing authentication states (`unknown`,
  `authenticated`, `unauthenticated`).
  Every member is reachable: `isAuthenticated` is never true for a state the
  implementation cannot enter.
- **AuthGuard** — An `AutoRouteGuard` that redirects unauthenticated users to
  `/auth`. The SDK publishes state via `requireAuthentication()` and never
  navigates itself, so the guard is the single authority on where a gated
  user lands.
- **AuthEvent** — Sealed class hierarchy for auth lifecycle events
- **LogoutReason** — Enum for logout reasons (`userInitiated`, `sessionExpired`, `forceLogout`, `accountDeleted`)
- **AuthEventListener** — Typedef for event listener callbacks

## Usage

```dart
import 'package:auth_api/auth_api.dart';

// Resolve via DI
final authSDK = getIt<AuthSDK>();

// Check status
if (authSDK.isAuthenticated) {
  // ...
}

// Listen to events
final removeListener = authSDK.addAuthEventListener((event) {
  switch (event) {
    case AuthLoginEvent(userId: final id):
      print('Logged in: $id');
    case AuthLogoutEvent(reason: final reason):
      print('Logged out: $reason');
    case AuthenticationFailedEvent():
      print('Auth failed, refreshing token...');
    case TokenRefreshFailedEvent():
      print('Token refresh failed');
  }
});

// Don't forget to remove listener when done
removeListener();
```

## Gating a route

```dart
final authGuard = AuthGuard(GetIt.I<AuthSDK>());

registry.register([
  AutoRoute(page: HomeRoute.page, path: '/home', guards: [authGuard]),
]);
```

`AuthGuard` lives here, in the contract package, so a feature can protect its
routes without depending on `auth_impl`.
