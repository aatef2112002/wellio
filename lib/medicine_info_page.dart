import 'package:material_ui/material_ui.dart';
import 'app_text.dart';

class MedicineInfoPage extends StatelessWidget {
  final String name;
  final String dose;
  final String schedule;

  const MedicineInfoPage({
    super.key,
    required this.name,
    required this.dose,
    required this.schedule,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(appText(context, 'معلومات الدواء'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.medication_outlined, size: 42),
                  const SizedBox(height: 12),
                  Text(name, style: Theme.of(context).textTheme.headlineSmall),
                  if (dose.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text('${appText(context, 'الجرعة')}: $dose'),
                  ],
                  if (schedule.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('${appText(context, 'المواعيد')}: $schedule'),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(appText(context, 'تنبيهات مهمة'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  const SizedBox(height: 10),
                  for (final text in [
                    'استخدم الدواء بالجرعة والمواعيد التي وصفها الطبيب.',
                    'لا توقف الدواء أو تغيّر الجرعة من نفسك.',
                    'اسأل الطبيب أو الصيدلي عن التداخلات والآثار الجانبية.',
                    'اطلب مساعدة عاجلة عند حدوث حساسية شديدة أو صعوبة في التنفس.',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline, size: 20),
                          const SizedBox(width: 8),
                          Expanded(child: Text(appText(context, text))),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
