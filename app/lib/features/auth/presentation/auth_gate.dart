import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app.dart';
import '../../../app/theme/app_theme.dart';
import '../../accounts/presentation/providers/account_providers.dart';
import '../../demo/demo_session.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final auth = FirebaseAuth.instance;
  late final changes = auth.userChanges();
  bool demo = false;
  int demoVersion = 0;

  void openDemo() => setState(() => demo = true);
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: changes,
    builder: (context, snapshot) {
      if (demo) {
        return DemoSession(
          key: ValueKey(demoVersion),
          onExit: () => setState(() => demo = false),
          onReset: () => setState(() => demoVersion++),
        );
      }
      if (snapshot.hasError) {
        return _shell(
          const Scaffold(
            body: Center(
              child: Text(
                'A munkamenet nem tölthető be. Indítsd újra az alkalmazást.',
              ),
            ),
          ),
        );
      }
      if (snapshot.connectionState == ConnectionState.waiting) {
        return _shell(
          const Scaffold(body: Center(child: CircularProgressIndicator())),
        );
      }
      final user = snapshot.data;
      if (user == null) {
        return _shell(AuthForm(auth: auth, onDemo: openDemo));
      }
      if (!user.emailVerified) {
        return _shell(
          VerifyEmail(key: ValueKey(user.uid), auth: auth, user: user),
        );
      }
      return ProviderScope(
        key: ValueKey(user.uid),
        overrides: [
          sessionUidProvider.overrideWithValue(user.uid),
          openDemoProvider.overrideWithValue(openDemo),
          sessionSignOutProvider.overrideWithValue(auth.signOut),
        ],
        child: const BudgietApp(),
      );
    },
  );
  Widget _shell(Widget child) => MaterialApp(
    title: 'Budgiet',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    home: child,
  );
}

String authError(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-email':
        return 'Érvénytelen e-mail-cím.';
      case 'weak-password':
        return 'A jelszó túl gyenge.';
      case 'email-already-in-use':
        return 'Ezzel az e-mail-címmel már létezik fiók.';
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Hibás e-mail-cím vagy jelszó.';
      case 'network-request-failed':
        return 'Nincs internetkapcsolat. Próbáld újra.';
      case 'too-many-requests':
        return 'Túl sok próbálkozás. Próbáld később.';
      case 'user-disabled':
        return 'A fiók le van tiltva.';
    }
  }
  return 'A művelet sikertelen. Próbáld újra.';
}

class AuthForm extends StatefulWidget {
  const AuthForm({super.key, required this.auth, this.onDemo});
  final VoidCallback? onDemo;
  final FirebaseAuth auth;
  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final email = TextEditingController();
  bool showPassword = false;
  final password = TextEditingController();
  bool register = false, busy = false;
  String? message;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit({bool reset = false}) async {
    if (busy) return;
    final address = email.text.trim();
    final secret = password.text;
    if (address.isEmpty ||
        (!reset && (secret.isEmpty || (register && secret.length < 6)))) {
      setState(() {
        message = 'Add meg az e-mail-címed és a megfelelő jelszót (regisztrációnál legalább 6 karakter).';
      });
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    try {
      if (reset) {
        await widget.auth.sendPasswordResetEmail(email: address);
        if (mounted) {
          setState(() {
            message = 'Ha a fiók létezik, hamarosan megérkezik a visszaállító e-mail.';
          });
        }
      } else if (register) {
        final result = await widget.auth.createUserWithEmailAndPassword(
          email: address,
          password: secret,
        );
        await result.user?.sendEmailVerification();
      } else {
        await widget.auth.signInWithEmailAndPassword(
          email: address,
          password: secret,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          message =
              reset && e is FirebaseAuthException && e.code == 'user-not-found'
              ? 'Ha a fiók létezik, hamarosan megérkezik a visszaállító e-mail.'
              : authError(e);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 24),
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(
                'assets/brand/welcome.png',
                width: 100,
                height: 100,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Budgiet',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: AppTheme.forest,
            ),
          ),
          const Text('Minden apró lépés számít.', textAlign: TextAlign.center),
          const SizedBox(height: 32),
          Text(
            register ? 'Regisztráció' : 'Bejelentkezés',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: email,
            enabled: !busy,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'E-mail-cím'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: password,
            enabled: !busy,
            obscureText: !showPassword,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: 'Jelszó',
              suffixIcon: IconButton(
                tooltip: showPassword
                    ? 'Jelszó elrejtése'
                    : 'Jelszó megjelenítése',
                icon: Icon(
                  showPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: busy
                    ? null
                    : () => setState(() => showPassword = !showPassword),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (message != null) Text(message!),
          if (busy) const LinearProgressIndicator(),
          FilledButton(
            onPressed: busy ? null : () => submit(),
            child: Text(register ? 'Fiók létrehozása' : 'Bejelentkezés'),
          ),
          TextButton(
            onPressed: busy
                ? null
                : () => setState(() {
                    register = !register;
                    message = null;
                    password.clear();
                  }),
            child: Text(register ? 'Már van fiókom' : 'Új fiók létrehozása'),
          ),
          if (!register)
            TextButton(
              onPressed: busy ? null : () => submit(reset: true),
              child: const Text('Elfelejtett jelszó'),
            ),
          if (widget.onDemo != null)
            OutlinedButton(
              onPressed: busy ? null : widget.onDemo,
              child: const Text('Kipróbálás mintaadatokkal'),
            ),
        ],
      ),
    ),
  );
}

class VerifyEmail extends StatefulWidget {
  const VerifyEmail({super.key, required this.auth, required this.user});
  final FirebaseAuth auth;
  final User user;
  @override
  State<VerifyEmail> createState() => _VerifyEmailState();
}

class _VerifyEmailState extends State<VerifyEmail> {
  bool busy = false;
  String? message;
  Future<void> perform(Future<void> Function() action, String success) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await action();
      if (mounted) {
        setState(() {
          message = success;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          message = authError(e);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('E-mail megerősítése')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Erősítsd meg az e-mail-címed: ${widget.user.email ?? ''}. Nyisd meg a levélben található hivatkozást, majd térj vissza ide.',
          ),
          if (message != null) Text(message!),
          if (busy) const LinearProgressIndicator(),
          FilledButton(
            onPressed: busy
                ? null
                : () => perform(
                    widget.user.reload,
                    'Ha még nem erősítetted meg a címed, nyisd meg a levelet.',
                  ),
            child: const Text('Megerősítettem – ellenőrzés'),
          ),
          TextButton(
            onPressed: busy
                ? null
                : () => perform(
                    () => widget.user.sendEmailVerification(),
                    'Megerősítő e-mail elküldve.',
                  ),
            child: const Text('E-mail újraküldése'),
          ),
          TextButton(
            onPressed: busy ? null : () => perform(widget.auth.signOut, ''),
            child: const Text('Kijelentkezés'),
          ),
        ],
      ),
    ),
  );
}
