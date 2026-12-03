# Cloudinary deletion API

The app keeps Firebase on the Spark plan. Cloudinary deletion uses Vercel API
routes so Cloudinary and Firebase Admin credentials stay server-side.

Deploy this repository to Vercel with the repository root as the project root.
Set these Vercel environment variables:

- `FIREBASE_SERVICE_ACCOUNT`: the Firebase service-account JSON for
  `edunestapp-40732`, with Firebase Auth and Firestore Admin permissions.
- `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, and
  `CLOUDINARY_API_SECRET`: credentials for the `kujj9tvr` Cloudinary account.
- `CHAT_CLOUDINARY_CLOUD_NAME`, `CHAT_CLOUDINARY_API_KEY`, and
  `CHAT_CLOUDINARY_API_SECRET`: credentials for the `ox7jq6oz` account, needed
  to remove chat attachments during account deletion.

Never put these credentials in Flutter code or `--dart-define`. Set the public
Vercel deployment URL when building the app:

```sh
flutter run --dart-define=CLOUDINARY_DELETE_API_BASE_URL=https://your-app.vercel.app
```

Use the same define with `flutter build`. Account deletion removes media
referenced by the user's profile, posts, authored comments, and messages before
removing their Firebase data and Auth user. Permanently deleting a post or
removing one of its images from the edit screen deletes that Cloudinary asset
too. Soft-deleted posts retain media so they can be restored.
