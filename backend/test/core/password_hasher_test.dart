import 'package:test/test.dart';

import '../../lib/core/utils/password_hasher.dart';

void main() {
  test('hashAsync / verifyAsync round-trip and match the sync API', () async {
    final hash = await PasswordHasher.hashAsync('Passw0rdX');
    expect(hash, startsWith(r'$2'));
    expect(await PasswordHasher.verifyAsync('Passw0rdX', hash), isTrue);
    expect(await PasswordHasher.verifyAsync('wrong', hash), isFalse);
    expect(PasswordHasher.verify('Passw0rdX', hash), isTrue);
  });

  test('concurrent verifications do not block the event loop', () async {
    final hash = PasswordHasher.hash('Passw0rdX');
    var ticks = 0;
    final stopwatch = Stopwatch()..start();
    final ticker = Stream<void>.periodic(
      const Duration(milliseconds: 20),
    ).listen((_) => ticks++);
    await Future.wait(
      List.generate(4, (_) => PasswordHasher.verifyAsync('Passw0rdX', hash)),
    );
    await ticker.cancel();
    // With sync bcrypt the timer could not fire while hashing.
    expect(ticks, greaterThan(stopwatch.elapsedMilliseconds ~/ 20 ~/ 4));
  });
}
