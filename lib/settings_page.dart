import 'account_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_text.dart';
import 'auth_pages.dart';
import 'health_profile_page.dart';
import 'medicine_reminders.dart';

class SettingsPage extends StatefulWidget {
  final bool darkMode;
  final Locale locale;
  final ValueChanged<bool> onThemeChanged;
  final ValueChanged<Locale> onLanguageChanged;

  const SettingsPage({
    super.key,
    required this.darkMode,
    required this.locale,
    required this.onThemeChanged,
    required this.onLanguageChanged,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _busy = false;
  bool _medicineRemindersEnabled = true;
  late bool _darkMode;
  late Locale _locale;

  @override
  void initState() {
    super.initState();
    _darkMode = widget.darkMode;
    _locale = widget.locale;
    _loadReminderSetting();
  }

  Future<void> _loadReminderSetting() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _medicineRemindersEnabled =
        prefs.getBool('medicine_reminders_enabled') ?? true);
  }

  Future<void> _setMedicineReminders(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('medicine_reminders_enabled', value);
    if (!value) await MedicineReminders.cancelAll();
    if (!mounted) return;
    setState(() => _medicineRemindersEnabled = value);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(appText(context,
          value ? 'تم تشغيل تذكيرات الأدوية' : 'تم إيقاف تذكيرات الأدوية'))),
    );
  }

  void _setTheme(bool value) {
    setState(() => _darkMode = value);
    widget.onThemeChanged(value);
  }

  void _setLanguage(Locale value) {
    setState(() => _locale = value);
    widget.onLanguageChanged(value);
  }

  Future<void> _openAuth() async {
    final signedIn = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AuthPage()),
    );
    if (!mounted) return;
    setState(() {});
    if (signedIn == true) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => const HealthProfilePage()),
      );
    }
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    try {
      await FirebaseAuth.instance.signOut();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendPasswordReset() async {
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email == null) return;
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message ?? error.code)),
        );
      }
    }
  }

  void _showPrivacy() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(appText(context, 'الخصوصية')),
        content: Text(appText(context,
            'بيانات العمر والحالة الصحية والأدوية تُحفظ في حسابك على Firebase، وقواعد Firestore تقصر قراءتها وتعديلها على حسابك. لا تكتب بيانات لا ترغب في حفظها.')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(appText(context, 'حسنًا')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final isArabic = _locale.languageCode == 'ar';

    return Scaffold(
      appBar: AppBar(title: Text(appText(context, 'الإعدادات'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                child: Icon(user == null ? Icons.person_outline : Icons.person),
              ),
              title: Text(user?.displayName ??
                  appText(context, user == null ? 'زائر' : 'حساب Wellio')),
              subtitle: Text(user?.email ??
                  appText(context, 'سجّل دخولك لمتابعة حسابك')),
              trailing: const Icon(Icons.chevron_left),
              onTap: user == null
                  ? _openAuth
                  : () {
                      Navigator.push<void>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AccountPage(),
                        ),
                      );
                    },
            ),
          ),
          if (user != null) ...[
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: const Icon(Icons.assignment_ind_outlined),
                title: Text(appText(context, 'بياناتي الصحية')),
                subtitle: Text(appText(context, 'العمر والحالة الصحية والأدوية')),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const HealthProfilePage(),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.language),
              title: Text(appText(context, 'اللغة')),
              trailing: DropdownButton<Locale>(
                value: _locale,
                underline: const SizedBox.shrink(),
                items: [
                  DropdownMenuItem(
                    value: const Locale('ar'),
                    child: Text(appText(context, 'العربية')),
                  ),
                  DropdownMenuItem(
                    value: const Locale('en'),
                    child: Text(appText(context, 'الإنجليزية')),
                  ),
                ],
                onChanged: (locale) {
                  if (locale != null) _setLanguage(locale);
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: SwitchListTile.adaptive(
              secondary: Icon(_darkMode
                  ? Icons.dark_mode_outlined
                  : Icons.light_mode_outlined),
              title: Text(appText(context, 'الوضع الداكن')),
              subtitle: Text(appText(context, 'تغيير مظهر التطبيق')),
              value: _darkMode,
              onChanged: _setTheme,
            ),
          ),
        const SizedBox(height: 8),
        Card(
          child: SwitchListTile.adaptive(
            secondary: const Icon(Icons.notifications_active_outlined),
            title: Text(appText(context, 'تذكيرات الأدوية')),
            subtitle: Text(appText(context, 'تنبيهات مواعيد الأدوية اليومية')),
            value: _medicineRemindersEnabled,
            onChanged: _setMedicineReminders,
          ),
        ),
          const SizedBox(height: 12),
          if (user == null)
            FilledButton.icon(
              onPressed: _openAuth,
              icon: const Icon(Icons.login),
              label: Text(appText(context, 'تسجيل الدخول أو إنشاء حساب')),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: _busy ? null : _sendPasswordReset,
                  icon: const Icon(Icons.lock_reset),
                  label: Text(appText(context, 'تغيير كلمة المرور')),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _signOut,
                  icon: const Icon(Icons.logout),
                  label: Text(_busy
                      ? appText(context, 'جارٍ تسجيل الخروج...')
                      : appText(context, 'تسجيل الخروج')),
                ),
              ],
            ),
          const SizedBox(height: 18),
          AboutListTile(
            icon: const Icon(Icons.info_outline),
            applicationName: 'Wellio',
            applicationVersion: '1.0.0',
            applicationLegalese: appText(
              context,
              'معلومات للتوعية فقط. اسأل طبيبك قبل تغيير نظامك الغذائي أو علاجك.',
            ),
            child: Text(appText(context, 'عن التطبيق')),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(appText(context, 'الخصوصية')),
            trailing: const Icon(Icons.chevron_left),
            onTap: _showPrivacy,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              appText(context,
                  'معلومات للتوعية فقط. اسأل طبيبك قبل تغيير نظامك الغذائي أو علاجك.'),
              textAlign: TextAlign.center,
            ),
          ),
          if (!isArabic)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Note: disease names and educational content currently follow the language of the uploaded data.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}
