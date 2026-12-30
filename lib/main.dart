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

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.firebaseConfigured,
    this.repository,
  });

  final bool firebaseConfigured;
  final AuthRepository? repository;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _restoreSession());
  }

  Future<void> _restoreSession() async {
    final repository = widget.repository ?? AuthRepository();
    AppUser? user;
    String? restoreError;
    var redirectUserSignedIn = false;
    try {
      if (kIsWeb && widget.firebaseConfigured) {
        final redirectResult = await FirebaseAuth.instance.getRedirectResult();
        final firebaseUser = redirectResult.user;
        if (firebaseUser != null) {
          redirectUserSignedIn = true;
          final idToken = await firebaseUser.getIdToken();
          if (idToken == null || idToken.isEmpty) {
            throw StateError('Firebase tidak mengembalikan token identitas.');
          }
          user = await repository.socialLogin(idToken);
        }
      }
      user ??= await repository.restoreSession();
    } catch (error) {
      if (redirectUserSignedIn) {
        await FirebaseAuth.instance.signOut();
      }
      restoreError = error.toString().replaceFirst('Exception: ', '');
    }
    if (!mounted) return;
    if (user != null) {
      _openAuthenticatedHome(
        context,
        user,
        repository,
        widget.firebaseConfigured,
      );
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          repository: repository,
          firebaseConfigured: widget.firebaseConfigured,
          initialMessage: restoreError,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFEAF1DD), cream],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 92,
                height: 92,
                decoration: const BoxDecoration(
                  color: leaf,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.spa_rounded,
                  size: 48,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Rupa Rempah',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Racikan baik untuk hari yang lebih baik',
                style: TextStyle(color: ink.withOpacity(.75)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.repository,
    required this.firebaseConfigured,
    this.initialMessage,
  });

  final AuthRepository repository;
  final bool firebaseConfigured;
  final String? initialMessage;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final fullName = TextEditingController();
  final username = TextEditingController();
  final password = TextEditingController();
  bool isRegisterMode = false;
  Future<void>? _googleSignInInitialization;
  late final AuthViewModel viewModel = AuthViewModel(
    repository: widget.repository,
  );

  @override
  void initState() {
    super.initState();
    viewModel.errorMessage = widget.initialMessage;
  }

  @override
  void dispose() {
    fullName.dispose();
    username.dispose();
    password.dispose();
    viewModel.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (isRegisterMode && !validateRegistration()) return;
    final user = isRegisterMode
        ? await viewModel.register(
            fullName: fullName.text,
            username: username.text,
            password: password.text,
          )
        : await viewModel.login(username.text, password.text);
    if (!mounted || user == null) return;
    _openAuthenticatedHome(
      context,
      user,
      widget.repository,
      widget.firebaseConfigured,
    );
  }

  Future<void> socialLogin({required bool useGoogle}) async {
    if (!widget.firebaseConfigured) {
      viewModel.showError(
        'Login sosial belum dikonfigurasi. Isi Firebase build options dan aktifkan provider di Firebase Console.',
      );
      return;
    }
    try {
      final UserCredential credential;
      if (kIsWeb) {
        final AuthProvider provider;
        if (useGoogle) {
          provider = GoogleAuthProvider();
        } else {
          provider = FacebookAuthProvider()
            ..addScope('email')
            ..setCustomParameters({'display': 'popup'});
        }
        final isMobileWeb =
            defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS;
        if (isMobileWeb && !useGoogle) {
          await FirebaseAuth.instance.signInWithRedirect(provider);
          return;
        }
        credential = await FirebaseAuth.instance.signInWithPopup(provider);
      } else if (useGoogle) {
        _googleSignInInitialization ??= GoogleSignIn.instance.initialize();
        await _googleSignInInitialization;
        final googleUser = await GoogleSignIn.instance.authenticate();
        final googleIdToken = googleUser.authentication.idToken;
        if (googleIdToken == null || googleIdToken.isEmpty) {
          throw StateError('Google tidak mengembalikan ID token.');
        }
        credential = await FirebaseAuth.instance.signInWithCredential(
          GoogleAuthProvider.credential(idToken: googleIdToken),
        );
      } else {
        final result = await FacebookAuth.instance.login(
          permissions: const ['email', 'public_profile'],
        );
        if (result.status == LoginStatus.cancelled) return;
        final facebookAccessToken = result.accessToken?.tokenString;
        if (result.status != LoginStatus.success ||
            facebookAccessToken == null ||
            facebookAccessToken.isEmpty) {
          throw StateError(
            result.message ?? 'Login Facebook gagal mendapatkan access token.',
          );
        }
        credential = await FirebaseAuth.instance.signInWithCredential(
          FacebookAuthProvider.credential(facebookAccessToken),
        );
      }
      final idToken = await credential.user?.getIdToken();
      if (idToken == null || idToken.isEmpty) {
        throw Exception('Firebase tidak mengembalikan token identitas.');
      }
      final user = await viewModel.socialLogin(idToken);
      if (!mounted) return;
      if (user == null) {
        await FirebaseAuth.instance.signOut();
        return;
      }
      _openAuthenticatedHome(
        context,
        user,
        widget.repository,
        widget.firebaseConfigured,
      );
    } catch (error) {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        viewModel.showError(error.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  bool validateRegistration() {
    final validationMessage = switch ((
      fullName.text.trim().isEmpty,
      username.text.trim().isEmpty,
      password.text.isEmpty,
    )) {
      (true, _, _) => 'Nama lengkap wajib diisi.',
      (_, true, _) => 'Username wajib diisi.',
      (_, _, true) => 'Password wajib diisi.',
      (_, _, _) when password.text.length < 10 =>
        'Password minimal 10 karakter.',
      _ => null,
    };

    if (validationMessage == null) return true;
    viewModel.showError(validationMessage);
    return false;
  }

  void resetForm() {
    fullName.clear();
    username.clear();
    password.clear();
    viewModel.errorMessage = null;
    if (mounted) setState(() {});
  }

  Widget buildSubmitButton(String label) {
    return SizedBox(
      height: 54,
      child: FilledButton(
        onPressed: viewModel.isLoading ? null : submit,
        style: FilledButton.styleFrom(
          backgroundColor: leaf,
          fixedSize: const Size.fromHeight(54),
          minimumSize: Size.zero,
          maximumSize: const Size.fromHeight(54),
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: viewModel.isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(label),
      ),
    );
  }

  Widget buildResetButton() {
    return OutlinedButton(
      onPressed: viewModel.isLoading ? null : resetForm,
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        fixedSize: const Size.fromHeight(54),
        minimumSize: Size.zero,
        maximumSize: const Size.fromHeight(54),
        padding: EdgeInsets.zero,
        side: const BorderSide(color: leaf),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: const Text('Reset'),
    );
  }

  Widget buildSocialButton({
    required String label,
    required Widget icon,
    required bool useGoogle,
  }) {
    return SizedBox(
      height: 48,
      child: OutlinedButton.icon(
        onPressed: viewModel.isLoading
            ? null
            : () => socialLogin(useGoogle: useGoogle),
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: BorderSide(color: ink.withValues(alpha: .28)),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: icon,
        label: Text(label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: ListenableBuilder(
                listenable: viewModel,
                builder: (context, _) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Rupa Rempah',
                        style: TextStyle(
                          fontSize: 29,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isRegisterMode
                            ? 'Buat akun untuk mulai berbelanja.'
                            : 'Masuk untuk melanjutkan belanja.',
                        style: TextStyle(color: ink.withOpacity(.75)),
                      ),
                      const SizedBox(height: 36),
                      if (isRegisterMode) ...[
                        const Text(
                          'Nama lengkap',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: fullName,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Nama lengkap',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                      const Text(
                        'Username',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: username,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Username',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Password',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: password,
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => submit(),
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                      ),
                      if (viewModel.errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Text(
                            viewModel.errorMessage!,
                            style: const TextStyle(color: errorInk),
                          ),
                        ),
                      const SizedBox(height: 26),
                      if (isRegisterMode)
                        Row(
                          children: [
                            Expanded(child: buildSubmitButton('Daftar')),
                            const SizedBox(width: 12),
                            Expanded(child: buildResetButton()),
                          ],
                        )
                      else ...[
                        SizedBox(
                          width: double.infinity,
                          child: buildSubmitButton('Masuk'),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: viewModel.isLoading ? null : resetForm,
                            child: const Text('Bersihkan isian'),
                          ),
                        ),
                      ],
                      if (!isRegisterMode) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Expanded(child: Divider()),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text(
                                'atau gunakan akun',
                                style: TextStyle(
                                  color: ink.withOpacity(.75),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: 14),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final google = buildSocialButton(
                              label: 'Google',
                              useGoogle: true,
                              icon: SizedBox(
                                width: 20,
                                height: 20,
                                child: SvgPicture.asset(
                                  'assets/icons/google.svg',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            );
                            final facebook = buildSocialButton(
                              label: 'Facebook',
                              useGoogle: false,
                              icon: SizedBox(
                                width: 20,
                                height: 20,
                                child: SvgPicture.asset(
                                  'assets/icons/facebook.svg',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            );
                            if (constraints.maxWidth < 360) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  google,
                                  const SizedBox(height: 10),
                                  facebook,
                                ],
                              );
                            }
                            return Row(
                              children: [
                                Expanded(child: google),
                                const SizedBox(width: 12),
                                Expanded(child: facebook),
                              ],
                            );
                          },
                        ),
                      ],
                      const SizedBox(height: 12),
                      Center(
                        child: TextButton(
                          onPressed: viewModel.isLoading
                              ? null
                              : () {
                                  setState(() {
                                    isRegisterMode = !isRegisterMode;
                                    viewModel.errorMessage = null;
                                  });
                                },
                          child: Text(
                            isRegisterMode
                                ? 'Sudah punya akun? Masuk'
                                : 'Belum punya akun? Daftar',
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void _openAuthenticatedHome(
  BuildContext context,
  AppUser user,
  AuthRepository repository,
  bool firebaseConfigured,
) {
  final navigator = Navigator.of(context);
  if (user.isAdmin) {
    navigator.pushReplacement(
      MaterialPageRoute(
        builder: (_) => AdminDashboardScreen(
          fullName: user.fullName,
          onManageProducts: () => navigator.push(
            MaterialPageRoute(builder: (_) => const AdminProductScreen()),
          ),
          onLogout: () => _logout(navigator, repository, firebaseConfigured),
        ),
      ),
    );
    return;
  }

  navigator.pushReplacement(
    MaterialPageRoute(
      builder: (_) => DashboardScreen(
        user: user,
        repository: repository,
        historyService: PurchaseHistoryService(),
        firebaseConfigured: firebaseConfigured,
      ),
    ),
  );
}

Future<void> _logout(
  NavigatorState navigator,
  AuthRepository repository,
  bool firebaseConfigured,
) async {
  String? logoutError;
  try {
    await repository.logout();
  } catch (error) {
    logoutError = error.toString().replaceFirst('Exception: ', '');
  }
  if (firebaseConfigured) {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (error) {
      logoutError ??= error.toString().replaceFirst('Exception: ', '');
    }
  }
  navigator.pushAndRemoveUntil(
    MaterialPageRoute(
      builder: (_) => LoginScreen(
        repository: repository,
        firebaseConfigured: firebaseConfigured,
        initialMessage: logoutError,
      ),
    ),
    (_) => false,
  );
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.user,
    required this.repository,
    required this.historyService,
    required this.firebaseConfigured,
  });

  final AppUser user;
  final AuthRepository repository;
  final PurchaseHistoryService historyService;
  final bool firebaseConfigured;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final catalog = CatalogViewModel();
  String query = '';
  late AppUser _user;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
  }

  @override
  void dispose() {
    catalog.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        backgroundColor: cream,
        surfaceTintColor: cream,
        title: Semantics(
          label: 'Rupa Rempah',
          image: true,
          child: const Icon(Icons.spa_rounded, color: leaf, size: 29),
        ),
        actions: [
          IconButton(
            tooltip: 'Bantuan dan akun',
            onPressed: () => showMenuSheet(context),
            icon: const Icon(Icons.more_horiz, color: ink),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: catalog,
        builder: (context, _) {
          if (catalog.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (catalog.errorMessage != null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, color: leaf, size: 48),
                  const SizedBox(height: 12),
                  Text(catalog.errorMessage!),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: catalog.loadProducts,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            );
          }

          final visibleProducts = catalog.products.where((product) {
            final term = query.toLowerCase();
            return product.name.toLowerCase().contains(term) ||
                product.category.toLowerCase().contains(term);
          }).toList();

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo, ${_user.fullName}',
                        style: const TextStyle(
                          color: leaf,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Temukan racikan favoritmu.',
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        onChanged: (value) => setState(() => query = value),
                        decoration: const InputDecoration(
                          labelText: 'Cari produk',
                          hintText: 'Cari produk atau kategori',
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Produk pilihan',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: ink,
                            ),
                          ),
                          Text(
                            '${visibleProducts.length} produk',
                            style: TextStyle(color: ink.withOpacity(.75)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
                sliver: SliverToBoxAdapter(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final columnCount = constraints.maxWidth >= 700 ? 3 : 2;
                      final columns = List.generate(
                        columnCount,
                        (_) => <Product>[],
                      );
                      for (
                        var index = 0;
                        index < visibleProducts.length;
                        index++
                      ) {
                        columns[index % columnCount].add(
                          visibleProducts[index],
                        );
                      }

                      if (visibleProducts.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 54),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.inventory_2_outlined,
                                color: leaf,
                                size: 44,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                query.isEmpty
                                    ? 'Belum ada produk di katalog.'
                                    : 'Produk tidak ditemukan.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (query.isNotEmpty)
                                TextButton(
                                  onPressed: () => setState(() => query = ''),
                                  child: const Text('Hapus pencarian'),
                                ),
                            ],
                          ),
                        );
                      }

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (
                            var columnIndex = 0;
                            columnIndex < columns.length;
                            columnIndex++
                          ) ...[
                            if (columnIndex > 0) const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                children: [
                                  for (
                                    var productIndex = 0;
                                    productIndex < columns[columnIndex].length;
                                    productIndex++
                                  ) ...[
                                    if (productIndex > 0)
                                      const SizedBox(height: 16),
                                    buildProductCard(
                                      context,
                                      columns[columnIndex][productIndex],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: catalog,
        builder: (context, _) {
          return Material(
            color: Colors.transparent,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: Semantics(
                  button: catalog.itemCount > 0,
                  label: catalog.itemCount == 0
                      ? 'Total jual belum ada produk'
                      : 'Buka pembayaran, total ${formatRupiah(catalog.total)}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: catalog.itemCount == 0
                        ? null
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PaymentScreen(
                                catalog: catalog,
                                historyService: widget.historyService,
                                repository: widget.repository,
                              ),
                            ),
                          ),
                    child: Ink(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: catalog.itemCount == 0
                            ? const Color(0xFFD8DED5)
                            : leaf,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.shopping_bag_outlined,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              catalog.itemCount == 0
                                  ? 'Total Jual: belum ada produk'
                                  : 'Total Jual (${catalog.itemCount} item)',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            formatRupiah(catalog.total),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget buildProductCard(BuildContext context, Product product) {
    return ProductCard(
      product: product,
      quantity: catalog.quantityOf(product),
      onTapImage: () {
        catalog.add(product);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${product.name} ditambahkan ke Total Jual.'),
            duration: const Duration(milliseconds: 900),
          ),
        );
      },
      onAdd: () => catalog.add(product),
      onRemove: () => catalog.remove(product),
      onTapName: () => showProduct(context, product),
    );
  }

  void showMenuSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .8,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 4, 24, 10),
              child: Text(
                'Bantuan & akun',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            menuTile(
              Icons.call_outlined,
              'Call Center',
              callCenterNumber,
              () => launchExternal(Uri(scheme: 'tel', path: callCenterNumber)),
            ),
            menuTile(
              Icons.sms_outlined,
              'SMS Center',
              'Kirim pesan ke Rupa Rempah',
              () => launchExternal(
                Uri(
                  scheme: 'sms',
                  path: callCenterNumber,
                  queryParameters: {'body': smsMessage},
                ),
              ),
            ),
            menuTile(
              Icons.location_on_outlined,
              'Lokasi / Maps',
              storeAddress,
              () => launchExternal(
                Uri.https('www.google.com', '/maps/search/', {
                  'api': '1',
                  'query': 'Rumah Rempah Manisha Solo, $storeAddress',
                }),
              ),
            ),
            menuTile(
              Icons.history,
              'Riwayat pembelian',
              'Lihat transaksi yang pernah dibuat',
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      PurchaseHistoryScreen(service: widget.historyService),
                ),
              ),
            ),
            menuTile(
              Icons.manage_accounts_outlined,
              'Perbarui akun',
              'Ubah nama, username, atau password',
              () async {
                final updated = await showUpdate(
                  context,
                  widget.repository,
                  _user,
                );
                if (updated != null && mounted) {
                  setState(() => _user = updated);
                }
              },
            ),
            menuTile(
              Icons.logout,
              'Logout',
              'Keluar dari akun',
              () => _logout(
                Navigator.of(context),
                widget.repository,
                widget.firebaseConfigured,
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }

  ListTile menuTile(
    IconData icon,
    String title,
    String subtitle, [
    VoidCallback? action,
  ]) {
    return ListTile(
      leading: Icon(icon, color: leaf),
      title: Text(title),
      subtitle: Text(subtitle),
      onTap: () {
        Navigator.pop(context);
        if (action != null) {
          action();
        } else {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(subtitle)));
        }
      },
    );
  }

  Future<void> launchExternal(Uri uri) async {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (launched || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Aplikasi yang diperlukan tidak tersedia.')),
    );
  }
}

/// Menampilkan gambar produk dari beberapa sumber:
/// - path aset (cth: `assets/products/...`) → [Image.asset]
/// - data URI hasil upload (cth: `data:image/jpeg;base64,...`) → [Image.memory]
/// - kosong / gagal dimuat → fallback kotas warna aksen + ikon.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.imagePath,
    required this.accent,
    this.fit = BoxFit.contain,
    this.iconSize = 40,
    this.placeholder,
  });

  final String imagePath;
  final int accent;
  final BoxFit fit;
  final double iconSize;
  final Widget? placeholder;

  @override
  Widget build(BuildContext context) {
    if (imagePath.isEmpty) return placeholder ?? _fallback();

    if (imagePath.startsWith('assets/')) {
      return Image.asset(
        imagePath,
        fit: fit,
        errorBuilder: (_, _, _) => placeholder ?? _fallback(),
      );
    }

    if (imagePath.startsWith('data:image/')) {
      final bytes = decodeDataUri(imagePath);
      if (bytes == null) return placeholder ?? _fallback();
      return Image.memory(
        bytes,
        fit: fit,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => placeholder ?? _fallback(),
      );
    }

    // Path tidak dikenali.
    return placeholder ?? _fallback();
  }

  Widget _fallback() {
    return ColoredBox(
      color: Color(accent),
      child: Icon(Icons.spa_outlined, size: iconSize, color: Colors.white),
    );
  }
}

/// Mendekode data URI `data:image/...;base64,XXXX` menjadi [Uint8List].
Uint8List? decodeDataUri(String uri) {
  final comma = uri.indexOf(',');
  if (comma < 0) return null;
  final b64 = uri.substring(comma + 1).replaceAll(RegExp(r'\s'), '');
  if (b64.isEmpty) return null;
  try {
    return base64Decode(b64);
  } catch (_) {
    return null;
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.quantity,
    required this.onTapImage,
    required this.onAdd,
    required this.onRemove,
    required this.onTapName,
  });

  final Product product;
  final int quantity;
  final VoidCallback onTapImage;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  final VoidCallback onTapName;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: ink.withOpacity(.07),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              GestureDetector(
                onTap: onTapImage,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(18),
                  ),
                  child: SizedBox(
                    height: 130,
                    width: double.infinity,
                    child: ColoredBox(
                      color: const Color(0xFFFDFCF8),
                      child: ProductImage(
                        imagePath: product.imagePath,
                        accent: product.accent,
                        fit: BoxFit.contain,
                        iconSize: 48,
                      ),
                    ),
                  ),
                ),
              ),
              if (quantity > 0)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: leaf,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Dipilih $quantity',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 12, 13, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.category,
                  style: const TextStyle(
                    color: leaf,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: onTapName,
                  child: Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  formatRupiah(product.price),
                  style: const TextStyle(
                    color: ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (quantity > 0) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _QuantityButton(icon: Icons.remove, onPressed: onRemove),
                      Expanded(
                        child: Center(
                          child: Text(
                            '$quantity terpilih',
                            style: const TextStyle(
                              color: ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      _QuantityButton(icon: Icons.add, onPressed: onAdd),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      height: 30,
      child: IconButton.filledTonal(
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        icon: Icon(icon, size: 16),
        color: leaf,
        tooltip: icon == Icons.add ? 'Tambah produk' : 'Kurangi produk',
      ),
    );
  }
}

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({
    super.key,
    required this.catalog,
    required this.historyService,
    required this.repository,
  });

  final CatalogViewModel catalog;
  final PurchaseHistoryService historyService;
  final AuthRepository repository;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  static const List<Map<String, String>> _couriers = [
    {'code': 'jne', 'label': 'JNE'},
    {'code': 'pos', 'label': 'POS Indonesia'},
    {'code': 'tiki', 'label': 'TIKI'},
    {'code': 'jnt', 'label': 'J&T Express'},
    {'code': 'sicepat', 'label': 'SiCepat'},
  ];

  static const List<Map<String, String>> _paymentChannels = [
    {
      'code': 'qris',
      'label': 'QRIS',
      'subtitle': 'Scan dari GoPay, ShopeePay, DANA, OVO, m-banking',
      'type': 'ewallet',
    },
    {
      'code': 'gopay',
      'label': 'GoPay',
      'subtitle': 'Bayar lewat aplikasi Gojek / QR GoPay',
      'type': 'ewallet',
    },
    {
      'code': 'shopeepay',
      'label': 'ShopeePay',
      'subtitle': 'Bayar lewat aplikasi Shopee',
      'type': 'ewallet',
    },
    {
      'code': 'bca',
      'label': 'BCA Virtual Account',
      'subtitle': 'Transfer otomatis via BCA',
      'type': 'bank',
    },
    {
      'code': 'bni',
      'label': 'BNI Virtual Account',
      'subtitle': 'Transfer otomatis via BNI',
      'type': 'bank',
    },
    {
      'code': 'bri',
      'label': 'BRI Virtual Account',
      'subtitle': 'Transfer otomatis via BRI',
      'type': 'bank',
    },
    {
      'code': 'mandiri',
      'label': 'Mandiri Bill',
      'subtitle': 'Transfer via Mandiri e-Channel / Livin',
      'type': 'bank',
    },
    {
      'code': 'permata',
      'label': 'Permata Virtual Account',
      'subtitle': 'Transfer otomatis via Permata',
      'type': 'bank',
    },
    {
      'code': 'cimb',
      'label': 'CIMB Niaga Virtual Account',
      'subtitle': 'Transfer otomatis via CIMB Niaga',
      'type': 'bank',
    },
    {
      'code': 'alfamart',
      'label': 'Alfamart',
      'subtitle': 'Bayar tunai di gerai Alfamart / Alfamidi',
      'type': 'store',
    },
    {
      'code': 'indomaret',
      'label': 'Indomaret',
      'subtitle': 'Bayar tunai di gerai Indomaret',
      'type': 'store',
    },
    {
      'code': 'manual_transfer',
      'label': 'Transfer Bank Manual',
      'subtitle': 'Transfer ke rekening toko & unggah bukti bayar',
      'type': 'manual',
    },
  ];

  final destinationQuery = TextEditingController();
  final RajaOngkirService _rajaOngkir = RajaOngkirService();
  late final MidtransService _midtrans = MidtransService(
    tokenProvider: () => widget.repository.token,
  );
  Timer? _searchDebounce;
  bool isCreatingMidtrans = false;

  String selectedCourier = 'jne';
  String selectedPaymentChannel = 'qris';

  List<RajaOngkirDestination> destinationResults = [];
  RajaOngkirDestination? selectedDestination;
  bool isSearchingDestination = false;

  List<RajaOngkirCostOption> shippingOptions = [];
  RajaOngkirCostOption? selectedShipping;
  bool isCheckingCost = false;
  String? shippingError;

  int get _estimatedWeightGrams {
    final totalQty = selectedItems(
      widget.catalog,
    ).values.fold<int>(0, (sum, qty) => sum + qty);
    return (totalQty * 250).clamp(250, 30000);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    destinationQuery.dispose();
    super.dispose();
  }

  void _onDestinationChanged(String value) {
    _searchDebounce?.cancel();
    final trimmed = value.trim();
    setState(() {
      selectedDestination = null;
      shippingOptions = [];
      selectedShipping = null;
      shippingError = null;
      if (trimmed.length < 3) {
        destinationResults = [];
        isSearchingDestination = false;
      }
    });
    if (trimmed.length < 3) return;
    _searchDebounce = Timer(
      const Duration(milliseconds: 600),
      _searchDestination,
    );
  }

  Future<void> _searchDestination() async {
    final query = destinationQuery.text.trim();
    if (query.length < 3) {
      setState(
        () => shippingError = 'Masukkan minimal 3 huruf kota/kecamatan.',
      );
      return;
    }

    setState(() {
      isSearchingDestination = true;
      shippingError = null;
      destinationResults = [];
      selectedDestination = null;
      shippingOptions = [];
      selectedShipping = null;
    });

    try {
      final results = await _rajaOngkir.searchDestinations(query);
      if (!mounted) return;
      setState(() {
        destinationResults = results;
        if (results.isEmpty) {
          shippingError = 'Tujuan "$query" tidak ditemukan.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        shippingError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => isSearchingDestination = false);
    }
  }

  Future<void> _checkShippingCost() async {
    final destination = selectedDestination;
    if (destination == null) {
      setState(() => shippingError = 'Pilih lokasi tujuan terlebih dahulu.');
      return;
    }

    setState(() {
      isCheckingCost = true;
      shippingError = null;
      shippingOptions = [];
      selectedShipping = null;
    });

    try {
      final options = await _rajaOngkir.calculateCost(
        destinationId: destination.id,
        weightGrams: _estimatedWeightGrams,
        courier: selectedCourier,
      );
      if (!mounted) return;
      final sorted = [...options]..sort((a, b) => a.cost.compareTo(b.cost));
      setState(() {
        shippingOptions = sorted;
        if (sorted.isNotEmpty) {
          selectedShipping = sorted.first;
        } else {
          shippingError = 'Layanan ongkir tidak tersedia untuk kurir ini.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        shippingError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => isCheckingCost = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtotal = widget.catalog.total;
    final shippingCost = selectedShipping?.cost ?? 0;
    final total = subtotal + shippingCost;
    final canConfirm = selectedShipping != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pembayaran'),
        backgroundColor: cream,
        surfaceTintColor: cream,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Ringkasan pembelian',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Produk yang dipilih',
            style: TextStyle(
              color: ink,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          ...selectedItems(widget.catalog).entries.map(
            (entry) => _PaymentItem(product: entry.key, quantity: entry.value),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ink.withValues(alpha: 0.08)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Pengiriman',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                        color: ink,
                      ),
                    ),
                    Text(
                      'RajaOngkir',
                      style: TextStyle(
                        color: ink.withValues(alpha: 0.72),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Dari Kadipiro, Banjarsari, Surakarta · Berat ${_estimatedWeightGrams}g',
                  style: TextStyle(
                    color: ink.withValues(alpha: 0.78),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: destinationQuery,
                  textInputAction: TextInputAction.search,
                  onChanged: _onDestinationChanged,
                  onSubmitted: (_) {
                    _searchDebounce?.cancel();
                    _searchDestination();
                  },
                  decoration: InputDecoration(
                    labelText: 'Kota atau kecamatan tujuan',
                    hintText: 'Ketik minimal 3 huruf, mis. Semarang',
                    fillColor: cream,
                    prefixIcon: Icon(
                      Icons.location_on_outlined,
                      color: ink.withValues(alpha: 0.72),
                    ),
                    suffixIcon: isSearchingDestination
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: leaf,
                              ),
                            ),
                          )
                        : (destinationQuery.text.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Hapus',
                                  icon: Icon(
                                    Icons.close,
                                    size: 18,
                                    color: ink.withValues(alpha: 0.72),
                                  ),
                                  onPressed: () {
                                    _searchDebounce?.cancel();
                                    destinationQuery.clear();
                                    setState(() {
                                      destinationResults = [];
                                      selectedDestination = null;
                                      shippingOptions = [];
                                      selectedShipping = null;
                                      shippingError = null;
                                    });
                                  },
                                )
                              : null),
                    labelStyle: TextStyle(color: ink.withValues(alpha: 0.78)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: ink.withValues(alpha: 0.16),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: leaf, width: 1.5),
                    ),
                  ),
                ),
                if (destinationResults.isNotEmpty &&
                    selectedDestination == null) ...[
                  const SizedBox(height: 8),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 220),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: ink.withValues(alpha: 0.14)),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemCount: destinationResults.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        color: ink.withValues(alpha: 0.08),
                      ),
                      itemBuilder: (context, index) {
                        final dest = destinationResults[index];
                        return InkWell(
                          onTap: () {
                            _searchDebounce?.cancel();
                            destinationQuery.text = dest.label;
                            FocusScope.of(context).unfocus();
                            setState(() {
                              selectedDestination = dest;
                              destinationResults = [];
                              shippingOptions = [];
                              selectedShipping = null;
                            });
                            _checkShippingCost();
                          },
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            alignment: Alignment.centerLeft,
                            child: Text(
                              dest.label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, color: ink),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedCourier,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Kurir',
                    fillColor: cream,
                    labelStyle: TextStyle(color: ink.withValues(alpha: 0.78)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: ink.withValues(alpha: 0.16),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: leaf, width: 1.5),
                    ),
                  ),
                  items: _couriers
                      .map(
                        (c) => DropdownMenuItem(
                          value: c['code'],
                          child: Text(c['label']!),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      selectedCourier = value;
                      shippingOptions = [];
                      selectedShipping = null;
                    });
                    if (selectedDestination != null) _checkShippingCost();
                  },
                ),
                if (isCheckingCost) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: leaf,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Menghitung ongkos kirim...',
                        style: TextStyle(
                          color: ink.withValues(alpha: 0.78),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
                if (shippingError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    shippingError!,
                    style: const TextStyle(
                      color: Color(0xFFB3261E),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (shippingOptions.isNotEmpty && selectedShipping != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Layanan ongkir',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ink.withValues(alpha: 0.85),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Builder(
                    builder: (context) {
                      final active = selectedShipping!;
                      final subtitleParts = [
                        active.formattedEtd,
                        if (active.cleanDescription != null)
                          active.cleanDescription!,
                      ];
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: shippingOptions.length > 1
                            ? _showShippingOptionSheet
                            : null,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 56),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F7F3),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: leaf, width: 1.5),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.local_shipping_outlined,
                                color: leaf,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${active.cleanServiceName} · ${formatRupiah(active.cost)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: ink,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      subtitleParts.join(' · '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: ink.withValues(alpha: 0.78),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (shippingOptions.length > 1) ...[
                                const SizedBox(width: 8),
                                const Text(
                                  'Ubah',
                                  style: TextStyle(
                                    color: leaf,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const Icon(
                                  Icons.chevron_right,
                                  color: leaf,
                                  size: 18,
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                summaryRow('Subtotal produk', formatRupiah(subtotal)),
                const SizedBox(height: 8),
                summaryRow('Ongkos kirim', formatRupiah(shippingCost)),
                const Divider(height: 24),
                summaryRow('Total pembayaran', formatRupiah(total)),
                const Divider(height: 24),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Metode pembayaran',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ink,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Builder(
                  builder: (context) {
                    final selected = _paymentChannels.firstWhere(
                      (c) => c['code'] == selectedPaymentChannel,
                    );
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _showPaymentMethodSheet,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 56),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: cream,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: ink.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _channelIcon(selected['type']!),
                              color: leaf,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    selected['label']!,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    selected['subtitle']!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: ink.withValues(alpha: 0.78),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Ubah',
                              style: TextStyle(
                                color: leaf,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.chevron_right,
                              color: leaf,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: (canConfirm && !isCreatingMidtrans)
                ? (selectedPaymentChannel == 'manual_transfer'
                      ? _startManualTransferPayment
                      : _startMidtransPayment)
                : null,
            child: isCreatingMidtrans
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Bayar sekarang'),
          ),
        ],
      ),
    );
  }

  Future<void> _showShippingOptionSheet() async {
    final picked = await showModalBottomSheet<RajaOngkirCostOption>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.72;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              const Text(
                'Pilih layanan ongkir',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 14),
              ...shippingOptions.map((option) {
                final isSelected = selectedShipping == option;
                final subtitleParts = [
                  option.formattedEtd,
                  if (option.cleanDescription != null) option.cleanDescription!,
                ];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.pop(sheetContext, option),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 56),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFFF2F7F3)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? leaf
                              : ink.withValues(alpha: 0.14),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSelected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: isSelected
                                ? leaf
                                : ink.withValues(alpha: 0.7),
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  option.cleanServiceName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: ink,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  subtitleParts.join(' · '),
                                  style: TextStyle(
                                    color: ink.withValues(alpha: 0.78),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            formatRupiah(option.cost),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: isSelected ? leaf : ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => selectedShipping = picked);
    }
  }

  IconData _channelIcon(String type) {
    return switch (type) {
      'ewallet' => Icons.qr_code_2,
      'store' => Icons.storefront_outlined,
      'manual' => Icons.upload_file_outlined,
      _ => Icons.account_balance_outlined,
    };
  }

  Future<void> _showPaymentMethodSheet() async {
    const groups = [
      ('ewallet', 'E-Wallet & QRIS'),
      ('bank', 'Virtual Account / Bank (Otomatis)'),
      ('store', 'Minimarket'),
      ('manual', 'Transfer Manual (Verifikasi Admin)'),
    ];

    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.78;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              const Text(
                'Pilih metode pembayaran',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 16),
              for (final (type, title) in groups) ...[
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ink.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: 8),
                ..._paymentChannels.where((c) => c['type'] == type).map((ch) {
                  final code = ch['code']!;
                  final isSelected = selectedPaymentChannel == code;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.pop(sheetContext, code),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 54),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFFF2F7F3)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? leaf
                                : ink.withValues(alpha: 0.14),
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color: isSelected
                                  ? leaf
                                  : ink.withValues(alpha: 0.7),
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ch['label']!,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    ch['subtitle']!,
                                    style: TextStyle(
                                      color: ink.withValues(alpha: 0.78),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              _channelIcon(type),
                              color: isSelected
                                  ? leaf
                                  : ink.withValues(alpha: 0.7),
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 10),
              ],
            ],
          ),
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => selectedPaymentChannel = picked);
    }
  }

  Future<void> _startManualTransferPayment() async {
    setState(() => isCreatingMidtrans = true);
    try {
      final orderId = 'RR-${DateTime.now().millisecondsSinceEpoch}';
      final purchased = selectedItems(widget.catalog);
      final items = <Map<String, dynamic>>[
        for (final entry in purchased.entries)
          {'id': entry.key.id, 'quantity': entry.value},
      ];

      final res = await widget.historyService.createManualOrder(
        orderId: orderId,
        items: items,
        shippingCost: selectedShipping?.cost ?? 0,
        destinationId: selectedDestination?.id ?? 0,
        courier: selectedShipping?.code ?? '',
        shippingService: selectedShipping?.service ?? '',
        shippingDestination: selectedDestination?.label ?? '',
      );
      final saleId = res['sale_id'] is int
          ? res['sale_id'] as int
          : int.tryParse(res['sale_id']?.toString() ?? '') ?? 0;
      final total = res['total'] is int
          ? res['total'] as int
          : int.tryParse(res['total']?.toString() ?? '') ?? 0;

      if (!mounted) return;
      widget.catalog.clear();
      await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => ManualTransferScreen(
            orderId: orderId,
            saleId: saleId,
            totalAmount: total,
            formatRupiah: formatRupiah,
            historyService: widget.historyService,
          ),
        ),
      );
      if (mounted) {
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => isCreatingMidtrans = false);
    }
  }

  Future<void> _startMidtransPayment() async {
    setState(() => isCreatingMidtrans = true);
    try {
      final orderId = 'RR-${DateTime.now().millisecondsSinceEpoch}';
      final purchased = selectedItems(widget.catalog);
      final items = <Map<String, dynamic>>[
        for (final entry in purchased.entries)
          {'id': entry.key.id, 'quantity': entry.value},
      ];

      final charge = await _midtrans.charge(
        orderId: orderId,
        channel: selectedPaymentChannel,
        items: items,
        destinationId: selectedDestination!.id,
        courier: selectedCourier,
        shippingService: selectedShipping!.service,
        destination: selectedDestination!.label,
      );

      final channelLabel = _paymentChannels.firstWhere(
        (c) => c['code'] == selectedPaymentChannel,
      )['label']!;

      if (!mounted) return;
      final paid = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => MidtransCorePaymentScreen(
            charge: charge,
            channelLabel: channelLabel,
            midtrans: _midtrans,
            formatRupiah: formatRupiah,
            historyService: widget.historyService,
          ),
        ),
      );
      if (paid == true && mounted) {
        await confirmPayment(charge);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => isCreatingMidtrans = false);
    }
  }

  Future<void> confirmPayment(MidtransChargeResponse charge) async {
    final purchasedQuantities = selectedItems(widget.catalog);

    final purchase = Purchase(
      id: charge.orderId,
      saleId: charge.saleId,
      createdAt: DateTime.now(),
      items: purchasedQuantities,
      total: charge.grossAmount,
      paid: charge.grossAmount,
      change: 0,
      shippingCost: charge.shippingCost,
      shippingService: selectedShipping?.displayLabel,
      shippingDestination: selectedDestination?.label,
      paymentStatus: 'settlement',
    );
    if (!mounted) return;
    widget.catalog.clear();
    showDialog(
      context: context,
      builder: (_) => PaymentReceipt(
        purchase: purchase,
        onDone: () => Navigator.popUntil(context, (route) => route.isFirst),
      ),
    );
  }

  Widget summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: ink.withOpacity(.75)),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: const TextStyle(
            color: ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

Map<Product, int> selectedItems(CatalogViewModel catalog) => {
  for (final product in catalog.products)
    if (catalog.quantityOf(product) > 0) product: catalog.quantityOf(product),
};

class PurchaseHistoryScreen extends StatefulWidget {
  const PurchaseHistoryScreen({super.key, required this.service});

  final PurchaseHistoryService service;

  @override
  State<PurchaseHistoryScreen> createState() => _PurchaseHistoryScreenState();
}

class _PurchaseHistoryScreenState extends State<PurchaseHistoryScreen> {
  late Future<List<Purchase>> _history = widget.service.load();

  Future<void> _reload() async {
    setState(() => _history = widget.service.load());
    await _history;
  }

  Future<void> _uploadProof(Purchase purchase) async {
    final selected = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
      withData: true,
    );
    if (selected == null || selected.files.isEmpty) return;
    final file = selected.files.single;
    if (file.bytes == null || file.bytes!.isEmpty || purchase.saleId == null) {
      _showMessage('File tidak dapat dibaca untuk transaksi ini.');
      return;
    }
    try {
      await widget.service.uploadProof(
        saleId: purchase.saleId!,
        fileName: file.name,
        bytes: file.bytes!,
      );
      if (!mounted) return;
      await _reload();
      _showMessage('Bukti pembayaran terkirim untuk diperiksa admin.');
    } catch (error) {
      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat pembelian'),
        backgroundColor: cream,
        surfaceTintColor: cream,
        actions: [
          IconButton(
            tooltip: 'Muat ulang riwayat',
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<Purchase>>(
        future: _history,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Riwayat pembelian tidak dapat dimuat.'),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            );
          }
          final purchases = snapshot.data ?? [];
          if (purchases.isEmpty) {
            return const Center(child: Text('Belum ada transaksi pembelian.'));
          }
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: purchases.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final purchase = purchases[index];
                return ListTile(
                  tileColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(
                    '${purchase.items.length} jenis produk',
                    style: const TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${formatPurchaseDate(purchase.createdAt)}\n'
                    '${formatRupiah(purchase.total)} · '
                    '${_paymentStatusLabel(purchase.paymentStatus)}'
                    '${purchase.hasProof ? ' · Bukti terkirim' : ''}',
                  ),
                  isThreeLine: true,
                  trailing:
                      purchase.paymentStatus == 'pending' ||
                          purchase.paymentStatus == 'proof_rejected'
                      ? IconButton(
                          tooltip: purchase.hasProof
                              ? purchase.paymentStatus == 'proof_rejected'
                                    ? 'Unggah ulang bukti pembayaran'
                                    : 'Bukti menunggu pemeriksaan'
                              : 'Unggah bukti pembayaran',
                          onPressed:
                              purchase.hasProof &&
                                  purchase.paymentStatus != 'proof_rejected'
                              ? null
                              : () => _uploadProof(purchase),
                          icon: Icon(
                            purchase.hasProof
                                ? Icons.hourglass_top
                                : Icons.upload_file_outlined,
                            color: leaf,
                          ),
                        )
                      : const Icon(Icons.chevron_right, color: leaf),
                  onTap:
                      purchase.paymentStatus == 'pending' ||
                          purchase.paymentStatus == 'proof_rejected'
                      ? () => showDialog<void>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Pembayaran menunggu'),
                            content: Text(
                              purchase.paymentStatus == 'proof_rejected'
                                  ? 'Bukti sebelumnya ditolak. Unggah bukti pembayaran yang benar.'
                                  : purchase.hasProof
                                  ? 'Bukti pembayaran sudah dikirim dan sedang menunggu pemeriksaan admin.'
                                  : 'Transaksi ini belum lunas. Unggah bukti pembayaran setelah melakukan transfer.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Tutup'),
                              ),
                            ],
                          ),
                        )
                      : () => showDialog(
                          context: context,
                          builder: (_) => PaymentReceipt(
                            purchase: purchase,
                            onDone: () => Navigator.pop(context),
                          ),
                        ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

String _paymentStatusLabel(String status) => switch (status) {
  'settlement' || 'capture' || 'manual_paid' => 'Lunas',
  'pending' => 'Menunggu pembayaran',
  'proof_rejected' => 'Bukti ditolak',
  _ => status,
};

String formatPurchaseDate(DateTime date) {
  final localDate = date.toLocal();
  return '${localDate.day.toString().padLeft(2, '0')}/'
      '${localDate.month.toString().padLeft(2, '0')}/'
      '${localDate.year} ${localDate.hour.toString().padLeft(2, '0')}:'
      '${localDate.minute.toString().padLeft(2, '0')}';
}

class _PaymentItem extends StatelessWidget {
  const _PaymentItem({required this.product, required this.quantity});

  final Product product;
  final int quantity;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 48,
          height: 48,
          color: Color(product.accent).withValues(alpha: 0.16),
          child: ProductImage(
            imagePath: product.imagePath,
            accent: product.accent,
            fit: BoxFit.cover,
            iconSize: 22,
          ),
        ),
      ),
      title: Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text('$quantity x ${formatRupiah(product.price)}'),
      trailing: Text(
        formatRupiah(product.price * quantity),
        style: const TextStyle(fontWeight: FontWeight.w700, color: ink),
      ),
    );
  }
}

class PaymentReceipt extends StatelessWidget {
  const PaymentReceipt({
    super.key,
    required this.purchase,
    required this.onDone,
  });

  final Purchase purchase;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.receipt_long_outlined, color: leaf, size: 34),
              const SizedBox(height: 8),
              const Text(
                'RUPA REMPAH MANISHA SOLO',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Struk pembayaran',
                textAlign: TextAlign.center,
                style: TextStyle(color: ink.withOpacity(.75), fontSize: 12),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Divider(height: 1),
              ),
              ...purchase.items.entries.map(
                (entry) =>
                    _ReceiptItem(product: entry.key, quantity: entry.value),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1),
              ),
              if (purchase.shippingCost > 0) ...[
                _ReceiptTotal(
                  label: 'Subtotal',
                  value: formatRupiah(purchase.subtotal),
                ),
                _ReceiptTotal(
                  label: 'Ongkir (${purchase.shippingService ?? '-'})',
                  value: formatRupiah(purchase.shippingCost),
                ),
              ],
              _ReceiptTotal(
                label: 'Total',
                value: formatRupiah(purchase.total),
              ),
              _ReceiptTotal(
                label: 'Pembayaran',
                value: formatRupiah(purchase.paid),
              ),
              _ReceiptTotal(
                label: 'Kembalian',
                value: formatRupiah(purchase.change),
              ),
              const SizedBox(height: 18),
              Text(
                'Terima kasih sudah berbelanja bersama kami.',
                textAlign: TextAlign.center,
                style: TextStyle(color: ink.withOpacity(.75), fontSize: 12),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => printReceipt(purchase),
                icon: const Icon(Icons.print_outlined),
                label: const Text('Cetak struk'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: onDone,
                style: OutlinedButton.styleFrom(
                  foregroundColor: leaf,
                  side: const BorderSide(color: leaf),
                ),
                child: const Text('Selesai'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> printReceipt(Purchase purchase) async {
    final document = pw.Document();
    final receiptFormat = PdfPageFormat(
      80 * PdfPageFormat.mm,
      (76 + purchase.items.length * 10) * PdfPageFormat.mm,
      marginTop: 4 * PdfPageFormat.mm,
      marginBottom: 4 * PdfPageFormat.mm,
      marginLeft: 4 * PdfPageFormat.mm,
      marginRight: 4 * PdfPageFormat.mm,
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: receiptFormat,
        build: (_) => [
          pw.Center(
            child: pw.Text(
              'Rupa Rempah Manisha Solo',
              style: pw.TextStyle(font: pw.Font.courierBold(), fontSize: 12),
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Center(
            child: pw.Text(
              'Struk pembayaran',
              style: pw.TextStyle(font: pw.Font.courier(), fontSize: 10),
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            'No: ${purchase.id}',
            style: pw.TextStyle(font: pw.Font.courier(), fontSize: 10),
          ),
          pw.Text(
            'Tanggal: ${formatPurchaseDate(purchase.createdAt)}',
            style: pw.TextStyle(font: pw.Font.courier(), fontSize: 10),
          ),
          pw.Divider(thickness: .6),
          for (final entry in purchase.items.entries)
            _printReceiptItem(entry.key, entry.value),
          pw.Divider(thickness: .6),
          if (purchase.shippingCost > 0) ...[
            _printReceiptTotal('Subtotal', purchase.subtotal),
            _printReceiptTotal(
              'Ongkir (${purchase.shippingService ?? '-'})',
              purchase.shippingCost,
            ),
          ],
          _printReceiptTotal('Total', purchase.total),
          _printReceiptTotal('Pembayaran', purchase.paid),
          _printReceiptTotal('Kembalian', purchase.change),
          pw.SizedBox(height: 8),
          pw.Center(
            child: pw.Text(
              'Terima kasih sudah berbelanja',
              style: pw.TextStyle(font: pw.Font.courier(), fontSize: 10),
            ),
          ),
        ],
      ),
    );
    await Printing.layoutPdf(
      format: receiptFormat,
      dynamicLayout: false,
      forceCustomPrintPaper: true,
      onLayout: (_) => document.save(),
      name: 'struk-rupa-rempah-${purchase.id}',
    );
  }

  pw.Widget _printReceiptItem(Product product, int quantity) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Text(
              '${product.name} x$quantity',
              style: pw.TextStyle(font: pw.Font.courier(), fontSize: 10),
            ),
          ),
          pw.SizedBox(width: 4),
          pw.Text(
            formatRupiah(product.price * quantity),
            style: pw.TextStyle(font: pw.Font.courier(), fontSize: 10),
          ),
        ],
      ),
    );
  }

  pw.Widget _printReceiptTotal(String label, int value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(font: pw.Font.courier(), fontSize: 10),
          ),
          pw.Text(
            formatRupiah(value),
            style: pw.TextStyle(font: pw.Font.courierBold(), fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _ReceiptItem extends StatelessWidget {
  const _ReceiptItem({required this.product, required this.quantity});

  final Product product;
  final int quantity;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              '${product.name} x$quantity',
              style: const TextStyle(color: ink, fontSize: 13),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            formatRupiah(product.price * quantity),
            style: const TextStyle(
              color: ink,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptTotal extends StatelessWidget {
  const _ReceiptTotal({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: ink, fontSize: 13)),
          Text(
            value,
            style: const TextStyle(
              color: ink,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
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
            style: TextStyle(color: ink.withOpacity(.75), height: 1.5),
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

// ── Admin Product Screen ───────────────────────────────────────────────────

class AdminProductScreen extends StatefulWidget {
  const AdminProductScreen({super.key, this.onProductsChanged});

  final VoidCallback? onProductsChanged;

  @override
  State<AdminProductScreen> createState() => _AdminProductScreenState();
}

class _AdminProductScreenState extends State<AdminProductScreen> {
  final _productRepository = ProductRepository();
  List<Product> _products = [];
  bool _loading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final products = await _productRepository.getProducts();
      if (mounted) setState(() => _products = products);
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              _errorMessage = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _notifyProductsChanged() => widget.onProductsChanged?.call();

  Future<void> _delete(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus produk?'),
        content: Text('${product.name} akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: errorInk),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _productRepository.deleteProduct(product.id!);
      _notifyProductsChanged();
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    }
  }

  void _openForm({Product? product}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductFormScreen(
          product: product,
          onSaved: _notifyProductsChanged,
        ),
      ),
    );
    if (saved == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Produk'),
        backgroundColor: cream,
        surfaceTintColor: cream,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: ink),
            tooltip: 'Tambah produk',
            onPressed: () => _openForm(),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Produk tidak dapat dimuat: $_errorMessage',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            )
          : _products.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.inventory_2_outlined, size: 64, color: leaf),
                  const SizedBox(height: 12),
                  const Text('Belum ada produk.'),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _openForm(),
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah produk'),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: _products.length,
              separatorBuilder: (_, _idx) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final p = _products[index];
                return ListTile(
                  tileColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 54,
                      height: 54,
                      child: ProductImage(
                        imagePath: p.imagePath,
                        accent: p.accent,
                        fit: BoxFit.cover,
                        iconSize: 26,
                      ),
                    ),
                  ),
                  title: Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                  subtitle: Text(
                    '${p.category} · ${formatRupiah(p.price)}',
                    style: TextStyle(color: ink.withOpacity(.75)),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, color: leaf),
                        tooltip: 'Edit',
                        onPressed: () => _openForm(product: p),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: errorInk),
                        tooltip: 'Hapus',
                        onPressed: () => _delete(p),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

// ── Product Form Screen ────────────────────────────────────────────────────

class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product, required this.onSaved});

  final Product? product;
  final VoidCallback onSaved;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _productRepository = ProductRepository();

  late final TextEditingController _name;
  late final TextEditingController _category;
  late final TextEditingController _description;
  late final TextEditingController _price;

  /// Data URI gambar hasil upload ("data:image/jpeg;base64,...").
  /// Null berarti belum ada gambar baru yang dipilih.
  String? _imageData;

  /// Path gambar yang sudah tersimpan (aset atau data URI) saat mode edit.
  late final String _existingImagePath;

  bool _saving = false;
  String? _imageError;
  String? _saveError;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name = TextEditingController(text: p?.name ?? '');
    _category = TextEditingController(text: p?.category ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _price = TextEditingController(text: p != null ? p.price.toString() : '');
    _existingImagePath = p?.imagePath ?? '';
    // Saat edit, jika gambar lama hasil upload (data URI), tampilkan langsung.
    if (_existingImagePath.startsWith('data:image/')) {
      _imageData = _existingImagePath;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _description.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final imagePath = _resolveImagePath();
    if (imagePath == null) {
      setState(() {
        _imageError = 'Gambar produk wajib diunggah.';
        _saving = false;
      });
      return;
    }

    setState(() {
      _saving = true;
      _imageError = null;
      _saveError = null;
    });

    try {
      final product = Product(
        id: widget.product?.id,
        name: _name.text.trim(),
        category: _category.text.trim(),
        description: _description.text.trim(),
        price: int.parse(_price.text.trim()),
        imagePath: imagePath,
        accent: widget.product?.accent ?? 0xFF3D6B4A,
      );

      if (_isEditing) {
        await _productRepository.updateProduct(product);
      } else {
        await _productRepository.addProduct(product);
      }

      widget.onSaved();
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveError = error.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  /// Menentukan path gambar yang akan disimpan:
  /// - ada upload baru → gunakan data URI baru,
  /// - sedang edit tanpa upload baru → pertahankan gambar lama,
  /// - produk baru tanpa gambar → null (validasi gagal).
  String? _resolveImagePath() {
    if (_imageData != null && _imageData!.isNotEmpty) return _imageData;
    if (_isEditing && _existingImagePath.isNotEmpty) return _existingImagePath;
    return null;
  }

  bool get _hasImage =>
      (_imageData != null && _imageData!.isNotEmpty) ||
      (_isEditing && _existingImagePath.isNotEmpty);

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    final bytes = result.files.single.bytes;
    if (bytes == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal membaca berkas gambar.')),
      );
      return;
    }

    final dataUri = _encodeImageToDataUri(bytes);
    if (dataUri == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Format gambar tidak didukung.')),
      );
      return;
    }

    setState(() {
      _imageData = dataUri;
      _imageError = null;
    });
  }

  void _clearImage() {
    // Menghapus hanya membuang pilihan baru; saat edit tetap memakai gambar lama.
    setState(() => _imageData = null);
  }

  /// Mengecilkan & mengompres gambar, lalu mengembalikannya sebagai data URI
  /// agar ukurannya kecil untuk disimpan di database.
  String? _encodeImageToDataUri(Uint8List raw) {
    final decoded = img.decodeImage(raw);
    if (decoded == null) return null;

    const maxSide = 600;
    img.Image resized = decoded;
    if (decoded.width > maxSide || decoded.height > maxSide) {
      final landscape = decoded.width >= decoded.height;
      resized = img.copyResize(
        decoded,
        width: landscape ? maxSide : null,
        height: landscape ? null : maxSide,
      );
    }

    final jpg = img.encodeJpg(resized, quality: 82);
    return 'data:image/jpeg;base64,${base64Encode(Uint8List.fromList(jpg))}';
  }

  Widget _buildImagePreview() {
    final current = (_imageData != null && _imageData!.isNotEmpty)
        ? _imageData
        : (_isEditing ? _existingImagePath : '');
    if (current != null && current.isNotEmpty) {
      return ProductImage(
        imagePath: current,
        accent: widget.product?.accent ?? 0xFF3D6B4A,
        fit: BoxFit.contain,
        iconSize: 48,
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_photo_alternate_outlined,
          size: 40,
          color: ink.withOpacity(.75),
        ),
        const SizedBox(height: 8),
        Text(
          'Pilih gambar produk',
          style: TextStyle(color: ink.withOpacity(.75)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Produk' : 'Tambah Produk'),
        backgroundColor: cream,
        surfaceTintColor: cream,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _field(
                controller: _name,
                label: 'Nama produk',
                hint: 'cth: Sabun Cair Herbal',
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 16),
              _field(
                controller: _category,
                label: 'Kategori',
                hint: 'cth: Perawatan tubuh',
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 16),
              _field(
                controller: _description,
                label: 'Deskripsi',
                hint: 'Jelaskan produk secara singkat',
                maxLines: 3,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 16),
              _field(
                controller: _price,
                label: 'Harga (Rp)',
                hint: 'cth: 25000',
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Wajib diisi';
                  if (int.tryParse(v.trim()) == null) {
                    return 'Masukkan angka';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // Unggah gambar dari lokal alih-alih mengetik path.
              const Text(
                'Gambar produk',
                style: TextStyle(fontWeight: FontWeight.w600, color: ink),
              ),
              const SizedBox(height: 8),
              Semantics(
                button: true,
                label: 'Pilih gambar produk',
                child: InkWell(
                  onTap: _saving ? null : _pickImage,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    height: 180,
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: leaf, width: 1.5),
                    ),
                    child: _buildImagePreview(),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _pickImage,
                    icon: const Icon(Icons.upload_outlined),
                    label: Text(_hasImage ? 'Ganti gambar' : 'Pilih gambar'),
                  ),
                  if (_imageData != null && _imageData!.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _saving ? null : _clearImage,
                      style: TextButton.styleFrom(foregroundColor: errorInk),
                      child: const Text('Hapus'),
                    ),
                  ],
                ],
              ),
              if (_imageError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _imageError!,
                    style: const TextStyle(color: errorInk),
                  ),
                ),
              if (_saveError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _saveError!,
                    style: const TextStyle(color: errorInk),
                  ),
                ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(backgroundColor: leaf),
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_isEditing ? 'Simpan perubahan' : 'Tambah produk'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600, color: ink),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }
}
