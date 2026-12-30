import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rupa_rempah_app/data/repositories/auth_repository.dart';
import 'package:rupa_rempah_app/domain/models/app_user.dart';
import 'package:rupa_rempah_app/main.dart';

const _adminUser = AppUser(
  id: 5,
  fullName: 'Store Admin',
  username: 'admin',
  role: 'admin',
);

class _UnauthenticatedRepository extends AuthRepository {
  @override
  Future<AppUser?> restoreSession() async => null;
}

class _AdminRepository extends AuthRepository {
  _AdminRepository({this.restoredUser});

  final AppUser? restoredUser;

  @override
  Future<AppUser?> restoreSession() async => restoredUser;

  @override
  Future<AppUser> login({
    required String username,
    required String password,
  }) async => _adminUser;

  @override
  Future<void> logout() async {}
}

void main() {
  testWidgets('opens login when there is no saved session', (tester) async {
    await tester.pumpWidget(
      RupaRempahApp(repository: _UnauthenticatedRepository()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rupa Rempah'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets('registration control switches between auth forms', (
    tester,
  ) async {
    await tester.pumpWidget(
      RupaRempahApp(repository: _UnauthenticatedRepository()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar'), findsOneWidget);
    expect(find.text('Nama lengkap'), findsWidgets);

    await tester.tap(find.text('Sudah punya akun? Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk untuk melanjutkan belanja.'), findsOneWidget);
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('Facebook'), findsOneWidget);
  });

  testWidgets('admin login opens the admin dashboard', (tester) async {
    await tester.pumpWidget(RupaRempahApp(repository: _AdminRepository()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'admin');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Rupa Rempah · Admin'), findsOneWidget);
    expect(find.text('Kelola produk'), findsOneWidget);
    expect(find.text('Masuk untuk melanjutkan belanja.'), findsNothing);

    await tester.tap(find.text('Kelola produk'));
    await tester.pumpAndSettle();
    expect(find.text('Kelola Produk'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk untuk melanjutkan belanja.'), findsOneWidget);
  });

  testWidgets('restored admin session opens the admin dashboard', (
    tester,
  ) async {
    await tester.pumpWidget(
      RupaRempahApp(repository: _AdminRepository(restoredUser: _adminUser)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rupa Rempah · Admin'), findsOneWidget);
    expect(find.text('Kelola produk'), findsOneWidget);
  });
}
