import 'dart:async';

import 'package:chatview_connect/chatview_connect.dart';
import 'package:chatview_connect/src/database/database_service.dart';
import 'package:chatview_connect/src/storage/storage_service.dart';
import 'package:chatview_utils/chatview_utils.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final message = Message(
    id: 'm',
    message: 'Hi',
    createdAt: DateTime(2026, 12),
    sentBy: '1',
    editedAt: DateTime(2026, 12, 2),
  );

  setUpAll(
    () =>
        ChatViewConnect.initialize(ChatViewCloudService.firebase)
            .setCurrentUserId('1'),
  );

  ChatManager build(_Database database) => ChatManager.fromParticipants(
    chatRoomId: 'c',
    chatRoomType: ChatRoomType.oneToOne,
    currentUser: const ChatUser(id: '1', name: 'a'),
    otherUsers: const [ChatUser(id: '2', name: 'b')],
    scrollController: ScrollController(),
    service: CloudServices(database: database, storage: _Storage()),
  );

  test('onEditTap saves the new text with a new edit time', () async {
    final database = _Database();
    final before = DateTime.now();
    await build(database).onEditTap(message, message.copyWith(message: 'Hey'));

    final edit = database.edits.single;
    expect((edit.chatId, edit.messageId, edit.text), ('c', 'm', 'Hey'));
    expect(edit.editedAt.isBefore(before), isFalse);
  });

  group('a permission error of the messages stream', () {
    final error = FirebaseException(
      plugin: 'cloud_firestore',
      code: 'permission-denied',
    );

    Future<List<Object>> errorsOf(void Function(_Database) emit) async {
      final errors = <Object>[];
      await runZonedGuarded(() async {
        final database = _Database();
        build(database);
        await pumpEventQueue();
        emit(database);
        await pumpEventQueue();
      }, (error, _) => errors.add(error));
      return errors;
    }

    test('is ignored after the messages loaded, as the user left', () async {
      final errors = await errorsOf(
        (database) => database.messages
          ..add([message])
          ..addError(error),
      );
      expect(errors, isEmpty);
    });

    test('is reported when the messages never loaded', () async {
      final errors = await errorsOf(
        (database) => database.messages.addError(error),
      );
      expect(errors, [error]);
    });

    test('loads the messages again once the user is added back', () async {
      final database = _Database();
      final manager = build(database);
      await pumpEventQueue();
      database.messages
        ..add([message])
        ..addError(error);
      await pumpEventQueue();
      expect(database.messageStreams, 1);

      database.membership
        ..add(false)
        ..add(true);
      await pumpEventQueue();
      expect(database.messageStreams, 2);
      expect(database.membership.hasListener, isFalse);

      database.messages.add([message.copyWith(message: 'New')]);
      await pumpEventQueue();
      expect(manager.initialMessageList.single.message, 'New');
    });

    test('loads the messages again only once while the user is seen as a '
        'member', () async {
      final database = _Database();
      build(database);
      await pumpEventQueue();

      Future<void> loseAccess() async {
        database.messages
          ..add([message])
          ..addError(error);
        await pumpEventQueue();
      }

      // Added back before the removal was seen.
      await loseAccess();
      database.membership.add(true);
      await pumpEventQueue();
      expect(database.messageStreams, 2);

      // Still failing: the error has another cause.
      await loseAccess();
      database.membership.add(true);
      await pumpEventQueue();
      expect(database.messageStreams, 2);

      // A removal that was seen allows it again.
      database.membership
        ..add(false)
        ..add(true);
      await pumpEventQueue();
      expect(database.messageStreams, 3);
      await loseAccess();
      database.membership.add(true);
      await pumpEventQueue();
      expect(database.messageStreams, 4);
    });

    test('stops waiting for the user when the chat is closed', () async {
      final database = _Database();
      final manager = build(database);
      await pumpEventQueue();
      database.messages
        ..add([message])
        ..addError(error);
      await pumpEventQueue();
      expect(database.membership.hasListener, isTrue);
      manager.dispose();
      expect(database.membership.hasListener, isFalse);
    });
  });
}

class _Database extends Fake implements DatabaseService {
  // ignore: close_sinks
  final messages = StreamController<List<Message>>.broadcast();
  // ignore: close_sinks
  final membership = StreamController<bool>.broadcast();
  int messageStreams = 0;
  final edits =
      <({String chatId, String messageId, String text, DateTime editedAt})>[];

  @override
  Stream<Map<String, ChatRoomParticipant>> getChatRoomUsersMetadataStream({
    required String chatId,
    required String userId,
    required bool observeUserInfoChanges,
    int? limit,
  }) => const Stream.empty();

  @override
  Stream<List<Message>> getMessagesStream({
    required String chatId,
    required MessageSortBy sortBy,
    required MessageSortOrder sortOrder,
    int? limit,
    DocumentSnapshot<Message?>? startAfterDocument,
    DateTime? from,
  }) {
    messageStreams++;
    return messages.stream;
  }

  @override
  Stream<bool> isChatMemberStream({
    required String chatId,
    required String userId,
  }) => membership.stream;

  @override
  Future<void> editMessage({
    required int retry,
    required String chatId,
    required String messageId,
    required String text,
    required DateTime editedAt,
  }) async => edits.add((
    chatId: chatId,
    messageId: messageId,
    text: text,
    editedAt: editedAt,
  ));
}

class _Storage extends Fake implements StorageService {}
