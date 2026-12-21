import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:bluegate_vpn/ui/browser_signin.dart';

void main() {
  group('FxaWebChannel', () {
    late List<String> replies;
    late List<(String, String)> sessions;
    late FxaWebChannel channel;

    // A message as the injected script posts it: WebView2 hands over a
    // map, Android's channel a JSON string.
    Map<String, Object?> message(String command, [Object? data]) => {
      'kind': 'webchannel',
      'detail': {
        'id': 'account_updates',
        'message': {'messageId': 'm1', 'command': command, 'data': data},
      },
    };

    const accounts = 'https://accounts.firefox.com/';

    final first = 'ab' * 32;
    final second = 'cd' * 32;

    setUp(() {
      replies = [];
      sessions = [];
      channel = FxaWebChannel(
        reply: replies.add,
        onSession: (email, token) => sessions.add((email, token)),
      );
    });

    test('answers that no one is signed in, and that linking is fine', () {
      channel.handle(message('fxaccounts:fxa_status'), currentUrl: accounts);
      channel.handle(
        jsonEncode(message('fxaccounts:can_link_account')),
        currentUrl: accounts,
      );
      expect(replies, hasLength(2));
      expect(replies[0], contains('"signedInUser":null'));
      expect(replies[1], contains('{"ok":true}'));
      expect(sessions, isEmpty);
    });

    test('reports the session at once, before any code is entered', () {
      channel.handle(
        message('fxaccounts:login', {
          'email': 'new@example.com',
          'sessionToken': first,
          'verified': false,
          'verificationMethod': 'email-otp',
        }),
        currentUrl: accounts,
      );
      expect(sessions, [('new@example.com', first)]);
    });

    test('reports a session once, and a new one again', () {
      final login = message('fxaccounts:login', {
        'email': 'new@example.com',
        'sessionToken': first,
      });
      channel.handle(login, currentUrl: accounts);
      channel.handle(jsonEncode(login), currentUrl: accounts);
      expect(sessions, hasLength(1));
      channel.handle(
        message('fxaccounts:login', {
          'email': 'new@example.com',
          'sessionToken': second,
          'verified': true,
        }),
        currentUrl: accounts,
      );
      expect(sessions.map((s) => s.$2), [first, second]);
    });

    test('declared origin is ignored; caller URL decides', () {
      // Security package 5: a forged origin field proves nothing.
      // Off the accounts page the message is dropped however it
      // labels itself; on it, the label does not matter.
      final forged = message('fxaccounts:login', {
        'email': 'evil@example.com',
        'sessionToken': first,
      });
      forged['origin'] = 'https://accounts.firefox.com';
      channel.handle(forged, currentUrl: 'https://evil.example/');
      channel.handle(forged, currentUrl: null);
      channel.handle(
        forged,
        currentUrl: 'https://accounts.firefox.com.evil.example/',
      );
      expect(sessions, isEmpty);
      forged['origin'] = 'https://evil.example';
      channel.handle(forged, currentUrl: accounts);
      expect(sessions, [('evil@example.com', first)]);
    });

    test('limits navigation', () {
      expect(
        signInNavigationAllowed(Uri.parse('https://accounts.firefox.com/')),
        isTrue,
      );
      expect(
        signInNavigationAllowed(Uri.parse('https://accounts.google.com/')),
        isTrue,
      );
      expect(
        signInNavigationAllowed(Uri.parse('https://evil.example/')),
        isFalse,
      );
      expect(
        signInNavigationAllowed(Uri.parse('http://accounts.firefox.com/')),
        isFalse,
      );
      expect(isFirefoxAccountsUrl('https://accounts.firefox.com/x'), isTrue);
      expect(isFirefoxAccountsUrl('https://evil.example/'), isFalse);
      expect(
        FxaWebChannel.hookJs('post'),
        contains("location.origin !== 'https://accounts.firefox.com'"),
      );
      expect(FxaWebChannel.hookJs('post'), isNot(contains('origin:')));
    });

    test('ignores what is no session', () {
      channel.handle(
        message('fxaccounts:login', {'sessionToken': 'short'}),
        currentUrl: accounts,
      );
      channel.handle(
        message('fxaccounts:login', 'not a map'),
        currentUrl: accounts,
      );
      channel.handle('not json', currentUrl: accounts);
      channel.handle({'kind': 'other'}, currentUrl: accounts);
      expect(sessions, isEmpty);
    });
  });
}
