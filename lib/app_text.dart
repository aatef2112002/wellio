import 'package:material_ui/material_ui.dart';

String appText(BuildContext context, String arabic) {
  if (Localizations.localeOf(context).languageCode == 'ar') return arabic;
  return _english[arabic] ?? arabic;
}

// Translate disease content by its Arabic value while keeping Firestore data unchanged.
String diseaseText(BuildContext context, dynamic value) {
  final text = (value ?? '').toString();
  if (Localizations.localeOf(context).languageCode == 'ar') return text;
  return _diseaseEnglish[text] ?? _english[text] ?? text;
}

List<dynamic> diseaseItems(BuildContext context, dynamic value) =>
    value is List ? value.map((item) => diseaseText(context, item)).toList() : <dynamic>[];

const Map<String, String> _diseaseEnglish = {
  'السكري': 'Diabetes',
  'ارتفاع ضغط الدم': 'High blood pressure',
  'ارتفاع الكوليسترول': 'High cholesterol',
  'الارتجاع المعدي المريئي': 'Gastroesophageal reflux disease (GERD)',
  'النقرس': 'Gout',
  'الكبد الدهني المرتبط بالتمثيل الغذائي': 'Metabolic dysfunction-associated fatty liver disease',
  'أنيميا نقص الحديد': 'Iron-deficiency anemia',
  'حالة مزمنة يرتفع فيها سكر الدم عندما لا ينتج الجسم كمية كافية من الإنسولين أو لا يستخدمه بكفاءة. خطة الطعام والعلاج والمتابعة تُفصّل حسب نوع السكري وحالة كل شخص.': 'Diabetes is a chronic condition in which blood glucose rises because the body does not make enough insulin or cannot use it effectively. Food, treatment, and monitoring plans depend on the type of diabetes and the person.',
  'عطش وتبول أكثر من المعتاد': 'Increased thirst and urination', 'تعب أو تشوش الرؤية': 'Fatigue or blurred vision', 'قد لا تظهر أعراض واضحة عند بعض الأشخاص': 'Some people may have no clear symptoms',
  'ارتفاع ضغط الدم غالبًا لا يسبب أعراضًا واضحة، ويُكتشف بالقياس. تقليل الصوديوم واتباع نمط غذائي متوازن مثل DASH قد يساعدان بجانب العلاج والمتابعة.': 'High blood pressure often has no clear symptoms and is detected by measurement. Reducing sodium and following a balanced pattern such as DASH may help alongside treatment and monitoring.',
  'غالبًا لا توجد أعراض؛ القياس هو الطريقة لمعرفة الضغط': 'There are often no symptoms; measurement is the way to know your blood pressure', 'الصداع وحده لا يكفي لتشخيص الضغط': 'A headache alone cannot diagnose high blood pressure',
  'الارتجاع': 'Reflux', 'حرقة خلف عظمة الصدر': 'Burning behind the breastbone', 'رجوع طعم حامض أو الطعام للفم': 'Sour taste or food coming back into the mouth',
  'ألم مفاجئ شديد في مفصل، كثيرًا ما يبدأ بإصبع القدم': 'Sudden, severe joint pain, often starting in the toe', 'تورم واحمرار وسخونة بالمفصل أثناء النوبة': 'Joint swelling, redness, and warmth during a flare',
  'قد لا توجد أعراض في المراحل المبكرة': 'There may be no symptoms in early stages', 'اصفرار العين أو الجلد': 'Yellowing of the eyes or skin',
  'تعب وشحوب أو ضعف': 'Fatigue, paleness, or weakness', 'ضيق نفس أو خفقان عند بعض الحالات': 'Shortness of breath or palpitations in some cases',
  'نظرة عامة': 'Overview', 'اختيارات الطعام': 'Food choices', 'نصائح يومية': 'Daily tips', 'متى أراجع الطبيب؟': 'When to see a doctor',
  'اختيارات مناسبة عمومًا': 'Generally suitable choices', 'راقب تأثيرها أو قللها': 'Monitor or limit', 'قلل منها حسب حالتك': 'Limit according to your condition',
  'أعراض شائعة': 'Common symptoms', 'المتابعة والرعاية': 'Monitoring and care', 'مصدر للمعلومات': 'Information source',
  'اطلب تقييمًا طبيًا عند ظهور العلامات التالية. وفي الحالات الشديدة أو المفاجئة توجّه للطوارئ:': 'Seek medical advice if these signs occur. For severe or sudden symptoms, seek emergency care:',
  'لا توجد أطعمة محددة في هذه الفئة؛ لا يعني ذلك أن هناك طعامًا ممنوعًا للجميع.': 'No specific foods are listed in this category; this does not mean any food is forbidden for everyone.',
};

