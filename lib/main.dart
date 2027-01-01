import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

final surahs = 'الفاتحة،البقرة،آل عمران،النساء،المائدة،الأنعام،الأعراف،الأنفال،التوبة،يونس،هود،يوسف،الرعد،إبراهيم،الحجر،النحل،الإسراء،الكهف،مريم،طه،الأنبياء،الحج،المؤمنون،النور،الفرقان،الشعراء،النمل،القصص،العنكبوت،الروم،لقمان،السجدة،الأحزاب،سبأ،فاطر،يس،الصافات،ص،الزمر،غافر،فصلت،الشورى،الزخرف،الدخان،الجاثية،الأحقاف،محمد،الفتح،الحجرات،ق،الذاريات،الطور،النجم،القمر،الرحمن،الواقعة،الحديد،المجادلة،الحشر،الممتحنة،الصف،الجمعة،المنافقون،التغابن،الطلاق،التحريم،الملك،القلم،الحاقة،المعارج،نوح،الجن،المزمل،المدثر،القيامة،الإنسان،المرسلات،النبأ،النازعات،عبس،التكوير،الانفطار،المطففين،الانشقاق،البروج،الطارق،الأعلى،الغاشية،الفجر،البلد،الشمس،الليل،الضحى،الشرح،التين،العلق،القدر،البينة،الزلزلة،العاديات،القارعة،التكاثر،العصر،الهمزة،الفيل،قريش،الماعون،الكوثر،الكافرون،النصر،المسد،الإخلاص،الفلق،الناس'
    .split('،');

const intervals = [1, 3, 7, 14, 30];

int today() {
  final n = DateTime.now();
  return DateTime.utc(n.year, n.month, n.day).millisecondsSinceEpoch ~/ 86400000;
}

/// step: 1 متقن، 0 متوسط، -1 ضعيف
int nextLevel(int level, int step) => step < 0
    ? 0
    : (level + step).clamp(0, intervals.length - 1).toInt();

