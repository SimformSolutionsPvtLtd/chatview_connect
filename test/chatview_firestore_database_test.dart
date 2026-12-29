import 'package:chatview_connect/chatview_connect.dart';
import 'package:chatview_connect/src/database/firebase/chatview_firestore_collections.dart';
import 'package:chatview_connect/src/database/firebase/chatview_firestore_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late _Firestore firestore;
  final database = ChatViewFireStoreDatabase();

  setUpAll(
    () =>
        ChatViewConnect.initialize(ChatViewCloudService.firebase)
            .setCurrentUserId('alice'),
  );

  setUp(() async {
    firestore = _Firestore();
    ChatViewFireStoreCollections.firestoreInstance = firestore;
    for (final id in ['alice', 'bob', 'eve']) {
      await firestore.doc('users/$id').set({'id': id, 'name': id});
    }
  });

  Future<Map<String, dynamic>?> read(String path) async =>
      (await firestore.doc(path).get()).data();

  Future<String> createGroup() async => (await database.createGroupChat(
    userId: 'alice',
    groupName: 'Group',
    participants: {'bob': Role.admin},
  ))!;

  test('a one-to-one chat is saved with its creator', () async {
    // The rules let only the creator add themselves to a new chat.
    final id = await database.createOneToOneChat(
      userId: 'alice',
      otherUserId: 'bob',
    );
    expect((await read('chats/$id'))?['chat_room_create_by'], 'alice');
  });

  test('a user who was never in the group can be added', () async {
    final id = await createGroup();
    final isAdded = await database.addUserInGroup(
      retry: 0,
      chatId: id,
      userId: 'eve',
      role: Role.user,
      includeAllChatHistory: true,
    );
    expect(isAdded, isTrue);
    expect((await read('chats/$id/users/eve'))?['membership_status'], 'member');
    expect(await read('user_chats/eve/chats/$id'), isNotNull);
  });

  test('isChatMemberStream follows the membership of the user', () async {
    final id = await createGroup();
    final isMember = <bool>[];
    final subscription = database
        .isChatMemberStream(chatId: id, userId: 'bob')
        .listen(isMember.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();
    for (final status in [
      MembershipStatus.removed,
      MembershipStatus.member,
      MembershipStatus.left,
    ]) {
      await database.updateChatRoomUserMetadata(
        retry: 0,
        chatId: id,
        userId: 'bob',
        membershipStatus: status,
      );
      await pumpEventQueue();
    }
    expect(isMember, [true, false, true, false]);
  });

  test('a chat is deleted together with its participants', () async {
    final id = await createGroup();
    await firestore.doc('chats/$id/messages/m').set({'message': 'Hi'});

    expect(await database.deleteChat(retry: 0, chatId: id), isTrue);

    // One batch, because the rules let a member delete the participants only
    // along with the chat.
    expect(firestore.batches, 1);
    for (final path in [
      'chats/$id',
      'chats/$id/users/alice',
      'chats/$id/users/bob',
      'chats/$id/messages/m',
      'user_chats/alice/chats/$id',
      'user_chats/bob/chats/$id',
    ]) {
      expect(await read(path), isNull, reason: path);
    }
  });
}

class _Firestore extends FakeFirebaseFirestore {
  int batches = 0;

  @override
  WriteBatch batch() {
    batches++;
    return super.batch();
  }
}
