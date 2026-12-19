# Fieldnotes

An offline-first visit logger for field agents who work in areas with unreliable network coverage. Record a shop visit on your phone and see whether it has synced.

## Features

- View today's visits, including the shop name, visit outcome, note, date, time, and sync status.
- Log a visit with a shop name, outcome, and optional note.
- Optionally take a shop-front photo with the device camera.
- Save visit details and photos locally so they remain available after the app restarts.
- Retry failed syncs automatically with a backoff, or tap **Retry sync** on the home screen.

## Built with

- Flutter and Dart
- SQLite via `sqflite`
- `image_picker` for camera capture

## Run the app

1. Install Flutter and set up an Android or iOS emulator, or connect a phone.
2. Clone this repository and open a terminal in the project directory.
3. Fetch dependencies:

   ```sh
   flutter pub get
   ```

4. Start the app:

   ```sh
   flutter run
   ```

The app asks the system camera app to capture the optional shop photo. On iOS, the app includes a camera usage description in `ios/Runner/Info.plist`.

## Local storage and sync

SQLite stores each visit and its sync status on the phone. Captured photos are copied into the app's local database directory, and each visit stores the photo path.

Sync currently uses a local stub rather than a server. The stub simulates a short request and occasional transient failure so the pending and retry states can be seen. A failed visit stays saved on the phone and is retried with increasing delays. This demo does not detect network connectivity or upload data to a backend.

## Project structure

- `lib/main.dart` — app entry point and theme setup
- `lib/home.dart` — today's visit list and sync status
- `lib/form.dart` — visit logging form and optional camera capture
- `lib/visit_store.dart` — SQLite model, storage, photo persistence, and sync stub
- `lib/app_theme.dart` — shared colors

## What I'd do next

- Replace the sync stub with an authenticated API and a durable background retry queue.
- Detect connectivity changes and resume sync when the phone reconnects.
- Add automated tests for SQLite persistence, photo retention, and sync retry behavior.
