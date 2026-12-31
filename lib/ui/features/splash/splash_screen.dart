part of '../../../main.dart';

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
                style: TextStyle(color: ink.withValues(alpha: .75)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

