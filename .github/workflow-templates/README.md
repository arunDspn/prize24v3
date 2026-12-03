# Generated workflow recipes

Archipelago's original CI and mobile release recipes are retained here for reference.
They are inactive: their paths assume Flutter is the repository root, and the
release recipes require production configuration and store credentials.

Active root workflows run backend checks and full Flutter workspace checks.
Before enabling release recipes in Phase 7, adapt paths to `flutter/`, select the
client/environment explicitly, validate Firebase mappings, and configure signing.
