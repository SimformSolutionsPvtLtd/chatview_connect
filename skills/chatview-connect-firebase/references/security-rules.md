# Security rules

Use the rules that ship with the installed `chatview_connect`, so they match
its version. Find the package folder in `.dart_tool/package_config.json`
(`chatview_connect` → `rootUri`):

- Firestore: `doc/firebase/rules/firestore-security-rules`
- Storage: `doc/firebase/rules/storage-security-rules`

## Merge and deploy

1. Get the rules that are deployed now, from the project's rules files or the
   Firebase console. Keep a copy.
2. Copy the functions and `match` blocks from the package's file into the
   existing `match /databases/{database}/documents` block (Firestore) or
   `match /b/{bucket}/o` block (Storage). Keep the app's own rules, and rename
   functions that both define.
3. Check the app's own rules for broad ones, such as a `match /{document=**}`
   that allows every signed-in user. Access is allowed when any rule allows it,
   so these cancel the package's limits.
4. Show the user the merged rules, and deploy only after they agree:
   `firebase deploy --only firestore:rules,storage`, or the Firebase console.

The package's Storage rules only cover `chats/`. Files elsewhere in the bucket,
such as profile pictures, need the app's own rules. They also read Firestore, so
the first deploy may ask to grant Firebase Rules access to it. Accept it, or
Storage reads and writes fail.

When upgrading an app from `chatview_connect` 3.x, deploy the new rules after
users have updated the app. With older app versions, the new rules make creating
a one-to-one chat fail.

## Renamed collections

Change the names returned by the `TODO` functions at the top: `chatCollection`,
`usersCollection`, `messageCollection` and `userChatsCollection` in the
Firestore rules, and `chatCollection` in the Storage rules. The Storage folder
itself is always `chats/`.

## Nested users collection

The shipped rules only match a top-level users collection, so changing
`usersCollection()` isn't enough. For `organizations/simform/simform_users`,
return `'simform_users'` from `usersCollection()`, then change `getUserPath` and
add a `match` block for the path:

```
function getUserPath(userId) {
  return /databases/$(database)/documents/organizations/simform/$(usersCollection())/$(userId);
}

match /organizations/simform/{collection}/{userId} {
  allow create, read: if isValidUserCollection(collection) && isSignedIn();
  allow delete, update: if isValidUserCollection(collection) && isSignedIn() && request.auth.uid == userId;
}
```
