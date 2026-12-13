import 'dart:convert';
import 'package:lopitalo/core/security/secret_store.dart';

/// File durable des révocations : aucune suspension locale ne dépend du réseau.
class InvitationRevocations {
  InvitationRevocations(this.store);
  final SecretStore store;
  static const _key = 'lopitalo.invitation_revocations';
  Future<List<String>> read() async {
    final raw = await store.read(_key);
    return raw == null ? [] : List<String>.from(jsonDecode(raw) as List);
  }

  Future<void> _pending = Future.value();

  Future<void> _change(String id, {required bool remove}) {
    final next = _pending.then((_) async {
      final ids = (await read()).toSet();
      if (remove) {
        ids.remove(id);
      } else {
        ids.add(id);
      }
      await store.write(_key, jsonEncode(ids.toList()));
    });
    _pending = next.catchError((Object _) {});
    return next;
  }

  Future<void> add(String id) => _change(id, remove: false);
  Future<void> remove(String id) => _change(id, remove: true);
}
