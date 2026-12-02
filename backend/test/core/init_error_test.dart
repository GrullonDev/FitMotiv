import 'dart:io';

import 'package:test/test.dart';

import '../../main.dart' show describeInitError;

void main() {
  group('describeInitError', () {
    test('TLS handshake failures get a hint but no details', () {
      const e = HandshakeException('CERTIFICATE_VERIFY_FAILED secret-host');
      final text = describeInitError(e);
      expect(text, 'HandshakeException (TLS handshake failed)');
      expect(text, isNot(contains('secret-host')));
    });

    test('other errors are reported by type only', () {
      final text = describeInitError(
        const SocketException('Failed host lookup: secret-host.example'),
      );
      expect(text, 'SocketException');
    });
  });
}
