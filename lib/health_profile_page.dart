import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'app_text.dart';
import 'medicine_reminders.dart';
import 'medicine_info_page.dart';

class HealthProfilePage extends StatefulWidget {
  const HealthProfilePage({super.key});

  @override
  State<HealthProfilePage> createState() => _HealthProfilePageState();
}

class _HealthProfilePageState extends State<HealthProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _age = TextEditingController();
  final _birthDate = TextEditingController();
  final _conditions = TextEditingController();
  final _allergies = TextEditingController();
  final List<_MedicineFields> _medicines = [];
  bool _loading = true;
  bool _saving = false;
  String? _message;

  User get _user => FirebaseAuth.instance.currentUser!;

  DocumentReference<Map<String, dynamic>> get _profileRef =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(_user.uid)
          .collection('health')
          .doc('profile');

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _age.dispose();
    _birthDate.dispose();
    _conditions.dispose();
    _allergies.dispose();
    for (final medicine in _medicines) {
      medicine.dispose();
    }
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final snapshot = await _profileRef.get();
      final data = snapshot.data();
      if (data != null) {
        _age.text = (data['age'] ?? '').toString();
        _birthDate.text = (data['birthDate'] ?? '').toString();
        _allergies.text = (data['allergies'] as List<dynamic>? ?? const []).join('، ');
        _conditions.text = (data['conditions'] as List<dynamic>? ?? const [])
            .join('، ');
        for (final item in data['medicines'] as List<dynamic>? ?? const []) {
          final medicine = Map<String, dynamic>.from(item as Map);
          _medicines.add(_MedicineFields(
            name: (medicine['name'] ?? '').toString(),
            dose: (medicine['prescribedDose'] ?? '').toString(),
            schedule: (medicine['schedule'] ?? '').toString(),
          ));
        }
      }
      if (_medicines.isEmpty) _medicines.add(_MedicineFields());
    } catch (_) {
      _message = appText(
          // ignore: use_build_context_synchronously
          context, 'تعذر تحميل بياناتك. تأكد من نشر قواعد Firestore الجديدة.');
      _medicines.add(_MedicineFields());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      final conditions = _conditions.text
          .split(RegExp(r'[,،]'))
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toList();
      final medicines = _medicines
          .where((medicine) => medicine.name.text.trim().isNotEmpty)
          .map((medicine) => {
                'name': medicine.name.text.trim(),
                'prescribedDose': medicine.dose.text.trim(),
                'schedule': medicine.schedule.text.trim(),
              })
          .toList();
      await _profileRef.set({
        'age': int.parse(_age.text.trim()),
        'birthDate': _birthDate.text.trim(),
        'allergies': _allergies.text.split(RegExp(r'[,،]')).map((v) => v.trim()).where((v) => v.isNotEmpty).toList(),
        'conditions': conditions,
        'medicines': medicines,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final reminderCount = await MedicineReminders.scheduleDaily(
        medicines.map((medicine) => {
          'name': medicine['name']!,
          'dose': medicine['prescribedDose']!,
          'schedule': medicine['schedule']!,
        }).toList(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(appText(context, reminderCount == 0
                ? 'تم حفظ بياناتك الصحية. اكتب مواعيد الأدوية بصيغة 08:00, 20:00 لتفعيل التذكير.'
                : 'تم حفظ بياناتك وتفعيل $reminderCount تذكيرًا يوميًا.')),
          ),
        );
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        setState(() => _message = appText(
              context,
              error.code == 'permission-denied'
                  ? 'الصلاحيات تمنع الحفظ. حدّث قواعد Firestore في Firebase Console.'
                  : 'تعذر الحفظ. تحقق من اتصال الإنترنت وحاول مرة أخرى.',
            ));
      }
    } catch (_) {
      if (mounted) {
        setState(() =>
            _message = appText(context, 'تأكد من صحة البيانات المدخلة.'));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _addMedicine() => setState(() => _medicines.add(_MedicineFields()));

  void _removeMedicine(int index) {
    setState(() {
      _medicines.removeAt(index).dispose();
      if (_medicines.isEmpty) _medicines.add(_MedicineFields());
    });
  }

  @override
  Widget build(BuildContext context) {
    if (FirebaseAuth.instance.currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: Text(appText(context, 'بياناتي الصحية'))),
        body: Center(
          child: Text(appText(context, 'سجّل الدخول أولًا لعرض بياناتك.')),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(appText(context, 'بياناتي الصحية'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.lock_outline),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(appText(context,
                                'بياناتك الصحية محفوظة في حسابك، ولا يستطيع المستخدمون الآخرون قراءتها.')),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 8),
                    Text(_message!,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error)),
                  ],
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _age,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: appText(context, 'العمر بالسنوات'),
                      prefixIcon: const Icon(Icons.cake_outlined),
                      border: const OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final age = int.tryParse(value?.trim() ?? '');
                      if (age == null || age < 1 || age > 120) {
                        return appText(context,
                            'اكتب عمرًا صحيحًا من 1 إلى 120.');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _conditions,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: appText(context, 'المرض أو الأمراض'),
                      hintText: appText(context, 'مثال: السكر، الضغط'),
                      prefixIcon:
                          const Icon(Icons.medical_information_outlined),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _birthDate,
                    keyboardType: TextInputType.datetime,
                    decoration: InputDecoration(
                      labelText: appText(context, 'تاريخ الميلاد (اختياري)'),
                      hintText: 'YYYY-MM-DD',
                      prefixIcon: const Icon(Icons.calendar_month_outlined),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _allergies,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: appText(context, 'الحساسية (إن وجدت)'),
                      hintText: appText(context, 'مثال: حساسية البنسلين'),
                      prefixIcon: const Icon(Icons.warning_amber_outlined),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Text(appText(context, 'الأدوية'),
                            style: Theme.of(context).textTheme.titleLarge),
                      ),
                      TextButton.icon(
                        onPressed: _addMedicine,
                        icon: const Icon(Icons.add),
                        label: Text(appText(context, 'إضافة دواء')),
                      ),
                    ],
                  ),
                  for (var index = 0; index < _medicines.length; index++)
                    _medicineCard(index),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(appText(context, 'معلومات مهمة عن الأدوية'),
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          for (final reminder in [
                            '• اتبع الجرعة والمواعيد المكتوبة من طبيبك أو الصيدلي.',
                            '• لا توقف الدواء ولا تغيّر الجرعة من نفسك.',
                            '• اسأل الصيدلي عن التداخلات مع أدويتك الأخرى أو الطعام.',
                            '• عند ظهور أعراض خطيرة أو حساسية شديدة، اطلب المساعدة الطبية فورًا.',
                            'هذه إرشادات عامة وليست معلومات خاصة بتركيبة دواء بعينه أو بديلًا عن الطبيب.',
                          ])
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text(appText(context, reminder)),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(appText(
                        context, _saving ? 'جارٍ الحفظ...' : 'حفظ بياناتي')),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  Widget _medicineCard(int index) {
    final medicine = _medicines[index];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${appText(context, 'دواء')} ${index + 1}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
                  IconButton(
                    tooltip: appText(context, 'معلومات الدواء'),
                    onPressed: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MedicineInfoPage(
                          name: medicine.name.text.trim().isEmpty
                              ? appText(context, 'دواء بدون اسم')
                              : medicine.name.text.trim(),
                          dose: medicine.dose.text.trim(),
                          schedule: medicine.schedule.text.trim(),
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.info_outline),
                  ),
                IconButton(
                  tooltip: appText(context, 'حذف الدواء من القائمة'),
                  onPressed: () => _removeMedicine(index),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ],
            ),
            TextFormField(
              controller: medicine.name,
              decoration: InputDecoration(
                labelText: appText(context, 'اسم الدواء'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: medicine.dose,
              decoration: InputDecoration(
                labelText: appText(context, 'الجرعة المكتوبة لك (اختياري)'),
                helperText:
                    appText(context, 'انقلها كما وصفها الطبيب أو الصيدلي.'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: medicine.schedule,
              decoration: InputDecoration(
                labelText:
                    appText(context, 'مواعيد/تعليمات الاستخدام (اختياري)'),
                helperText: appText(context,
                    'للتذكير اليومي اكتب الوقت بنظام 24 ساعة، مثل 08:00, 20:30.'),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MedicineFields {
  final TextEditingController name;
  final TextEditingController dose;
  final TextEditingController schedule;

  _MedicineFields({String name = '', String dose = '', String schedule = ''})
      : name = TextEditingController(text: name),
        dose = TextEditingController(text: dose),
        schedule = TextEditingController(text: schedule);

  void dispose() {
    name.dispose();
    dose.dispose();
    schedule.dispose();
  }
}
