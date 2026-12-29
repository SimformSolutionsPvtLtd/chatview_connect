## 3.1.0

* **Fix**: [66](https://github.com/SimformSolutionsPvtLtd/chatview_connect/issues/66) Update
  `chatview_utils` to `>=3.1.0 <3.2.0` so `chatview_connect` resolves with `chatview` 3.1.0.
* **Chore**: [68](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/68) Use
  `flutter/foundation.dart` instead of the deprecated Material import.
* **Fix**: [69](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/69) Fix
  `Message.updatedAt` keeping its old time after a reaction.
* **Fix**: [70](https://github.com/SimformSolutionsPvtLtd/chatview_connect/pull/70) Fix `pinChat()`
  and `muteChat()` not saving the change when the first attempt fails. They now throw the Firebase
  error if every attempt fails.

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
