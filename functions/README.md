# Firebase Functions

Account deletion uses the `deleteAccountData` callable in `us-central1`. It
deletes media referenced by the account from both Cloudinary accounts, removes
the account's Firebase data and social references, and then deletes the Firebase
Auth user.

Before deploying, store the Cloudinary credentials as Firebase secret
parameters. Run each command and enter the value when prompted; do not put
credentials in the app or source control:

```sh
firebase functions:secrets:set EDUNEST_CLOUDINARY_API_KEY
firebase functions:secrets:set EDUNEST_CLOUDINARY_API_SECRET
firebase functions:secrets:set CHAT_CLOUDINARY_API_KEY
firebase functions:secrets:set CHAT_CLOUDINARY_API_SECRET
firebase deploy --only functions
```

The EduNest credentials must belong to Cloudinary cloud `kujj9tvr`, and the
chat credentials must belong to cloud `ox7jq6oz`.

Deletion can only identify media URLs still referenced by the account's
current profile, posts, comments, and messages. Cloudinary assets that became
orphaned before this cleanup was deployed cannot be associated with an account
by the existing app data.
