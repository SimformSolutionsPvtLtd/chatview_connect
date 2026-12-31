# Custom fields and paths

Pass both configurations in the first `ChatViewConnect.initialize` call. Later
calls are ignored.

Different user field names:

```dart
ChatViewConnect.initialize(
  ChatViewCloudService.firebase,
  chatUserConfig: const ChatUserConfig(
    idKey: 'user_id',
    nameKey: 'first_name',
    profilePhotoKey: 'avatar',
  ),
);
```

Different collection names or a nested users collection:

```dart
ChatViewConnect.initialize(
  ChatViewCloudService.firebase,
  cloudServiceConfig: FirebaseCloudConfig(
    // The users collection is organizations/simform/simform_users.
    databasePathConfig: FirestoreChatDatabasePathConfig(
      userCollectionPath: 'organizations/simform',
    ),
    collectionNameConfig: FirestoreChatCollectionNameConfig(
      users: 'simform_users',
      chats: 'conversations',
    ),
  ),
);
```

Collection names can't be empty or contain `/`. Update the security rules too:
renamed collections and a nested users collection need different changes
(`security-rules.md` in this folder).
