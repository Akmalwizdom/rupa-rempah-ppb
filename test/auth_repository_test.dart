import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rupa_rempah_app/data/repositories/auth_repository.dart';
import 'package:rupa_rempah_app/data/services/session_token_store.dart';

class _MemoryTokenStore extends SessionTokenStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> save(String token) async {
    value = token;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

void main() {
  test('registration stores the returned server session', () async {
    final tokenStore = _MemoryTokenStore();
    final repository = AuthRepository(
      baseUrl: 'https://api.example.test/api',
      tokenStore: tokenStore,
      client: MockClient((request) async {
        expect(request.url.queryParameters['action'], 'register');
        expect(jsonDecode(request.body), {
          'full_name': 'Rupa User',
          'username': 'rupa.user',
          'password': 'long-enough-password',
        });
        return http.Response(
          jsonEncode({
            'user': {
              'id': 12,
              'full_name': 'Rupa User',
              'username': 'rupa.user',
              'role': 'customer',
              'provider': 'password',
              'email': null,
            },
            'session': {'token': 'server-session-token'},
          }),
          201,
        );
      }),
    );

    final user = await repository.register(
      fullName: 'Rupa User',
      username: 'rupa.user',
      password: 'long-enough-password',
    );

    expect(user.id, 12);
    expect(user.isAdmin, isFalse);
    expect(tokenStore.value, 'server-session-token');
  });

  test('login accepts the server-returned account role', () async {
    final tokenStore = _MemoryTokenStore();
    final repository = AuthRepository(
      baseUrl: 'https://api.example.test/api',
      tokenStore: tokenStore,
      client: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.queryParameters['action'], 'login');
        return http.Response(
          jsonEncode({
            'user': {
              'id': 4,
              'full_name': 'Customer',
              'username': 'customer',
              'role': 'customer',
              'provider': 'password',
              'email': null,
            },
            'session': {'token': 'customer-session'},
          }),
          200,
        );
      }),
    );

    final user = await repository.login(
      username: 'customer',
      password: 'correct-password',
    );

    expect(user.isAdmin, isFalse);
    expect(tokenStore.value, 'customer-session');
  });

  test('login rejects admin accounts and ends the returned session', () async {
    final tokenStore = _MemoryTokenStore();
    var logoutRequested = false;
    final repository = AuthRepository(
      baseUrl: 'https://api.example.test/api',
      tokenStore: tokenStore,
      client: MockClient((request) async {
        if (request.method == 'POST' &&
            request.url.queryParameters['action'] == 'login') {
          return http.Response(
            jsonEncode({
              'user': {
                'id': 5,
                'full_name': 'Store Admin',
                'username': 'admin',
                'role': 'admin',
                'provider': 'password',
                'email': null,
              },
              'session': {'token': 'admin-session'},
            }),
            200,
          );
        }
        logoutRequested =
            request.url.queryParameters['action'] == 'logout' &&
            request.headers['authorization'] == 'Bearer admin-session';
        return http.Response('{"status":"ok"}', 200);
      }),
    );

    await expectLater(
      repository.login(username: 'admin', password: 'correct-password'),
      throwsA(
        isA<AuthException>().having(
          (error) => error.message,
          'message',
          'Akun admin tidak dapat masuk ke aplikasi.',
        ),
      ),
    );

    expect(logoutRequested, isTrue);
    expect(tokenStore.value, isNull);
  });

  test(
    'restoring an admin session ends it instead of opening the app',
    () async {
      final tokenStore = _MemoryTokenStore()..value = 'saved-admin-session';
      var logoutRequested = false;
      final repository = AuthRepository(
        baseUrl: 'https://api.example.test/api',
        tokenStore: tokenStore,
        client: MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.queryParameters['action'] == 'me') {
            return http.Response(
              jsonEncode({
                'user': {
                  'id': 5,
                  'full_name': 'Store Admin',
                  'username': 'admin',
                  'role': 'admin',
                  'provider': 'password',
                  'email': null,
                },
              }),
              200,
            );
          }
          logoutRequested =
              request.url.queryParameters['action'] == 'logout' &&
              request.headers['authorization'] == 'Bearer saved-admin-session';
          return http.Response('{"status":"ok"}', 200);
        }),
      );

      await expectLater(
        repository.restoreSession(),
        throwsA(isA<AuthException>()),
      );

      expect(logoutRequested, isTrue);
      expect(tokenStore.value, isNull);
    },
  );
}
