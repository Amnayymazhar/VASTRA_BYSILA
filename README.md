# Vastra

Flutter app backed by Firebase Authentication, Cloud Firestore, and Cloud
Storage. The production entry point uses Firebase directly and does not seed
demo products or orders.

The [project handbook](documentation/index.html) covers setup, buyer and admin
flows, onboarding, category behavior, Firebase access, and testing.

## Firebase setup

The Android app is registered as `com.vastrabysila.app` in project
`vastra-f50e5`. FlutterFire configuration is stored in
`lib/firebase_options.dart` and `android/app/google-services.json`.

The default Cloud Firestore database is Standard Native in `nam5`. Email and
password sign-in is configured in `firebase.json`.

The app supports Android and web. Buyers can browse without an account; an
account is required to submit an order request. The app does not take payment
or confirm a sale. Prices and lead times are estimates until the studio
confirms the request. The bag and saved pieces are kept only in app memory.

After changing Firebase configuration, run:

```shell
flutter pub get
flutterfire configure --project=vastra-f50e5 --platforms=android,web --android-package-name=com.vastrabysila.app
firebase deploy --only auth,firestore:rules,firestore:indexes,storage --project=vastra-f50e5
```

## Admin access

New accounts are always created as buyers. To bootstrap the first admin:

1. Create an account through the app.
2. In Firebase Console, open Firestore and find `users/{uid}` for that account.
3. Change only its `role` field from `buyer` to `admin`.
4. Sign out and sign back in to refresh the app's role.

Firestore and Storage rules prevent users from changing their own role. User
profiles contain email and phone data and are readable only by their owner.
Review the prototype rules in `firestore.rules` and `storage.rules` before a
public launch.

Reference images are stored under the uploader's UID in Storage, limited to
10 MB, and accessible only to that user and admins.

Before public release, validate the Firestore and Storage rules with the
Firebase Emulator Suite, confirm that those rules are deployed to the intended
project, and replace the in-app privacy summary with an approved privacy notice
and data-deletion contact.