const Map<String, String> _english = {
  'أمراضي': 'My conditions',
  'مشاركة المرض': 'Share condition',
  'تم نسخ ملخص المرض': 'Condition summary copied',
  'تذكيرات الأدوية': 'Medicine reminders',
  'تنبيهات مواعيد الأدوية اليومية': 'Daily medicine schedule alerts',
  'تم تشغيل تذكيرات الأدوية': 'Medicine reminders enabled',
  'تم إيقاف تذكيرات الأدوية': 'Medicine reminders disabled',
  'معلومات الدواء': 'Medicine information',
  'دواء بدون اسم': 'Unnamed medicine',
  'الجرعة': 'Dose',
  'المواعيد': 'Schedule',
  'تنبيهات مهمة': 'Important reminders',
  'استخدم الدواء بالجرعة والمواعيد التي وصفها الطبيب.': 'Use the medicine at the dose and times prescribed by your doctor.',
  'لا توقف الدواء أو تغيّر الجرعة من نفسك.': 'Do not stop the medicine or change the dose on your own.',
  'اسأل الطبيب أو الصيدلي عن التداخلات والآثار الجانبية.': 'Ask your doctor or pharmacist about interactions and side effects.',
  'اطلب مساعدة عاجلة عند حدوث حساسية شديدة أو صعوبة في التنفس.': 'Seek urgent help for a severe allergic reaction or difficulty breathing.',
  'الرئيسية': 'Home',
  'الإعدادات': 'Settings',
  'تسجيل الدخول': 'Sign in',
  'تسجيل الخروج': 'Sign out',
  'بياناتي الصحية': 'My health profile',
  'العمر والحالة الصحية والأدوية': 'Age, health conditions, and medicines',
  'أهلًا بيك في Wellio': 'Welcome to Wellio',
  'الوضع الداكن': 'Dark mode',
  'تغيير مظهر التطبيق': 'Change the app appearance',
  'إنشاء حساب أو تسجيل الدخول': 'Create an account or sign in',
  'تسجيل الدخول أو إنشاء حساب': 'Sign in or create an account',
  'عن التطبيق': 'About the app',
  'معلومات للتوعية فقط. اسأل طبيبك قبل تغيير نظامك الغذائي أو علاجك.':
      'For awareness only. Ask your doctor before changing your diet or treatment.',
  'اللغة': 'Language',
  'العربية': 'Arabic',
  'الإنجليزية': 'English',
  'أهلًا بيك 👋': 'Welcome 👋',
  'دليلك للتغذية والتوعية مع الأمراض المزمنة':
      'Your guide to nutrition and chronic disease awareness',
  'ابحث عن مرض...': 'Search for a condition...',
  'مفيش نتائج': 'No results found',
  'المعلومات للتوعية فقط ومش بديل عن استشارة الدكتور':
      'For awareness only. This is not a substitute for medical advice.',
  'الأكل': 'Food',
  'نصائح': 'Tips',
  'تروح للدكتور': 'When to see a doctor',
  'أكل مسموح': 'Foods to enjoy',
  'أكل بحدود': 'Foods to limit',
  'أكل ممنوع': 'Foods to avoid',
  'لو ظهر عندك أي من العلامات دي، كلّم دكتورك أو روح الطوارئ:':
      'If you notice any of these signs, contact your doctor or seek urgent care:',
  'أهلًا بعودتك': 'Welcome back',
  'انضم إلى Wellio': 'Join Wellio',
  'أنشئ حسابًا لحفظ إعداداتك.': 'Create an account to save your settings.',
  'سجّل دخولك إلى حسابك.': 'Sign in to your account.',
  'اسمك (اختياري)': 'Name (optional)',
  'الاسم (اختياري)': 'Name (optional)',
  'البريد الإلكتروني': 'Email address',
  'كلمة المرور': 'Password',
  'نسيت كلمة المرور؟': 'Forgot password?',
  'دخول': 'Sign in',
  'إنشاء الحساب': 'Create account',
  'عندك حساب؟ سجّل دخولك': 'Already have an account? Sign in',
  'مستخدم جديد؟ أنشئ حسابًا': 'New here? Create an account',
  'البريد الإلكتروني أو كلمة المرور غير صحيحة.': 'Email or password is incorrect.',
  'هذا البريد مسجل بالفعل. جرّب تسجيل الدخول.':
      'This email is already registered. Try signing in.',
  'كلمة المرور ضعيفة. استخدم 6 أحرف على الأقل.':
      'Password is too weak. Use at least 6 characters.',
  'اكتب بريدًا إلكترونيًا صحيحًا.': 'Enter a valid email address.',
  'محاولات كثيرة. انتظر قليلًا ثم حاول مرة أخرى.':
      'Too many attempts. Wait a little and try again.',
  'تحقق من اتصال الإنترنت وحاول مرة أخرى.':
      'Check your internet connection and try again.',
  'حصل خطأ غير متوقع. حاول مرة أخرى.': 'Something went wrong. Please try again.',
  'اكتب بريدك الإلكتروني أولًا لاستعادة كلمة المرور.':
      'Enter your email address first to reset your password.',
  'أرسلنا رابط استعادة كلمة المرور إلى بريدك.':
      'A password reset link has been sent to your email.',
  'إظهار كلمة المرور': 'Show password',
  'إخفاء كلمة المرور': 'Hide password',
  'بياناتك الصحية محفوظة في حسابك، ولا يستطيع المستخدمون الآخرون قراءتها.':
      'Your health information is saved to your account and cannot be read by other users.',
  'العمر بالسنوات': 'Age in years',
  'اكتب عمرًا صحيحًا من 1 إلى 120.': 'Enter a valid age from 1 to 120.',
  'المرض أو الأمراض': 'Condition(s)',
  'مثال: السكر، الضغط': 'Example: diabetes, high blood pressure',
  'الأدوية': 'Medicines',
  'إضافة دواء': 'Add medicine',
  'معلومات مهمة عن الأدوية': 'Important medicine reminders',
  '• اتبع الجرعة والمواعيد المكتوبة من طبيبك أو الصيدلي.':
      '• Follow the dose and schedule prescribed by your doctor or pharmacist.',
  '• لا توقف الدواء ولا تغيّر الجرعة من نفسك.':
      '• Do not stop or change your dose on your own.',
  '• اسأل الصيدلي عن التداخلات مع أدويتك الأخرى أو الطعام.':
      '• Ask a pharmacist about interactions with other medicines or food.',
  '• عند ظهور أعراض خطيرة أو حساسية شديدة، اطلب المساعدة الطبية فورًا.':
      '• Seek urgent medical help for severe symptoms or an allergic reaction.',
  'هذه إرشادات عامة وليست معلومات خاصة بتركيبة دواء بعينه أو بديلًا عن الطبيب.':
      'These are general reminders, not drug-specific information or a substitute for medical care.',
  'تم حفظ بياناتك الصحية بشكل خاص': 'Your health profile was saved privately.',
  'تعذر تحميل بياناتك. تأكد من نشر قواعد Firestore الجديدة.':
      'Could not load your profile. Make sure the updated Firestore rules are published.',
  'الصلاحيات تمنع الحفظ. حدّث قواعد Firestore في Firebase Console.':
      'Permission denied. Update the Firestore rules in Firebase Console.',
  'تعذر الحفظ. تحقق من اتصال الإنترنت وحاول مرة أخرى.':
      'Could not save. Check your connection and try again.',
  'تأكد من صحة البيانات المدخلة.': 'Check the information you entered.',
  'دواء': 'Medicine',
  'حذف الدواء من القائمة': 'Remove medicine',
  'اسم الدواء': 'Medicine name',
  'الجرعة المكتوبة لك (اختياري)': 'Prescribed dose (optional)',
  'انقلها كما وصفها الطبيب أو الصيدلي.':
      'Enter it as prescribed by your doctor or pharmacist.',
  'مواعيد/تعليمات الاستخدام (اختياري)': 'Schedule/instructions (optional)',
  'حساب Wellio': 'Wellio account',
  'زائر': 'Guest',
  'سجّل دخولك لمتابعة حسابك': 'Sign in to manage your account',
  'تسجيل الخروج...': 'Signing out...',
  'جارٍ تسجيل الخروج...': 'Signing out...',
  'سجّل الدخول أولًا لعرض بياناتك.': 'Sign in first to view your profile.',
  'حفظ بياناتي': 'Save my profile',
  'جارٍ الحفظ...': 'Saving...',
  'إنشاء حساب': 'Create account',
  'كلمة المرور لازم تكون 6 أحرف على الأقل.': 'Password must be at least 6 characters.',
  'هل تريد تسجيل الخروج؟': 'Would you like to sign out?',
  'حصل خطأ': 'Error',
  'الخصوصية': 'Privacy',
  'حسنًا': 'OK',
  'بيانات العمر والحالة الصحية والأدوية تُحفظ في حسابك على Firebase، وقواعد Firestore تقصر قراءتها وتعديلها على حسابك. لا تكتب بيانات لا ترغب في حفظها.': 'Age, health conditions, and medicine details are stored in your Firebase account. Firestore rules restrict access to your account. Do not enter information you do not want stored.',
  'تغيير كلمة المرور': 'Reset password',
};


