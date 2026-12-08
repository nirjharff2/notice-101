import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/notice_repository.dart';

/// Stores one complete snapshot so a bulk operation has one commit boundary.
abstract interface class ReadStateStore {
  Future<Map<String, bool>> read();

  /// Implementations must leave the previous snapshot intact if this fails.
  Future<void> write(Map<String, bool> flags);
}

class SharedPreferencesReadStateStore implements ReadStateStore {
  SharedPreferencesReadStateStore(this.preferences);

  static const storageKey = 'notice_101.read_flags.v1';

  final SharedPreferences preferences;

  @override
  Future<Map<String, bool>> read() async {
    try {
      // The legacy plugin optimistically caches writes. Refresh that cache so a
      // previously rejected platform write cannot reappear after recreation.
      await preferences.reload();
      final encoded = preferences.getString(storageKey);
      if (encoded == null) return <String, bool>{};
      final decoded = jsonDecode(encoded);
      if (decoded is! Map<String, dynamic> ||
          decoded.values.any((value) => value is! bool)) {
        throw const NoticeFailure(NoticeFailureKind.storage);
      }
      return decoded.cast<String, bool>();
    } on Object {
      throw const NoticeFailure(NoticeFailureKind.storage);
    }
  }

  @override
  Future<void> write(Map<String, bool> flags) async {
    try {
      final saved = await preferences.setString(storageKey, jsonEncode(flags));
      if (!saved) throw const NoticeFailure(NoticeFailureKind.storage);
    } on Object {
      // Best effort cache repair; read() also reloads before trusting any flag.
      try {
        await preferences.reload();
      } on Object {
        // The original write still fails; callers retain their prior snapshot.
      }
      throw const NoticeFailure(NoticeFailureKind.storage);
    }
  }
}

/// In-memory implementation for deterministic tests and isolated previews.
class MemoryReadStateStore implements ReadStateStore {
  MemoryReadStateStore([Map<String, bool> initialFlags = const {}])
    : _flags = Map<String, bool>.of(initialFlags);

  Map<String, bool> _flags;

  @override
  Future<Map<String, bool>> read() async => Map<String, bool>.of(_flags);

  @override
  Future<void> write(Map<String, bool> flags) async {
    _flags = Map<String, bool>.of(flags);
  }
}
