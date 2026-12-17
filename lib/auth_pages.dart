import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'app_text.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _createAccount = false;
  bool _hidePassword = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String _message(FirebaseAuthException error) {
    switch (error.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
      case 'email-already-in-use':
        return 'هذا البريد مسجل بالفعل. جرّب تسجيل الدخول.';
      case 'weak-password':
        return 'كلمة المرور ضعيفة. استخدم 6 أحرف على الأقل.';
      case 'invalid-email':
        return 'اكتب بريدًا إلكترونيًا صحيحًا.';
      case 'too-many-requests':
        return 'محاولات كثيرة. انتظر قليلًا ثم حاول مرة أخرى.';
      case 'network-request-failed':
        return 'تحقق من اتصال الإنترنت وحاول مرة أخرى.';
      default:
        return error.message ?? 'تعذر إتمام العملية. حاول مرة أخرى.';
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_createAccount) {
        final credential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
        final name = _name.text.trim();
        if (name.isNotEmpty) await credential.user?.updateDisplayName(name);
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _error = appText(context, _message(error)));
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            appText(context, 'حصل خطأ غير متوقع. حاول مرة أخرى.'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = appText(
          context, 'اكتب بريدك الإلكتروني أولًا لاستعادة كلمة المرور.'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(appText(
                context, 'أرسلنا رابط استعادة كلمة المرور إلى بريدك.')),
          ),
        );
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _error = appText(context, _message(error)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(appText(context,
            _createAccount ? 'إنشاء حساب' : 'تسجيل الدخول')),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Form(
            key: _formKey,
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                Icon(Icons.health_and_safety, size: 68, color: scheme.primary),
                const SizedBox(height: 12),
                Text(
                  _createAccount
                      ? appText(context, 'انضم إلى Wellio')
                      : appText(context, 'أهلًا بعودتك'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  _createAccount
                      ? appText(context, 'أنشئ حسابًا لحفظ إعداداتك.')
                      : appText(context, 'سجّل دخولك إلى حسابك.'),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                if (_createAccount) ...[
                  TextFormField(
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: appText(context, 'الاسم (اختياري)'),
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  decoration: InputDecoration(
                    labelText: appText(context, 'البريد الإلكتروني'),
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      value == null || !value.trim().contains('@')
                          ? appText(context, 'اكتب بريدًا إلكترونيًا صحيحًا.')
                          : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  obscureText: _hidePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: _createAccount
                      ? const [AutofillHints.newPassword]
                      : const [AutofillHints.password],
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: appText(context, 'كلمة المرور'),
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      tooltip: appText(context,
                          _hidePassword ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور'),
                      onPressed: () =>
                          setState(() => _hidePassword = !_hidePassword),
                      icon: Icon(_hidePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                    ),
                  ),
                  validator: (value) => _createAccount &&
                          (value == null || value.length < 6)
                      ? appText(context, 'كلمة المرور لازم تكون 6 أحرف على الأقل.')
                      : null,
                ),
                if (!_createAccount)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: _busy ? null : _resetPassword,
                      child: Text(appText(context, 'نسيت كلمة المرور؟')),
                    ),
                  ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: TextStyle(color: scheme.error)),
                ],
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(appText(context, _createAccount ? 'إنشاء الحساب' : 'دخول')),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                            _createAccount = !_createAccount;
                            _error = null;
                          }),
                  child: Text(appText(context, _createAccount
                      ? 'عندك حساب؟ سجّل دخولك'
                      : 'مستخدم جديد؟ أنشئ حسابًا')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

