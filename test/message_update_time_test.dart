import 'package:chatview_connect/src/database/firebase/chatview_firestore_collections.dart';
import 'package:chatview_utils/chatview_utils.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final createdAt = DateTime(2026, 12, 1, 10);
  final reactedAt = DateTime(2026, 12, 1, 11);
  final message = Message(
    id: '1',
    message: 'Hi',
    createdAt: createdAt,
    sentBy: '1',
    updatedAt: createdAt,
  );

  Message? read(Map<String, dynamic> data) =>
      ChatViewFireStoreCollections.messageFromFirestore(_Snapshot(data), null);

  test('updatedAt is the time of the last reaction', () {
    final data = ChatViewFireStoreCollections.messageToFirestore(message, null);
    expect(read({...data})?.updatedAt, createdAt);

    // A reaction updates only update_at.
    data['update_at'] = Timestamp.fromDate(reactedAt);
    expect(read(data)?.updatedAt, reactedAt);
  });

  test('update_at wins over an older updated_at in the document', () {
    final data = ChatViewFireStoreCollections.messageToFirestore(message, null)
      ..['updated_at'] = createdAt.toIso8601String()
      ..['update_at'] = Timestamp.fromDate(reactedAt);
    expect(read(data)?.updatedAt, reactedAt);
  });

  test('update_at is the only update time saved', () {
    final data = ChatViewFireStoreCollections.messageToFirestore(message, null);
    expect(data['update_at'], Timestamp.fromDate(createdAt));
    expect(data, isNot(contains('updated_at')));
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
