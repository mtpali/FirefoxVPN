import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vpn/core/ports.dart';

void main() {
  test('reads and replaces ports', () {
    expect(portOf('127.0.0.1:10810'), 10810);
    expect(portOf('[::1]:10820'), 10820);
    expect(portOf('localhost'), isNull);
    expect(withPort('127.0.0.1:10810', 20000), '127.0.0.1:20000');
    expect(withPort('0.0.0.0:10810', 20000), '0.0.0.0:20000');
    expect(withPort('', 20000), '127.0.0.1:20000');
    expect(validPort(80), isFalse);
    expect(validPort(10810), isTrue);
    expect(validPort(70000), isFalse);
  });

  test('suggests a free port after a taken one', () async {
    final taken = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(taken.close);
    expect(await isFree(taken.port), isFalse);
    final port = await findFreePort(taken.port - 1);
    expect(port, isNot(taken.port));
    expect(await isFree(port), isTrue);
  });
}
