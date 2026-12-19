# take_home-works_without_network

# Fieldnotes

A small offline-first visit logger for field agents. The home screen lists today's shop visits, visit dates, shop-front photos, and which visits are waiting to sync. Use **Log a visit** to record a shop, outcome, optional note, and optional photo captured with the camera.

## Run it

1. Install Flutter (stable) and an Android or iOS emulator, or connect a phone.
2. From this directory, run `flutter pub get`.
3. Run `flutter run`.

SQLite stores visits in the app's local database, so they survive app restarts. Captured shop photos are copied into the app's local database directory, and the stored path is saved with the visit. Each new visit is saved before sync begins. A local sync stub simulates a brief server request and occasional transient failures; failed visits stay marked as waiting and retry automatically with a backoff. You can also tap **Retry sync** on the home screen. This demo does not call a real service or detect device connectivity.

## Next steps

- Replace the stub with an authenticated API and use connectivity changes to wake the retry queue.
- Add a shop-front photo and upload it when the visit syncs.
- Add automated tests for database persistence, failure handling, and retry behavior.
