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
