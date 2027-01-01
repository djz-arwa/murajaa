import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const surahs = 'الفاتحة،البقرة،آل عمران،النساء،المائدة،الأنعام،الأعراف،الأنفال،التوبة،يونس،هود،يوسف،الرعد،إبراهيم،الحجر،النحل،الإسراء،الكهف،مريم،طه،الأنبياء،الحج،المؤمنون،النور،الفرقان،الشعراء،النمل،القصص،العنكبوت،الروم،لقمان،السجدة،الأحزاب،سبأ،فاطر،يس،الصافات،ص،الزمر،غافر،فصلت،الشورى،الزخرف،الدخان،الجاثية،الأحقاف،محمد،الفتح،الحجرات،ق،الذاريات،الطور،النجم،القمر،الرحمن،الواقعة،الحديد،المجادلة،الحشر،الممتحنة،الصف،الجمعة،المنافقون،التغابن،الطلاق،التحريم،الملك،القلم،الحاقة،المعارج،نوح،الجن،المزمل،المدثر،القيامة،الإنسان،المرسلات،النبأ،النازعات،عبس،التكوير،الانفطار،المطففين،الانشقاق،البروج،الطارق،الأعلى،الغاشية،الفجر،البلد،الشمس،الليل،الضحى،الشرح،التين،العلق،القدر،البينة،الزلزلة،العاديات،القارعة،التكاثر،العصر،الهمزة،الفيل،قريش،الماعون،الكوثر،الكافرون،النصر،المسد،الإخلاص،الفلق،الناس';

/// فترات المراجعة بالأيام
const intervals = [1, 3, 7, 14, 30];

int today() {
  final n = DateTime.now();
  return DateTime.utc(n.year, n.month, n.day).millisecondsSinceEpoch ~/ 86400000;
}

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});

  ThemeData theme(Brightness b) => ThemeData(
        colorSchemeSeed: const Color(0xFF1F5C4A),
        brightness: b,
      );

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'مراجع الحفظ',
        debugShowCheckedModeBanner: false,
        theme: theme(Brightness.light),
        darkTheme: theme(Brightness.dark),
        builder: (_, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const Home(),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  /// رقم السورة -> [المستوى، يوم المراجعة القادمة]
  Map<int, List<int>> items = {};
  SharedPreferences? prefs;
  int tab = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = jsonDecode(p.getString('items') ?? '{}') as Map<String, dynamic>;
    setState(() {
      prefs = p;
      items = raw.map((k, v) => MapEntry(int.parse(k), List<int>.from(v)));
    });
  }

  void update(VoidCallback change) {
    setState(change);
    prefs!.setString(
        'items', jsonEncode(items.map((k, v) => MapEntry('$k', v))));
  }

  /// step: ‏1 متقن، 0 متوسط، ‏-1 ضعيف
  void rate(int i, int step) => update(() {
        var level = items[i]![0];
        if (step == 1) level = (level + 1).clamp(0, intervals.length - 1);
        if (step == 0) level = level.clamp(0, intervals.length - 1);
        if (step == -1) level = 0;
        items[i] = [level, today() + intervals[level]];
      });

  Widget reviewPage() {
    final due = items.keys.where((i) => items[i]![1] <= today()).toList()
      ..sort();
    if (due.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            items.isEmpty
                ? 'اختر السور التي تحفظها من تبويب «محفوظي»'
                : 'أتممت ورد اليوم، بارك الله فيك',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20),
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        for (final i in due)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                Text('سورة ${surahs.split('،')[i]}',
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton(
                      onPressed: () => rate(i, 1), child: const Text('متقن')),
                  FilledButton.tonal(
                      onPressed: () => rate(i, 0), child: const Text('متوسط')),
                  OutlinedButton(
                      onPressed: () => rate(i, -1), child: const Text('ضعيف')),
                ]),
              ]),
            ),
          ),
      ],
    );
  }

  Widget memorizedPage() {
    final names = surahs.split('،');
    return ListView.builder(
      itemCount: names.length,
      itemBuilder: (_, i) => CheckboxListTile(
        title: Text('${i + 1}. ${names[i]}'),
        value: items.containsKey(i),
        onChanged: (v) => update(() {
          if (v == true) {
            items[i] = [-1, today()];
          } else {
            items.remove(i);
          }
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مراجع الحفظ'), centerTitle: true),
        body: prefs == null
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: tab == 0 ? reviewPage() : memorizedPage(),
                ),
              ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (t) => setState(() => tab = t),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.today), label: 'ورد اليوم'),
            NavigationDestination(icon: Icon(Icons.menu_book), label: 'محفوظي'),
          ],
        ),
      );
}
