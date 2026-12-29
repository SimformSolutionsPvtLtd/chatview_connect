import 'package:chatview_connect/src/database/firebase/chatview_firestore_collections.dart';
import 'package:chatview_utils/chatview_utils.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final createdAt = DateTime(2026, 12, 1, 10);
  final editedAt = DateTime(2026, 12, 1, 11);
  final message = Message(
    id: '1',
    message: 'Hi',
    createdAt: createdAt,
    sentBy: '1',
    updatedAt: createdAt,
  );

  Message? read(Map<String, dynamic> data) =>
      ChatViewFireStoreCollections.messageFromFirestore(_Snapshot(data), null);

  test('an edit saves only the text and the edit time', () {
    // The chat list picks the last message by update_at, so an edit that
    // changed it would show an old message as the latest one.
    expect(
      ChatViewFireStoreCollections.messageEditToFirestore(
        text: 'Hello',
        editedAt: editedAt,
      ),
      {'message': 'Hello', 'edited_at': Timestamp.fromDate(editedAt)},
    );
  });

  test('an edited message is read with its edit time', () {
    final edited = read({
      ...ChatViewFireStoreCollections.messageToFirestore(message, null),
      ...ChatViewFireStoreCollections.messageEditToFirestore(
        text: 'Hello',
        editedAt: editedAt,
      ),
    });
    expect(edited?.message, 'Hello');
    expect(edited?.editedAt, editedAt);
    expect(edited?.updatedAt, createdAt);
    expect(edited?.createdAt, createdAt);
  });

  test('a message that was never edited has no edit time', () {
    final data = ChatViewFireStoreCollections.messageToFirestore(message, null);
    expect(data, isNot(contains('edited_at')));
    expect(read(data)?.editedAt, isNull);
  });

  test('the edit time of a whole message is saved as a Timestamp', () {
    final data = ChatViewFireStoreCollections.messageToFirestore(
      message.copyWith(editedAt: editedAt),
      null,
    );
    expect(data['edited_at'], Timestamp.fromDate(editedAt));
  });
}

// ignore: subtype_of_sealed_class
class _Snapshot extends Fake implements DocumentSnapshot<Map<String, dynamic>> {
  _Snapshot(this._data);

  final Map<String, dynamic> _data;

  @override
  String get id => '1';

  @override
  Map<String, dynamic>? data() => _data;
}
