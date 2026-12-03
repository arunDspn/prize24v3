# p24_asset

Type-safe asset package with icons, illustrations, animations, and logos for P24.

## Usage

```dart
import 'package:p24_asset/p24_asset.dart';

// Accessing asset data directly
final data = P24ActionsIcons.search.data;
print(data.path); // 'assets/icons/actions/search.svg'

// For rendering assets, use the UI Kit's asset widget:
// P24AssetWidget(P24ActionsIcons.search, size: 24)
```

## Asset Categories

- **Icons**: SVG icons organized by category (actions, arrows, etc.)
- **Logos**: Brand logos with light/dark variants
- **Animations**: Lottie JSON animations

## Regenerating

Run the `asset_generator` brick to regenerate enum files from asset directories.
