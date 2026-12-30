# PawHaven setup
1. Create a Flutter project named `pawhaven` (use a recent stable Flutter).
2. Copy `lib`, `test`, `assets` and `flutter_launcher_icons.yaml` into it. Delete `test/widget_test.dart`.
3. `flutter pub add shared_preferences google_fonts image_picker crypto`
4. In pubspec.yaml, under `flutter:`, add:
     assets:
       - assets/images/
5. Optional icon: `flutter pub add dev:flutter_launcher_icons` then `dart run flutter_launcher_icons`
6. `flutter analyze`, `flutter test`, `flutter run`

Demo staff PIN: 2468
