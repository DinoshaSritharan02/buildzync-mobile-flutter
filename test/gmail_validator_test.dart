import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/utils/gmail_validator.dart';

void main() {
  test('accepts valid @gmail.com addresses and rejects typos/non-gmail domains', () {
    expect(validateStrictGmailAddress('owner.user1@gmail.com'), isNull);
    expect(validateStrictGmailAddress('dgdfgd@gmil.com'), contains('@gmail.com'));
    expect(validateStrictGmailAddress('owner@gamil.com'), contains('@gmail.com'));
    expect(validateStrictGmailAddress('owner@yahoo.com'), contains('@gmail.com'));
    expect(validateStrictGmailAddress('ab@gmail.com'), contains('6–30'));
    expect(validateStrictGmailAddress('user..name@gmail.com'), contains('6–30'));
  });
}
