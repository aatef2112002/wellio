import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_pages.dart';
import 'health_profile_page.dart';
import 'settings_page.dart';
import 'shared.dart';
import 'app_text.dart';
import 'medicine_reminders.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initFirebase();
  await MedicineReminders.initialize();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool darkMode = false;
  Locale locale = const Locale('ar');
  late final Stream<User?> authStream;
  @override
  void initState() {
    super.initState();
    authStream = FirebaseAuth.instance.authStateChanges();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Wellio',
    debugShowCheckedModeBanner: false,
    locale: locale,
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      cardTheme: CardThemeData(
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        elevation: 2,
      ),
      inputDecorationTheme: InputDecorationTheme(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.teal, width: 2),
        ),
      ),
    ),
    darkTheme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.teal,
        brightness: Brightness.dark,
      ),
      cardTheme: CardThemeData(
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        elevation: 2,
      ),
    ),
    builder: (context, child) => Directionality(
      textDirection: locale.languageCode == 'ar'
          ? TextDirection.rtl
          : TextDirection.ltr,
      child: MaterialUiCompatibilityBridge(
        child: child ?? const SizedBox.shrink(),
      ),
    ),
    home: StreamBuilder<User?>(
      stream: authStream,
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return const Scaffold(
            body: Center(child: Text('تعذر التحقق من الحساب')),
          );
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        return HomePage(
          key: ValueKey(snapshot.data?.uid ?? 'guest'),
          user: snapshot.data,
          darkMode: darkMode,
          locale: locale,
          onThemeChanged: (v) => setState(() => darkMode = v),
          onLanguageChanged: (v) => setState(() => locale = v),
        );
      },
    ),
  );
}

class HomePage extends StatefulWidget {
  final User? user;
  final bool darkMode;
  final Locale locale;
  final ValueChanged<bool> onThemeChanged;
  final ValueChanged<Locale> onLanguageChanged;
  const HomePage({
    super.key,
    required this.user,
    required this.darkMode,
    required this.locale,
    required this.onThemeChanged,
    required this.onLanguageChanged,
  });
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String query = '';
  bool favoritesOnly = false;
  bool myDiseasesOnly = false;
  Set<String> favorites = <String>{};
  Set<String> myConditionNames = <String>{};
  final ScrollController _diseaseScrollController = ScrollController();
  bool _showSearch = true;
  late final Stream<List<Map<String, dynamic>>> diseases;
  @override
  void initState() {
    super.initState();
    diseases = diseasesStream();
    _diseaseScrollController.addListener(_handleDiseaseScroll);
    _loadFavorites();
    _loadMyConditions();
    _showWelcomeOnce();
  }

