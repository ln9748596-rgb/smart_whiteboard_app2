# Smart Whiteboard

Flutter app that reads and organizes text from a whiteboard photo using Gemini.

## Run locally

1. Install Flutter, an Android SDK, and JDK 21.
2. Run `flutter pub get`.
3. Run `flutter run`.
4. Enter your Gemini API key in the app, choose a photo or take one, and tap
   **تحليل الصورة**.

The API key is kept in memory only for the current app session. It is not
stored in the repository or included in the APK. Restrict your key to the
Gemini API and monitor its usage in Google AI Studio.

## Build

Run `flutter analyze`, `flutter test`, and `flutter build apk --release`.
GitHub Actions runs these checks and uploads the release APK as an artifact.