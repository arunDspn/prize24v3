# home_api

Home feature SDK contract for the Archipelago template.

## Overview

This package defines the public API contract for the home feature. Other features depend on `home_api` (not `home_impl`) for cross-feature navigation, following the API/Impl split pattern.

## Contents

- **HomeSDK** — Abstract interface extending `FeatureSDK` with home-specific methods

## Usage

```dart
import 'package:home_api/home_api.dart';

// Resolve via DI
final homeSDK = getIt<HomeSDK>();

// Navigate to home
await homeSDK.goToHome(context);

// Navigate to a section
await homeSDK.goToSection(context, 'profile');
```
