import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data/repositories/auth_repository.dart';
import 'data/services/database_initializer.dart'
    if (dart.library.io) 'data/services/database_initializer_io.dart'
    if (dart.library.js_interop) 'data/services/database_initializer_web.dart';
import 'data/repositories/product_repository.dart';
import 'domain/models/product.dart';
import 'domain/models/purchase.dart';
import 'domain/models/app_user.dart';
import 'ui/features/auth/view_models/auth_view_model.dart';
import 'ui/features/admin/admin_console_screens.dart';
import 'ui/features/catalog/view_models/catalog_view_model.dart';
import 'ui/features/payment/manual_transfer_screen.dart';
import 'data/services/purchase_history_service.dart';
import 'data/services/midtrans_service.dart';
import 'ui/features/payment/midtrans_core_payment_screen.dart';
import 'data/services/rajaongkir_service.dart';
import 'firebase_options.dart';


part 'ui/features/splash/splash_screen.dart';
part 'ui/features/auth/login_screen.dart';
part 'ui/features/catalog/dashboard_screen.dart';
part 'ui/features/payment/payment_screen.dart';
part 'ui/features/history/purchase_history_screen.dart';
part 'ui/features/admin/admin_product_screen.dart';

const ink = Color(0xFF24352B);
const leaf = Color(0xFF3D6B4A);
const cream = Color(0xFFF8F5ED);
const errorInk = Color(0xFFB3261E);

const callCenterNumber = '0856-4223-6040';
const storeAddress =
    'Jl. Samudra Pasai IX, Kadipiro, Kec. Banjarsari, Kota Surakarta, Jawa Tengah 57136';
const smsMessage = 'Halo Rupa Rempah Manisha Solo, saya ingin pesan dong';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initializeDatabaseFactory();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const RupaRempahApp(firebaseConfigured: true));
}

class RupaRempahApp extends StatelessWidget {
  const RupaRempahApp({
    super.key,
    this.firebaseConfigured = false,
    this.repository,
  });

  final bool firebaseConfigured;
  final AuthRepository? repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Rupa Rempah',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: cream,
        colorScheme: ColorScheme.fromSeed(seedColor: leaf),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: leaf, width: 1.5),
          ),
        ),
      ),
      home: SplashScreen(
        firebaseConfigured: firebaseConfigured,
        repository: repository,
      ),
    );
  }
}

String formatRupiah(int value) {
  return 'Rp ${value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.')}';
}

void showProduct(BuildContext context, Product product) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            product.name,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            product.category,
            style: const TextStyle(color: leaf, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          Text(
            product.description,
            style: TextStyle(color: ink.withValues(alpha: .75), height: 1.5),
          ),
          const SizedBox(height: 18),
          Text(
            formatRupiah(product.price),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
        ],
      ),
    ),
  );
}

Future<AppUser?> showUpdate(
  BuildContext context,
  AuthRepository repository,
  AppUser account,
) async {
  final parentContext = context;
  final name = TextEditingController(text: account.fullName);
  final username = TextEditingController(text: account.username);
  final currentPassword = TextEditingController();
  final newPassword = TextEditingController();
  String? errorMessage;
  var isSaving = false;
  final updatedAccount = await showDialog<AppUser>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        backgroundColor: cream,
        surfaceTintColor: cream,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Perbarui akun',
          style: TextStyle(
            color: ink,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama lengkap'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: username,
                decoration: const InputDecoration(labelText: 'Username'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: currentPassword,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password saat ini (jika mengganti password)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newPassword,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password baru (opsional, minimal 10 karakter)',
                ),
              ),
              if (errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(errorMessage!, style: const TextStyle(color: errorInk)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: isSaving
                ? null
                : () async {
                    if (name.text.trim().isEmpty ||
                        username.text.trim().length < 3) {
                      setDialogState(
                        () => errorMessage = 'Nama dan username wajib diisi.',
                      );
                      return;
                    }
                    if (newPassword.text.isNotEmpty &&
                        newPassword.text.length < 10) {
                      setDialogState(
                        () =>
                            errorMessage = 'Password baru minimal 10 karakter.',
                      );
                      return;
                    }
                    setDialogState(() {
                      errorMessage = null;
                      isSaving = true;
                    });
                    try {
                      final updated = await repository.updateAccount(
                        fullName: name.text,
                        username: username.text,
                        currentPassword: currentPassword.text,
                        newPassword: newPassword.text,
                      );
                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext, updated);
                      }
                      if (parentContext.mounted) {
                        ScaffoldMessenger.of(parentContext).showSnackBar(
                          const SnackBar(
                            content: Text('Data akun berhasil diperbarui.'),
                          ),
                        );
                      }
                    } catch (error) {
                      setDialogState(() {
                        errorMessage = error.toString().replaceFirst(
                          'Exception: ',
                          '',
                        );
                        isSaving = false;
                      });
                    }
                  },
            style: FilledButton.styleFrom(backgroundColor: leaf),
            child: isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Simpan'),
          ),
        ],
      ),
    ),
  );
  name.dispose();
  username.dispose();
  currentPassword.dispose();
  newPassword.dispose();
  return updatedAccount;
}

// â”€â”€ Admin Product Screen â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

