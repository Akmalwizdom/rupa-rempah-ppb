import 'package:flutter_test/flutter_test.dart';
import 'package:rupa_rempah_app/data/repositories/auth_repository.dart';
import 'package:rupa_rempah_app/domain/models/app_user.dart';
import 'package:rupa_rempah_app/main.dart';

class _UnauthenticatedRepository extends AuthRepository {
  @override
  Future<AppUser?> restoreSession() async => null;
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

  testWidgets('registration control switches the form without admin login', (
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
    expect(find.text('Masuk sebagai admin'), findsNothing);
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('Facebook'), findsOneWidget);
  });
}
