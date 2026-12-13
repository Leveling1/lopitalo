import 'dart:convert';

abstract final class InvitationQr {
  static String? code(String payload) {
    try {
      final json = jsonDecode(payload);
      if (json is! Map || json['kind'] != 'lopitalo.invite.v1') return null;
      final code = json['code'];
      return code is String && RegExp(r'^[A-Z0-9]{6}$').hasMatch(code)
          ? code
          : null;
    } on FormatException {
      return null;
    }
  }
}
