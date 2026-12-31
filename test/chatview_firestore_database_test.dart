import 'package:chatview_connect/chatview_connect.dart';
import 'package:chatview_connect/src/database/firebase/chatview_firestore_collections.dart';
import 'package:chatview_connect/src/database/firebase/chatview_firestore_database.dart';
import 'package:chatview_connect/src/models/user_chat_metadata.dart';
import 'package:chatview_utils/chatview_utils.dart';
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

  group('chatRoomChangesStream', () {
    late List<String> updates;
    late List<Object> errors;
    late List<String> removedChats;
    var messageCount = 0;

    Future<void> sendMessage(String chatId, String text) async {
      final createdAt = DateTime(2030).add(Duration(minutes: messageCount++));
      await ChatViewFireStoreCollections.messageCollection('chats/$chatId').add(
        Message(
          message: text,
          createdAt: createdAt,
          updatedAt: createdAt,
          sentBy: 'bob',
        ),
      );
      await pumpEventQueue();
    }

    // Changes made with a plain `firestore.doc()` don't work here: the fake
    // then reports all chats as added instead of only the changed one.
    DocumentReference<UserChatMetadata?> chatEntry(String chatId) =>
        ChatViewFireStoreCollections.userConversationsCollection(
          userId: 'alice',
        ).doc(chatId);

    /// Records the last message of every chat update as `chatId: message`.
    Future<void> listenToChats({bool includeEmptyChats = true}) async {
      final subscription = database
          .chatRoomChangesStream(
            userId: 'alice',
            includeEmptyChats: includeEmptyChats,
            includeUnreadMessagesCount: false,
            onRemovedChat: removedChats.add,
          )
          .listen(
            (chat) =>
                updates.add('${chat.chatId}: ${chat.lastMessage?.message}'),
            onError: errors.add,
          );
      addTearDown(subscription.cancel);
      await pumpEventQueue();
    }

    setUp(() {
      updates = [];
      errors = [];
      removedChats = [];
    });

    tearDown(() => expect(errors, isEmpty));

    test('existing chats keep updating after a chat is added', () async {
      final chatA = await createGroup();
      final chatB = await createGroup();
      await listenToChats();

      final chatC = await createGroup();
      await pumpEventQueue();
      updates.clear();

      await sendMessage(chatA, 'to A');
      await sendMessage(chatB, 'to B');
      await sendMessage(chatC, 'to C');
      expect(updates, ['$chatA: to A', '$chatB: to B', '$chatC: to C']);
    });

    test('existing chats keep updating after a chat is removed', () async {
      final chatA = await createGroup();
      final chatB = await createGroup();
      await listenToChats();

      await database.deleteChat(retry: 0, chatId: chatB);
      await pumpEventQueue();
      expect(removedChats, [chatB]);
      updates.clear();

      await sendMessage(chatA, 'to A');
      expect(updates, ['$chatA: to A']);
    });

    test('a removed chat updates again only once it is added back', () async {
      final chatA = await createGroup();
      final chatB = await createGroup();
      await listenToChats();

      await chatEntry(chatB).delete();
      await pumpEventQueue();
      updates.clear();
      await sendMessage(chatB, 'while removed');
      expect(updates, isEmpty);

      await chatEntry(chatB).set(const UserChatMetadata());
      await pumpEventQueue();
      updates.clear();
      await sendMessage(chatB, 'added back');
      await sendMessage(chatA, 'to A');
      expect(updates, ['$chatB: added back', '$chatA: to A']);
    });

    test('a chat updates once per message after its entry changes', () async {
      final chatA = await createGroup();
      final chatB = await createGroup();
      await listenToChats();

      await chatEntry(chatA).set(const UserChatMetadata(userId: 'bob'));
      await pumpEventQueue();
      updates.clear();

      await sendMessage(chatA, 'to A');
      await sendMessage(chatB, 'to B');
      expect(updates, ['$chatA: to A', '$chatB: to B']);
    });

    test(
      'empty one-to-one chats are hidden until their first message',
      () async {
        final chatA = (await database.createOneToOneChat(
          userId: 'alice',
          otherUserId: 'bob',
        ))!;
        final chatB = (await database.createOneToOneChat(
          userId: 'alice',
          otherUserId: 'eve',
        ))!;
        await sendMessage(chatA, 'to A');

        await listenToChats(includeEmptyChats: false);
        expect(updates, ['$chatA: to A']);

        await sendMessage(chatB, 'to B');
        expect(updates, ['$chatA: to A', '$chatB: to B']);
      },
    );

    test('a one-to-one chat is removed when its only message is', () async {
      final chatId = (await database.createOneToOneChat(
        userId: 'alice',
        otherUserId: 'bob',
      ))!;
      await sendMessage(chatId, 'first');
      await listenToChats(includeEmptyChats: false);
      expect(updates, ['$chatId: first']);
      expect(removedChats, isEmpty);

      final messages = await ChatViewFireStoreCollections.messageCollection(
        'chats/$chatId',
      ).get();
      await messages.docs.single.reference.delete();
      await pumpEventQueue();
      expect(removedChats, [chatId]);

      await sendMessage(chatId, 'second');
      expect(updates, ['$chatId: first', '$chatId: second']);
    });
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
