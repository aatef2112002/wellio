import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'app_text.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _countryController = TextEditingController();

  String? _gender;
  bool _loading = true;
  bool _saving = false;

  User get _user => FirebaseAuth.instance.currentUser!;

  DocumentReference<Map<String, dynamic>> get _accountRef =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(_user.uid)
          .collection('profile')
          .doc('account');

  @override
  void initState() {
    super.initState();
    _nameController.text = _user.displayName ?? '';
    _loadAccount();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  Future<void> _loadAccount() async {
    try {
      final snapshot = await _accountRef.get();
      final data = snapshot.data();

      if (data != null) {
        _phoneController.text = (data['phone'] ?? '').toString();
        _countryController.text = (data['country'] ?? '').toString();

        final gender = data['gender']?.toString();
        if (gender == 'ذكر' || gender == 'أنثى' || gender == 'أفضل عدم التحديد') {
          _gender = gender;
        }
      }
    } catch (_) {
      // تظل الصفحة قابلة للاستخدام حتى لو لم توجد بيانات محفوظة بعد.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      final name = _nameController.text.trim();

      await _user.updateDisplayName(name);
      await _user.reload();

      await _accountRef.set({
        'phone': _phoneController.text.trim(),
        'gender': _gender ?? '',
        'country': _countryController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(appText(context, 'تم حفظ بيانات الحساب'))),
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? error.code)),
      );
    } on FirebaseException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.code == 'permission-denied'
                ? appText(context, 'قواعد Firestore تمنع حفظ بيانات الحساب.')
                : appText(context, 'تعذر الحفظ. تحقق من الإنترنت وحاول مرة أخرى.'),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(appText(context, 'حسابي'))),
        body: Center(child: Text(appText(context, 'سجّل الدخول أولًا.'))),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(appText(context, 'حسابي'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 38,
                            child: Text(
                              _nameController.text.trim().isNotEmpty
                                  ? _nameController.text.trim()[0].toUpperCase()
                                  : 'W',
                              style: const TextStyle(fontSize: 28),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            user.email ?? '',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(appText(context, 'البريد الإلكتروني لا يمكن تغييره من هنا')),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: appText(context, 'الاسم'),
                      prefixIcon: const Icon(Icons.person_outline),
                      border: const OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return appText(context, 'اكتب اسمك.');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: appText(context, 'رقم الهاتف (اختياري)'),
                      prefixIcon: const Icon(Icons.phone_outlined),
                      hintText: '+20 1xxxxxxxxx',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: _gender,
                    decoration: InputDecoration(
                      labelText: appText(context, 'النوع (اختياري)'),
                      prefixIcon: const Icon(Icons.person_search_outlined),
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'ذكر',
                        child: Text(appText(context, 'ذكر')),
                      ),
                      DropdownMenuItem(
                        value: 'أنثى',
                        child: Text(appText(context, 'أنثى')),
                      ),
                      DropdownMenuItem(
                        value: 'أفضل عدم التحديد',
                        child: Text(appText(context, 'أفضل عدم التحديد')),
                      ),
                    ],
                    onChanged: (value) => setState(() => _gender = value),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _countryController,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: appText(context, 'البلد (اختياري)'),
                      prefixIcon: const Icon(Icons.public),
                      hintText: appText(context, 'مثال: مصر'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 22),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(
                      appText(context, _saving ? 'جارٍ الحفظ...' : 'حفظ بيانات الحساب'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    appText(context, 'بيانات الحساب اختيارية، وتقدر تسيب أي خانة فاضية.'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
    );
  }
}