part of '../../../main.dart';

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
                        style: TextStyle(color: ink.withValues(alpha: .75)),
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
                                  color: ink.withValues(alpha: .75),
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