  Future<void> _loadMyConditions() async {
    final user = widget.user;
    if (user == null) return;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('health')
          .doc('profile')
          .get();
      final raw = snap.data()?['conditions'];
      if (!mounted) return;
      setState(() => myConditionNames = raw is List
          ? raw.map((e) => e.toString().trim().toLowerCase()).toSet()
          : <String>{});
    } catch (_) {}
  }

  bool _belongsToMyDiseases(Map<String, dynamic> disease) {
    if (myConditionNames.isEmpty) return false;
    final name = (disease['name'] ?? '').toString().toLowerCase();
    return myConditionNames.any((condition) {
      if (condition.isEmpty) return false;
      if (name.contains(condition) || condition.contains(name)) return true;
      final aliases = <String, List<String>>{
        'السكري': ['سكر', 'السكر', 'سكري'],
        'ارتفاع ضغط الدم': ['ضغط', 'الضغط'],
        'ارتفاع الكوليسترول': ['كوليسترول', 'الكوليسترول'],
        'الارتجاع المعدي المريئي': ['ارتجاع', 'حموضة'],
        'النقرس': ['نقرس'],
        'الكبد الدهني المرتبط بالتمثيل الغذائي': ['كبد دهني', 'الكبد الدهني'],
        'أنيميا نقص الحديد': ['انيميا', 'أنيميا', 'نقص الحديد', 'حديد'],
      };
      return aliases.entries.any((entry) =>
          name.contains(entry.key) && entry.value.any(condition.contains));
    });
  }

  void _handleDiseaseScroll() {
    if (!_diseaseScrollController.hasClients) return;
    final direction = _diseaseScrollController.position.userScrollDirection;
    if (direction == ScrollDirection.reverse && _showSearch) {
      setState(() => _showSearch = false);
    } else if (direction == ScrollDirection.forward && !_showSearch) {
      setState(() => _showSearch = true);
    }
  }

  @override
  void dispose() {
    _diseaseScrollController.dispose();
    super.dispose();
  }

  String _diseaseId(Map<String, dynamic> disease) =>
      (disease['id'] ?? disease['name'] ?? '').toString();

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(
      () => favorites =
          prefs.getStringList('wellio_favorites')?.toSet() ?? <String>{},
    );
  }

  Future<void> _toggleFavorite(Map<String, dynamic> disease) async {
    final id = _diseaseId(disease);
    setState(() {
      if (!favorites.add(id)) favorites.remove(id);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('wellio_favorites', favorites.toList());
  }

  Future<void> _showWelcomeOnce() async {
    final user = widget.user;
    if (user == null) return;
    final prefs = await SharedPreferences.getInstance();
    final key = 'wellio_welcomed_${user.uid}';
    if (prefs.getBool(key) == true || !mounted) return;
    await prefs.setBool(key, true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(appText(context, 'أهلًا بيك في Wellio')),
          content: Text(
            appText(
              context,
              'تابع معلومات الأمراض وبياناتك الصحية من مكان واحد.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(appText(context, 'ابدأ')),
            ),
          ],
        ),
      );
    });
  }

  Future<void> openAuth() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AuthPage()),
    );
    if (!mounted) return;
    if (ok == true && FirebaseAuth.instance.currentUser != null) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => const HealthProfilePage()),
      );
    }
  }

  Future<void> openSettings() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsPage(
          darkMode: widget.darkMode,
          locale: widget.locale,
          onThemeChanged: widget.onThemeChanged,
          onLanguageChanged: widget.onLanguageChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final user = widget.user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wellio'),
        actions: [
          IconButton(
            tooltip: appText(context, 'الإعدادات'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: openSettings,
          ),
          if (user == null)
            IconButton(
              tooltip: appText(context, 'تسجيل الدخول'),
              icon: const Icon(Icons.account_circle_outlined),
              onPressed: openAuth,
            )
          else
            IconButton(
              tooltip: appText(context, 'بياناتي الصحية'),
              icon: CircleAvatar(
                radius: 17,
                child: Text(
                  (user.displayName?.isNotEmpty == true
                          ? user.displayName!.substring(0, 1)
                          : user.email?.isNotEmpty == true
                          ? user.email!.substring(0, 1)
                          : 'ح')
                      .toUpperCase(),
                ),
              ),
              onPressed: () {
                Navigator.push<void>(
                  context,
                  MaterialPageRoute(builder: (_) => const HealthProfilePage()),
                );
              },
            ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              UserAccountsDrawerHeader(
                accountName: Text(user?.displayName ?? 'أهلًا بيك في Wellio'),
                accountEmail: Text(user?.email ?? ''),
                currentAccountPicture: const CircleAvatar(
                  child: Icon(Icons.health_and_safety),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.home_outlined),
                title: Text(appText(context, 'الرئيسية')),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: Text(appText(context, 'الإعدادات')),
                onTap: () {
                  Navigator.pop(context);
                  openSettings();
                },
              ),
              if (user != null)
                ListTile(
                  leading: const Icon(Icons.assignment_ind_outlined),
                  title: Text(appText(context, 'بياناتي الصحية')),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const HealthProfilePage(),
                      ),
                    );
                  },
                ),
              ListTile(
                leading: Icon(user == null ? Icons.login : Icons.logout),
                title: Text(
                  appText(
                    context,
                    user == null ? 'تسجيل الدخول' : 'تسجيل الخروج',
                  ),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  if (user == null) {
                    await openAuth();
                  } else {
                    try {
                      await FirebaseAuth.instance.signOut();
                    } catch (_) {
                      if (context.mounted)
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تعذر تسجيل الخروج')),
                        );
                    }
                  }
                },
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  appText(
                    context,
                    'المعلومات للتوعية فقط ومش بديل عن استشارة الدكتور',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [scheme.primary, scheme.tertiary],
                ),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appText(context, 'أهلًا بيك 👋'),
                    style: TextStyle(color: scheme.onPrimary, fontSize: 18),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    appText(
                      context,
                      'دليلك للتغذية والتوعية مع الأمراض المزمنة',
                    ),
                    style: TextStyle(color: scheme.onPrimary),
                  ),
                ],
              ),
            ),
            // شريط البحث ثابت؛ القائمة فقط هي التي تتحرك عند السحب.
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              height: _showSearch ? 76 : 0,
              padding: _showSearch
                  ? const EdgeInsets.fromLTRB(16, 12, 16, 4)
                  : EdgeInsets.zero,
              child: _showSearch ? TextField(
                onChanged: (s) =>
                    setState(() => query = s.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: appText(context, 'ابحث عن مرض...'),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: appText(context, 'مسح البحث'),
                          icon: const Icon(Icons.clear),
                          onPressed: () => setState(() => query = ''),
                        ),
                  filled: true,
                  fillColor: scheme.surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide(color: scheme.outlineVariant),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide(color: scheme.outlineVariant),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide(color: scheme.primary, width: 2),
                  ),
                ),
              ) : null,
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 0),
              child: Row(
                children: [
                  FilterChip(
                    label: Text(appText(context, 'كل الأمراض')),
                    selected: !favoritesOnly,
                    onSelected: (_) => setState(() {
                      favoritesOnly = false;
                      myDiseasesOnly = false;
                    }),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    avatar: const Icon(Icons.person_outline, size: 18),
                    label: Text(appText(context, 'أمراضي')),
                    selected: myDiseasesOnly,
                    onSelected: myConditionNames.isEmpty
                        ? null
                        : (_) => setState(() => myDiseasesOnly = true),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    avatar: const Icon(Icons.favorite, size: 18),
                    label: Text(appText(context, 'المفضلة')),
                    selected: favoritesOnly,
                    onSelected: (_) => setState(() {
                      favoritesOnly = true;
                      myDiseasesOnly = false;
                    }),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: diseases,
                builder: (context, snapshot) {
                  if (snapshot.hasError)
                    return Center(
                      child: Text(
                        '${appText(context, 'حصل خطأ')}: ${snapshot.error}',
                      ),
                    );
                  if (!snapshot.hasData)
                    return const Center(child: CircularProgressIndicator());
                  final list = snapshot.data!
                      .where(
                        (e) =>
                            (diseaseText(context, e['name'])).toLowerCase().contains(query) &&
                            (!favoritesOnly ||
                                favorites.contains(_diseaseId(e))) &&
                            (!myDiseasesOnly || _belongsToMyDiseases(e)),
                      )
                      .toList();
                  if (list.isEmpty)
                    return Center(child: Text(appText(context, 'مفيش نتائج')));
                  return GridView.builder(
                    controller: _diseaseScrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          childAspectRatio: .86,
                        ),
                    itemBuilder: (context, index) => DiseaseCard(
                      disease: list[index],
                      isFavorite: favorites.contains(_diseaseId(list[index])),
                      onFavoriteTap: () => _toggleFavorite(list[index]),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                appText(
                  context,
                  'المعلومات للتوعية فقط ومش بديل عن استشارة الدكتور',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DiseaseCard extends StatelessWidget {
  final Map<String, dynamic> disease;
  final bool isFavorite;
  final VoidCallback onFavoriteTap;
  const DiseaseCard({
    super.key,
    required this.disease,
    required this.isFavorite,
    required this.onFavoriteTap,
  });
  @override
  Widget build(BuildContext context) {
    final color = colorFor(disease['color']?.toString());
    return Stack(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => Navigator.push<void>(
            context,
            MaterialPageRoute(
              builder: (_) => DiseaseDetailsPage(disease: disease),
            ),
          ),
          child: Card(
            margin: EdgeInsets.zero,
            elevation: 2,
            shadowColor: color.withValues(alpha: .28),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(color: color.withValues(alpha: .22)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    color.withValues(alpha: .22),
                    Theme.of(context).colorScheme.surface,
                  ],
                ),
              ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: 10, end: 8),
                  child: Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: Icon(
                      Icons.health_and_safety_outlined,
                      color: color.withValues(alpha: .75),
                      size: 20,
                    ),
                  ),
                ),
                CircleAvatar(
                  radius: 36,
                  backgroundColor: color,
                  child: Icon(iconFor(disease['icon']?.toString()),
                      color: Colors.white, size: 36),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                  child: Text(
                    diseaseText(context, disease['name']),
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      height: 1.25,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            ),
          ),
        ),
        PositionedDirectional(
          top: 2,
          end: 2,
          child: IconButton(
            tooltip: appText(
              context,
              isFavorite ? 'إزالة من المفضلة' : 'إضافة للمفضلة',
            ),
            onPressed: onFavoriteTap,
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: isFavorite ? Colors.red : null,
            ),
          ),
        ),
      ],
    );
  }
}

