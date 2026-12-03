.PHONY: help backend-install backend-check flutter-generate flutter-bootstrap flutter-check config-check ios-build ios-run

help:
	@echo "backend-install   Install locked Firebase Functions dependencies"
	@echo "backend-check     Type-check and test Firebase Functions"
	@echo "flutter-generate  Generate the Archipelago workspace (requires CLI login)"
	@echo "flutter-bootstrap Bootstrap the generated Dart workspace"
	@echo "flutter-check     Analyze and test the generated workspace"
	@echo "config-check      Validate development client/native/Firebase mapping"
	@echo "ios-build         Build the iOS development app for simulator"
	@echo "ios-run           Run iOS development app (set IOS_DEVICE to its device ID)"

ios-build:
	cd flutter/apps/p24 && flutter build ios --simulator --debug --flavor development -t lib/main_development.dart

ios-run:
	@test -n "$(IOS_DEVICE)" || (echo "Set IOS_DEVICE to an iOS device ID, e.g. make ios-run IOS_DEVICE=YOUR_IOS_DEVICE_ID"; exit 1)
	cd flutter/apps/p24 && flutter run -d "$(IOS_DEVICE)" --flavor development -t lib/main_development.dart

config-check:
	python3 flutter/tool/validate_development.py

backend-install:
	npm --prefix firebase/functions ci

backend-check:
	npm --prefix firebase/functions run check
	npm --prefix firebase/functions test

flutter-generate:
	@test ! -f flutter/pubspec.yaml || (echo "Flutter workspace already exists; use Archipelago feature generation instead."; exit 1)
	archipelago create --config flutter/archipelago.create.json --output flutter

flutter-bootstrap:
	@test -f flutter/pubspec.yaml || (echo "Run make flutter-generate after authenticating Archipelago."; exit 1)
	cd flutter && dart pub get && dart run melos bootstrap

flutter-check:
	@test -f flutter/pubspec.yaml || (echo "Flutter workspace has not been generated yet."; exit 1)
	cd flutter && dart run melos run analyze
	cd flutter && dart run melos run test
