import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versescroll/core/utils/open_link.dart';

void main() {
  test('openLink swallows ACTIVITY_NOT_FOUND and returns false', () async {
    var calls = 0;
    final opened = await openLink(
      Uri(scheme: 'tel', path: '1234'),
      launch: (_) async {
        calls++;
        throw PlatformException(code: 'ACTIVITY_NOT_FOUND');
      },
    );
    expect(opened, isFalse);
    expect(calls, 1);
  });

  test('openLink ignores an empty link without launching', () async {
    var calls = 0;
    final opened = await openLink(
      Uri.parse(''),
      launch: (_) async {
        calls++;
        return true;
      },
    );
    expect(opened, isFalse);
    expect(calls, 0);
  });

  test('openLink passes a working link through', () async {
    final opened = await openLink(
      Uri.parse('https://example.com'),
      launch: (_) async => true,
    );
    expect(opened, isTrue);
  });
}
