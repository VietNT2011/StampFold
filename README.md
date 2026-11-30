# StampFold

A Flutter app for turning photos into stamps and arranging them in albums. The photo editor opens JPG and PNG files, lets you position and zoom the photo, and previews the result in portrait or square frames. It uses Flutter 3.50 with Dart 3.14.

## Preview in Chrome

```sh
flutter pub get
flutter run -d chrome
```

## Run on Android

Install the Flutter SDK and Android Studio. Start an emulator from Android Studio's Device Manager, or connect a phone with USB debugging enabled. Run these commands from the repository root.

```sh
flutter doctor -v
flutter pub get
flutter devices
flutter run -d emulator-5554
```

Replace `emulator-5554` with the ID from `flutter devices`. While `flutter run` is active, press `r` for hot reload or `q` to quit. To run on iOS, use macOS with Xcode and select an iOS simulator or connected iPhone.

## Check the code

```sh
flutter analyze
flutter test
```

The widget and crop tests run without an emulator.
