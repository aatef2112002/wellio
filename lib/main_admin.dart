import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'shared.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initFirebase();
  runApp(const AdminApp());
}

List<String> splitList(String s) => s
    .split(RegExp(r'[,،]'))
    .map((e) => e.trim())
    .where((e) => e.isNotEmpty)
    .toList();

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wellio Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          final user = snapshot.data;
          final isAdmin =
              user?.email?.toLowerCase() == 'a.atef2112002@gmail.com';

          if (user != null && !isAdmin) {
            return const Scaffold(
              body: Center(
                child: Text('هذا الحساب غير مصرح له بدخول لوحة الإدارة'),
              ),
            );
          }

          return user == null ? const LoginPage() : const AdminHomePage();
        },
      ),
    );
  }
}

// تسجيل الدخول

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _email.text.trim(),
        password: _password.text,
      );
    } on FirebaseAuthException {
      setState(() => _error = 'الإيميل أو الباسورد غلط');
    } catch (e) {
      setState(() => _error = 'حصل خطأ: $e');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              const Icon(
                Icons.admin_panel_settings,
                size: 64,
                color: Colors.indigo,
              ),
              const SizedBox(height: 12),
              const Text(
                'لوحة تحكم Wellio',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'الإيميل',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _password,
                obscureText: true,
                onSubmitted: (_) => _login(),
                decoration: const InputDecoration(
                  labelText: 'الباسورد',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _loading ? null : _login,
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('دخول'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// الصفحة الرئيسية للأدمن

class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  void _msg(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> _openForm(
    BuildContext context, [
    Map<String, dynamic>? existing,
  ]) async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => DiseaseFormPage(initial: existing),
      ),
    );

    if (result == null) return;

    try {
      await saveDisease(result);
      if (context.mounted) _msg(context, 'تم الحفظ');
    } catch (e) {
      if (context.mounted) _msg(context, 'فشل الحفظ: $e');
    }
  }

  Future<void> _delete(
    BuildContext context,
    Map<String, dynamic> disease,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('تحذف "${disease['name']}"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await deleteDisease(disease['id'].toString());
      if (context.mounted) _msg(context, 'تم الحذف');
    } catch (e) {
      if (context.mounted) _msg(context, 'فشل الحذف: $e');
    }
  }

  Future<void> _seed(BuildContext context) async {
    try {
      await seedFromAssets();
      if (context.mounted) _msg(context, 'تم رفع الأمراض الأساسية');
    } catch (e) {
      if (context.mounted) _msg(context, 'فشل الرفع: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة تحكم Wellio'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(email, style: const TextStyle(fontSize: 12)),
            ),
          ),
          IconButton(
            tooltip: 'تسجيل خروج',
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('إضافة مرض'),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: diseasesStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('حصل خطأ: ${snapshot.error}'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final list = snapshot.data!;

          if (list.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('مفيش أمراض في قاعدة البيانات لسه'),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () => _seed(context),
                    icon: const Icon(Icons.cloud_upload),
                    label: const Text('رفع الأمراض الأساسية'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final disease = list[index];

              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: colorFor(disease['color']),
                    child: Icon(
                      iconFor(disease['icon']),
                      color: Colors.white,
                    ),
                  ),
                  title: Text(disease['name'] ?? ''),
                  subtitle: Text(
                    disease['about'] ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => _openForm(context, disease),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _delete(context, disease),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// نموذج إضافة أو تعديل مرض

class DiseaseFormPage extends StatefulWidget {
  final Map<String, dynamic>? initial;

  const DiseaseFormPage({super.key, this.initial});

  @override
  State<DiseaseFormPage> createState() => _DiseaseFormPageState();
}

class _DiseaseFormPageState extends State<DiseaseFormPage> {
  late final Map<String, TextEditingController> _controllers;
  late String _icon;
  late String _color;

  static const _fields = {
    'name': 'اسم المرض',
    'about': 'نبذة عن المرض',
    'foods_allowed': 'أكل مسموح (افصل بفاصلة)',
    'foods_limited': 'أكل بحدود (افصل بفاصلة)',
    'foods_avoid': 'أكل ممنوع (افصل بفاصلة)',
    'tips': 'نصائح (افصل بفاصلة)',
    'see_doctor': 'علامات تروح فيها للدكتور (افصل بفاصلة)',
  };

  static const _listKeys = {
    'foods_allowed',
    'foods_limited',
    'foods_avoid',
    'tips',
    'see_doctor',
  };

  @override
  void initState() {
    super.initState();

    final initial = widget.initial;
    _icon = (initial?['icon'] ?? 'default').toString();
    _color = (initial?['color'] ?? 'teal').toString();

    if (!iconKeys.containsKey(_icon)) _icon = 'default';
    if (!colorKeys.containsKey(_color)) _color = 'teal';

    _controllers = {
      for (final key in _fields.keys)
        key: TextEditingController(
          text: initial == null
              ? ''
              : _listKeys.contains(key)
                  ? ((initial[key] ?? []) as List).join('، ')
                  : (initial[key] ?? '').toString(),
        ),
    };
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    final name = _controllers['name']!.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب اسم المرض الأول')),
      );
      return;
    }

    final initial = widget.initial;
    final result = <String, dynamic>{
      'id': initial?['id'] ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      'icon': _icon,
      'color': _color,
    };

    for (final key in _fields.keys) {
      result[key] = _listKeys.contains(key)
          ? splitList(_controllers[key]!.text)
          : _controllers[key]!.text.trim();
    }

    Navigator.pop(context, result);
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initial == null ? 'إضافة مرض' : 'تعديل مرض'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final entry in _fields.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: TextField(
                controller: _controllers[entry.key],
                maxLines: entry.key == 'name' ? 1 : 3,
                decoration: InputDecoration(
                  labelText: entry.value,
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
          _label('الأيقونة'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in iconKeys.entries)
                ChoiceChip(
                  avatar: Icon(iconFor(entry.key), size: 18),
                  label: Text(entry.value),
                  selected: _icon == entry.key,
                  onSelected: (_) => setState(() => _icon = entry.key),
                ),
            ],
          ),
          const SizedBox(height: 16),
          _label('اللون'),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final entry in colorKeys.entries)
                InkWell(
                  onTap: () => setState(() => _color = entry.key),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: colorFor(entry.key),
                    child: _color == entry.key
                        ? const Icon(Icons.check, color: Colors.white)
                        : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _save,
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}