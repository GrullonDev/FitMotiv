import 'dart:isolate';

import 'package:dbcrypt/dbcrypt.dart';

/// bcrypt (cost 12) password hashing.
///
/// bcrypt is CPU-bound (~0.2-0.5 s per call). The async variants run it in a
/// short-lived isolate so request handling, DB pool I/O and timers are not
/// blocked while a login/registration is hashing; concurrent logins also use
/// several cores instead of serializing on the server isolate.
class PasswordHasher {
  static const _rounds = 12;

  static String hash(String password) {
    final crypt = DBCrypt();
    return crypt.hashpw(password, crypt.gensaltWithRounds(_rounds));
  }

  static bool verify(String password, String hashedPassword) {
    return DBCrypt().checkpw(password, hashedPassword);
  }

  static Future<String> hashAsync(String password) =>
      Isolate.run(() => hash(password));

  static Future<bool> verifyAsync(String password, String hashedPassword) =>
      Isolate.run(() => verify(password, hashedPassword));
}