String after(int d) => d <= 1
    ? 'غداً'
    : d == 2
        ? 'بعد يومين'
        : d <= 10
            ? 'بعد $d أيام'
            : 'بعد $d يوماً';

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});

  ThemeData theme(Brightness b) =>
      ThemeData(colorSchemeSeed: const Color(0xFF0F6B52), brightness: b);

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
  int tab = 0, streak = 0, last = 0, done = 0;
  String query = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Map<int, List<int>> decode(String raw) =>
      (jsonDecode(raw) as Map<String, dynamic>).map((k, v) {
        final i = int.parse(k);
        final l = List<int>.from(v);
        if (i < 0 || i >= surahs.length || l.length != 2) {
          throw const FormatException();
        }
        return MapEntry(i, l);
      });

  String encode() => jsonEncode(items.map((k, v) => MapEntry('$k', v)));

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      prefs = p;
      items = decode(p.getString('items') ?? '{}');
      streak = p.getInt('streak') ?? 0;
      last = p.getInt('last') ?? 0;
      done = p.getInt('done') ?? 0;
    });
  }

  void update(VoidCallback change) {
    setState(change);
    prefs!.setString('items', encode());
    prefs!.setInt('streak', streak);
    prefs!.setInt('last', last);
    prefs!.setInt('done', done);
  }

  void say(String text, [VoidCallback? undo]) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 3),
        action: undo == null
            ? null
            : SnackBarAction(label: 'تراجع', onPressed: undo),
      ));
  }

  void rate(int i, int step) {
    final old = List<int>.from(items[i]!);
    final before = [streak, last, done];
    final level = nextLevel(old[0], step);
    update(() {
      if (last != today()) {
        streak = last == today() - 1 ? streak + 1 : 1;
        done = 0;
        last = today();
      }
      done++;
      items[i] = [level, today() + intervals[level]];
    });
    say('مراجعة ${surahs[i]} ${after(intervals[level])}', () {
      update(() {
        items[i] = old;
        streak = before[0];
        last = before[1];
        done = before[2];
      });
    });
  }

  Widget stat(String value, String label) => Expanded(
        child: Column(children: [
          Text(value,
              style:
                  const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          Text(label, textAlign: TextAlign.center),
        ]),
      );

  Widget reviewPage() {
    // الأضعف ثم الأقدم أولاً
    final due = items.keys.where((i) => items[i]![1] <= today()).toList()
      ..sort((a, b) {
        final c = items[a]![0].compareTo(items[b]![0]);
        return c != 0 ? c : items[a]![1].compareTo(items[b]![1]);
      });
    final later = items.keys.where((i) => items[i]![1] > today()).toList()
      ..sort((a, b) => items[a]![1].compareTo(items[b]![1]));
    final doneNow = last == today() ? done : 0;
    final total = doneNow + due.length;
    final colors = Theme.of(context).colorScheme;

    return ListView(padding: const EdgeInsets.all(12), children: [
      Card(
        color: colors.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            Row(children: [
              stat('${due.length}', 'ورد اليوم'),
              stat('${last >= today() - 1 ? streak : 0}', 'أيام متتالية'),
              stat('${items.length}', 'سور محفوظة'),
            ]),
            const SizedBox(height: 16),
            LinearProgressIndicator(
                value: total == 0 ? 0 : doneNow / total, minHeight: 8),
          ]),
        ),
      ),
      if (due.isEmpty)
        Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            items.isEmpty
                ? 'ابدئي باختيار ما تحفظينه من تبويب «محفوظي»'
                : 'أتممتِ ورد اليوم، بارك الله فيكِ',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20),
          ),
        ),
      for (final i in due)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Text('سورة ${surahs[i]}',
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.bold)),
              const Text('استظهريها من حفظك ثم قيّمي'),
              const SizedBox(height: 12),
              Row(children: [
                for (final r in const [
                  [1, 'متقن'],
                  [0, 'متوسط'],
                  [-1, 'ضعيف']
                ])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FilledButton.tonal(
                        onPressed: () => rate(i, r[0] as int),
                        child: Text(
                            '${r[1]}\n${after(intervals[nextLevel(items[i]![0], r[0] as int)])}',
                            textAlign: TextAlign.center),
                      ),
                    ),
                  ),
              ]),
            ]),
          ),
        ),
      if (later.isNotEmpty)
        ExpansionTile(title: const Text('المراجعات القادمة'), children: [
          for (final i in later)
            ListTile(
              title: Text(surahs[i]),
              trailing: Text(after(items[i]![1] - today())),
            ),
        ]),
    ]);
  }

  Widget memorizedPage() {
    final shown = [
      for (var i = 0; i < surahs.length; i++)
        if (surahs[i].contains(query.trim())) i
    ];
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: TextFormField(
          initialValue: query,
          decoration: const InputDecoration(
              hintText: 'ابحثي عن سورة',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder()),
          onChanged: (v) => setState(() => query = v),
        ),
      ),
      TextButton(
        onPressed: () => update(() {
          for (var i = 77; i < surahs.length; i++) {
            items.putIfAbsent(i, () => [-1, today()]);
          }
        }),
        child: const Text('إضافة جزء عمّ كاملاً'),
      ),
      Expanded(
        child: ListView(children: [
          for (final i in shown)
            CheckboxListTile(
              title: Text('${i + 1}. ${surahs[i]}'),
              value: items.containsKey(i),
              onChanged: (v) => update(() {
                if (v == true) {
                  items[i] = [-1, today()];
                } else {
                  items.remove(i);
                }
              }),
            ),
        ]),
      ),
    ]);
  }

  Future<void> backup(String choice) async {
    if (choice == 'copy') {
      await Clipboard.setData(ClipboardData(text: encode()));
      if (mounted) say('نُسخت بياناتك، احفظيها في رسالة أو ملاحظة');
      return;
    }
    final data = await Clipboard.getData('text/plain');
    if (!mounted) return;
    try {
      final restored = decode(data!.text!);
      final old = items;
      update(() => items = restored);
      say('تمت الاستعادة', () => update(() => items = old));
    } catch (_) {
      say('انسخي نص النسخة الاحتياطية أولاً ثم أعيدي المحاولة');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('مراجع الحفظ'),
          centerTitle: true,
          actions: [
            if (prefs != null)
              PopupMenuButton<String>(
                onSelected: backup,
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'copy', child: Text('نسخ احتياطي')),
                  PopupMenuItem(value: 'paste', child: Text('استعادة')),
                ],
              ),
          ],
        ),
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