List<dynamic> safeItems(dynamic v) => v is List ? v : [];

class DiseaseDetailsPage extends StatelessWidget {
  final Map<String, dynamic> disease;
  const DiseaseDetailsPage({super.key, required this.disease});

  Future<void> _copyDisease(BuildContext context) async {
    final name = diseaseText(context, disease['name']);
    final about = diseaseText(context, disease['about']);
    final tips = diseaseItems(context, disease['tips']).join('\n• ');
    await Clipboard.setData(ClipboardData(
      text: '$name\n\n$about\n\n${appText(context, 'نصائح')}:\n• $tips',
    ));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(appText(context, 'تم نسخ ملخص المرض'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = colorFor(disease['color']?.toString());
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: color,
          foregroundColor: Colors.white,
          title: Text(diseaseText(context, disease['name'])),
          actions: [
            IconButton(
              tooltip: appText(context, 'مشاركة المرض'),
              icon: const Icon(Icons.share_outlined),
              onPressed: () => _copyDisease(context),
            ),
          ],
          bottom: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            isScrollable: true,
            tabs: [
              Tab(text: appText(context, 'نظرة عامة')),
              Tab(text: appText(context, 'اختيارات الطعام')),
              Tab(text: appText(context, 'نصائح يومية')),
              Tab(text: appText(context, 'متى أراجع الطبيب؟')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _DiseaseOverview(disease: disease, color: color),
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _FoodBanner(),
                FoodSection(
                  title: 'اختيارات مناسبة عمومًا',
                  items: diseaseItems(context, disease['foods_allowed']),
                  color: Colors.green,
                  icon: Icons.check_circle,
                  kind: FoodKind.better,
                ),
                FoodSection(
                  title: 'راقب تأثيرها أو قللها',
                  items: diseaseItems(context, disease['foods_limited']),
                  color: Colors.orange,
                  icon: Icons.tune,
                  kind: FoodKind.watch,
                ),
                FoodSection(
                  title: diseaseText(context, disease['foods_avoid_title'] ?? 'قلل منها حسب حالتك'),
                  items: diseaseItems(context, disease['foods_avoid']),
                  color: Colors.red,
                  icon: Icons.info_outline,
                  kind: FoodKind.lessOften,
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      appText(
                        context,
                        'استجابة الأشخاص للأطعمة تختلف. لا تمنع مجموعة غذائية كاملة ولا تغيّر علاجك اعتمادًا على هذه القائمة؛ راجع طبيبك أو أخصائي التغذية.',
                      ),
                    ),
                  ),
                ),
              ],
            ),
            ItemList(
              items: diseaseItems(context, disease['tips']),
              icon: Icons.check_circle,
              color: Colors.green,
            ),
            ItemList(
              items: diseaseItems(context, disease['see_doctor']),
              icon: Icons.warning_amber_rounded,
              color: Colors.red,
              header: 'اطلب تقييمًا طبيًا عند ظهور العلامات التالية. وفي الحالات الشديدة أو المفاجئة توجّه للطوارئ:',
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Text(
              appText(
                context,
                'معلومات تثقيفية عامة وليست تشخيصًا أو بديلًا عن الطبيب.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
      ),
    );
  }
}

class _DiseaseOverview extends StatelessWidget {
  final Map<String, dynamic> disease;
  final Color color;
  const _DiseaseOverview({required this.disease, required this.color});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: .18),
              color.withValues(alpha: .06),
            ],
          ),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                  child: Icon(iconFor(disease['icon']?.toString())),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    diseaseText(context, disease['name'] ?? 'معلومات صحية'),
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              diseaseText(context, disease['about']),
              style: const TextStyle(height: 1.65, fontSize: 16),
            ),
          ],
        ),
      ),
      if (safeItems(disease['symptoms']).isNotEmpty)
        _OverviewList(
          title: 'أعراض شائعة',
          items: diseaseItems(context, disease['symptoms']),
          icon: Icons.monitor_heart_outlined,
          color: Colors.deepOrange,
        ),
      if (safeItems(disease['daily_care']).isNotEmpty)
        _OverviewList(
          title: 'المتابعة والرعاية',
          items: diseaseItems(context, disease['daily_care']),
          icon: Icons.fact_check_outlined,
          color: Colors.teal,
        ),
      if ((disease['source'] ?? '').toString().isNotEmpty)
        Card(
          child: ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: const Text('مصدر للمعلومات'),
            subtitle: Text((disease['source'] ?? '').toString()),
          ),
        ),
    ],
  );
}

