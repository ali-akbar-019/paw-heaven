@echo off
call flutter create . --project-name pawhaven --platforms android || exit /b
if exist test\widget_test.dart del test\widget_test.dart
call flutter pub get || exit /b
call dart run flutter_launcher_icons
powershell -Command "(Get-Content android\app\src\main\AndroidManifest.xml) -replace 'android:label=\"pawhaven\"','android:label=\"PawHaven\"' | Set-Content android\app\src\main\AndroidManifest.xml"
call dart pub global activate flutterfire_cli
call dart pub global run flutterfire_cli:flutterfire configure --platforms=android
call flutter analyze
