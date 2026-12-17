import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'firebase_options.dart';

// الأيقونات المتاحة (المفتاح : الاسم اللي بيظهر للأدمن)
const iconKeys = {
  'default': 'عام',
  'drop': 'قطرة',
  'heart': 'قلب',
  'pulse': 'نبض',
  'lungs': 'رئة',
  'brain': 'مخ وأعصاب',
  'bone': 'عظام',
  'kidney': 'كلى',
};

// الألوان المتاحة
const colorKeys = {
  'teal': 'تركواز',
  'blue': 'أزرق',
  'red': 'أحمر',
  'orange': 'برتقالي',
  'green': 'أخضر',
  'purple': 'بنفسجي',
};

IconData iconFor(String? name) {
  switch (name) {
    case 'drop':
      return Icons.water_drop;
    case 'heart':
      return Icons.favorite;
    case 'pulse':
      return Icons.monitor_heart;
    case 'lungs':
      return Icons.air;
    case 'brain':
      return Icons.psychology;
    case 'bone':
      return Icons.accessibility_new;
    case 'kidney':
      return Icons.science;
    default:
      return Icons.health_and_safety;
  }
}

Color colorFor(String? name) {
  switch (name) {
    case 'blue':
      return Colors.blue;
    case 'red':
      return Colors.red;
    case 'orange':
      return Colors.orange;
    case 'green':
      return Colors.green;
    case 'purple':
      return Colors.purple;
    default:
      return Colors.teal;
  }
}

// قراءة الأمراض من الملف المحلي
Future<List<Map<String, dynamic>>> loadDiseases() async {
  final text = await rootBundle.loadString('assets/diseases.json');
  return (jsonDecode(text) as List)
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();
}

// ===== Firebase =====

Future<void> initFirebase() {
  return Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
}

CollectionReference<Map<String, dynamic>> _diseasesCol() =>
    FirebaseFirestore.instance.collection('diseases');

// بيجيب الأمراض من الإنترنت ويتحدّث لوحده لما حد يعدّل
Stream<List<Map<String, dynamic>>> diseasesStream() {
  return _diseasesCol().snapshots().map((snap) {
    final list = snap.docs.map((d) => {...d.data(), 'id': d.id}).toList();
    list.sort((a, b) =>
        (a['name'] ?? '').toString().compareTo((b['name'] ?? '').toString()));
    return list;
  });
}

Future<void> saveDisease(Map<String, dynamic> disease) {
  return _diseasesCol().doc(disease['id'].toString()).set(disease);
}

Future<void> deleteDisease(String id) => _diseasesCol().doc(id).delete();

// بيرفع الأمراض اللي في الملف المحلي لمرة واحدة (للأدمن)
Future<void> seedFromAssets() async {
  final list = await loadDiseases();
  for (final d in list) {
    await saveDisease(d);
  }
}