class _OverviewList extends StatelessWidget {
  final String title;
  final List<dynamic> items;
  final IconData icon;
  final Color color;
  const _OverviewList({
    required this.title,
    required this.items,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(top: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Text(
                appText(context, title),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.circle, size: 8, color: color),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.toString(),
                      style: const TextStyle(height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

class _FoodBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 14),
    color: Theme.of(context).colorScheme.primaryContainer,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const Text('🥦  🥗  🐟', style: TextStyle(fontSize: 29)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              appText(
                context,
                'أمثلة مرئية لاختيارات الطعام. الكمية المناسبة تختلف حسب حالتك وخطة طبيبك.',
              ),
              style: const TextStyle(height: 1.4),
            ),
          ),
        ],
      ),
    ),
  );
}

enum FoodKind { better, watch, lessOften }

class FoodSection extends StatelessWidget {
  final String title;
  final List<dynamic> items;
  final Color color;
  final IconData icon;
  final FoodKind kind;
  const FoodSection({
    super.key,
    required this.title,
    required this.items,
    required this.color,
    required this.icon,
    required this.kind,
  });

  IconData _foodIcon(String value) {
    final s = value.toLowerCase();
    if (s.contains('خضار') || s.contains('ورقي') || s.contains('بروكلي'))
      return Icons.eco;
    if (s.contains('فاكه') || s.contains('تفاح') || s.contains('موز'))
      return Icons.apple;
    if (s.contains('سمك') || s.contains('سردين') || s.contains('تونة'))
      return Icons.set_meal;
    if (s.contains('شوفان') || s.contains('حبوب') || s.contains('أرز'))
      return Icons.rice_bowl;
    if (s.contains('بقول') ||
        s.contains('عدس') ||
        s.contains('فول') ||
        s.contains('فاصوليا'))
      return Icons.grass;
    if (s.contains('لحوم') || s.contains('لحم') || s.contains('كبد'))
      return Icons.restaurant;
    if (s.contains('شاي') || s.contains('قهوة')) return Icons.local_cafe;
    if (s.contains('مشروب') || s.contains('عصير') || s.contains('غازية'))
      return Icons.local_drink;
    if (s.contains('حلويات') || s.contains('سكر') || s.contains('كيك'))
      return Icons.cake;
    if (s.contains('مقلي') || s.contains('شيبسي') || s.contains('بطاط'))
      return Icons.fastfood;
    if (s.contains('لبن') || s.contains('زبادي') || s.contains('جبنة'))
      return Icons.local_drink;
    if (s.contains('مكسرات')) return Icons.grass;
    return kind == FoodKind.better ? Icons.eco : Icons.restaurant;
  }

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 14),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  appText(context, title),
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Text(
              appText(
                context,
                'لا توجد أطعمة محددة في هذه الفئة؛ لا يعني ذلك أن هناك طعامًا ممنوعًا للجميع.',
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth > 420 ? 3 : 2;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.35,
                  ),
                  itemBuilder: (context, index) {
                    final item = items[index].toString();
                    return Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: .09),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: .16),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _foodIcon(item),
                              size: 29,
                              color: color,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12, height: 1.2),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
        ],
      ),
    ),
  );
}

class ItemList extends StatelessWidget {
  final List<dynamic> items;
  final IconData icon;
  final Color color;
  final String? header;
  const ItemList({
    super.key,
    required this.items,
    required this.icon,
    required this.color,
    this.header,
  });
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      if (header != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            appText(context, header!),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      for (final item in items)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 12),
                Expanded(child: Text('$item')),
              ],
            ),
          ),
        ),
    ],
  );
}
