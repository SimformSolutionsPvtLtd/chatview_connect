## 4.0.0

* **Breaking**: [71](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/71) Needs
  Flutter 3.47.0 and Dart 3.13.0 or newer, which means Android SDK 24, iOS 15 and macOS 12 or newer.
* **Breaking**: [74](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/74)
  Update `chatview_utils` to `^4.0.0` for `chatview` 4.0.0. `chatview` 3.x is no longer
  supported. `chatview` 4.0.0 renames its configuration classes and uses `material_ui`, so follow its
  [migration guide](https://github.com/SimformSolutionsPvtLtd/chatview/blob/main/doc/documentation.md#migration-guide-for-chatview-400).
* **Breaking**: [76](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/76)
  Update `cloud_firestore` to `^7.0.0` and `firebase_storage` to `^14.0.0`. Apps that use
  Firebase packages directly must update them too, for example `firebase_core` to 5.x.
* **Feat**: Add `ChatManager.onEditTap()` to edit text messages. Update your Firestore rules so that
  only the sender can edit a message.
* **Breaking**: With the new Firestore rules, users can send messages only as themselves. If your app calls
  `onSendTapFromMessage()` with the `sentBy` of another user, send those messages from your backend.
* **Fix**: Update your Firestore and Storage rules so that members who left or were removed from a group can't
  read, send or change messages, and only current chat members can open the media files of a chat. Media links
  they already have keep working. When a user is added back while the chat is open, its messages load again.
* **Breaking**: The new Storage rules no longer let every signed-in user read every file. If your app keeps
  other files in the same bucket, such as profile pictures, add your own rules for them.
* **Fix**: Update your Firestore rules so that users can't add themselves to a chat, only current members can
  delete it, and nobody can change the creator or type of an existing chat. Deploy the new rules after your
  users update the app. In older versions, creating a one-to-one chat fails with the new rules, and deleting
  a chat removes its messages and media but not the chat itself.
* **Fix**: Update your Firestore rules so that only signed-in chat members can change the chat list of another
  member, and only the user can pin or mute a chat for themselves.
* **Fix**: Fix the rules in the documentation blocking members from being removed from or added back to a
  group.
* **Fix**: [81](https://github.com/SimformSolutionsPvtLtd/chatview_connect/issues/81) Fix the chat list no
  longer updating existing chats after a chat is added or removed.
* **Fix**: Fix `includeEmptyChats: false` hiding one-to-one chats that have messages. With this
  option, a one-to-one chat now also leaves the list when its only message is deleted.
* **Chore**: [68](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/68) Use
  `flutter/foundation.dart` instead of the deprecated Material import.
* **Fix**: [69](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/69) Fix
  `Message.updatedAt` keeping its old time after a reaction.
* **Fix**: [70](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/70) Fix `pinChat()`
  and `muteChat()` not saving the change when the first attempt fails. They now throw the Firebase
  error if every attempt fails.
* **Chore**: [76](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/76) Remove
  the unused `intl` dependency.
* **Chore**: [73](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/73),
  [74](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/74),
  [75](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/75)
  The example app uses `chatview` 4.0.0 and `material_ui`, and its Android project uses
  Gradle 9.5.0, Android Gradle plugin 9.3.1, Kotlin 2.4.20 and compile SDK 36. Voice messages can be
  recorded on macOS.
* **Feat**: [65](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/65) Added AI
  coding-agent skill `chatview-connect-firebase` in `skills/`. Install it in your app with
  [`dart run skills@ get`](https://dart.dev/tools/pub/package-skills).

## 3.0.0

* **Feat**: [53](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/53) Introduced
  `ChatListManager` to support `ChatList` functionality with methods like `createChat()`,
  `createGroupChat()`, `pinChat()`, `muteChat()`, and `deleteChat()`.
* **Feat**: [49](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/49) Added
  `chatRoomChangesStream()` in ChatManager for real-time chat room updates.
* **Feat**: [51](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/51) Added
  `onLoadMoreData()` and `loadOldReplyMessage()` in ChatManager to fetch older messages and replies.
* **Breaking**: [61](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/61) Update package
  versions and refactor voice recording settings

## 0.0.1

* Initial release.
