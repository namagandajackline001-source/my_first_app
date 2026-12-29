import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MyApp());

const plum = Color(0xFF5B2A86);
const marigold = Color(0xFFFFB627);
const moods = ['😞', '😕', '🙂', '😊', '🤩'];
const weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String keyOf(DateTime d) => d.toString().substring(0, 10);
DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime shift(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);
String label(DateTime d) => '${weekDays[d.weekday - 1]} ${d.day}/${d.month}';
Map<String, dynamic> blank() => {'tasks': <dynamic>[], 'note': ''};
int doneIn(List tasks) => tasks.where((t) => t['done'] == true).length;

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  ThemeData theme(Brightness b) => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: plum, brightness: b));

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'My Day',
    debugShowCheckedModeBanner: false,
    theme: theme(Brightness.light),
    darkTheme: theme(Brightness.dark),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final input = TextEditingController();
  Map<String, dynamic> days = {};
  SharedPreferences? prefs;
  DateTime today = dayOnly(DateTime.now());
  DateTime selected = dayOnly(DateTime.now());
  int tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) load();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    final now = dayOnly(DateTime.now());
    if (prefs == null) {
      days = jsonDecode(p.getString('days') ?? '{}');
      // Bring over tasks saved by the earlier version
      final old = p.getString('tasks');
      final oldDate = p.getString('date');
      if (days.isEmpty && old != null && oldDate != null) {
        days[oldDate] = blank()..['tasks'] = jsonDecode(old);
      }
    }
    // A new day starts with your latest routine, unticked
    if (!days.containsKey(keyOf(now))) {
      final earlier = days.keys
          .where((k) => k.compareTo(keyOf(now)) < 0)
          .toList()
        ..sort();
      final routine = earlier.isEmpty ? [] : days[earlier.last]['tasks'];
      days[keyOf(now)] = blank()
        ..['tasks'] = [
          for (final t in routine) {'title': t['title'], 'done': false}
        ];
    }
    setState(() {
      if (selected == today) selected = now;
      today = now;
      prefs = p;
    });
    save();
  }

  void save() => prefs?.setString('days', jsonEncode(days));

  void edit(void Function(Map<String, dynamic> day) action) {
    setState(() => action(days.putIfAbsent(keyOf(selected), blank)));
    save();
  }

  void addTask() {
    final text = input.text.trim();
    if (text.isEmpty) return;
    edit((day) => day['tasks'].add({'title': text, 'done': false}));
    input.clear();
  }

  Future<void> pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selected,
      firstDate: DateTime(2020),
      lastDate: today,
    );
    if (date != null) setState(() => selected = date);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    input.dispose();
    super.dispose();
  }

  Widget header(String title, String subtitle, double value) => Container(
    padding: const EdgeInsets.all(20),
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
        color: plum, borderRadius: BorderRadius.circular(28)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w800)),
        Text(subtitle,
            style: const TextStyle(color: Colors.white, fontSize: 16)),
        const SizedBox(height: 14),
        LinearProgressIndicator(
          value: value,
          minHeight: 10,
          borderRadius: BorderRadius.circular(10),
          color: marigold,
          backgroundColor: Colors.white24,
        ),
      ],
    ),
  );

  Widget arrows(int step, String text) => Row(
    children: [
      IconButton(
        tooltip: 'Go back',
        icon: const Icon(Icons.chevron_left),
        onPressed: () =>
            setState(() => selected = shift(selected, -step)),
      ),
      Expanded(
        child: TextButton.icon(
          onPressed: pickDate,
          icon: const Icon(Icons.calendar_month),
          label: Text(text),
        ),
      ),
      IconButton(
        tooltip: 'Go forward',
        icon: const Icon(Icons.chevron_right),
        onPressed: selected == today
            ? null
            : () => setState(() {
          final next = shift(selected, step);
          selected = next.isAfter(today) ? today : next;
        }),
      ),
    ],
  );

  Widget dayView() {
    final day = days[keyOf(selected)] ?? blank();
    final List tasks = day['tasks'];
    final done = doneIn(tasks);
    return Column(
      children: [
        Expanded(
          child: ListView(
            children: [
              arrows(1, selected == today ? 'Today' : label(selected)),
              header(
                  'My Day',
                  tasks.isEmpty
                      ? 'No tasks recorded'
                      : '$done of ${tasks.length} done',
                  tasks.isEmpty ? 0 : done / tasks.length),
              for (final task in tasks)
                Card(
                  child: CheckboxListTile(
                    controlAffinity: ListTileControlAffinity.leading,
                    value: task['done'] == true,
                    onChanged: (v) => edit((_) => task['done'] = v),
                    title: Text(task['title']),
                    secondary: IconButton(
                      tooltip: 'Delete task',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => edit((d) => d['tasks'].remove(task)),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              const Text('How was your day?',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (var i = 0; i < moods.length; i++)
                    ChoiceChip(
                      label: Text(moods[i],
                          style: const TextStyle(fontSize: 22)),
                      selected: day['mood'] == i,
                      onSelected: (_) => edit((d) => d['mood'] = i),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: ValueKey(keyOf(selected)),
                initialValue: day['note'],
                maxLines: 3,
                onChanged: (v) => edit((d) => d['note'] = v),
                decoration: const InputDecoration(
                    hintText: 'What went well? What was hard?',
                    border: OutlineInputBorder()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: input,
                onSubmitted: (_) => addTask(),
                decoration: const InputDecoration(
                    labelText: 'New task', border: OutlineInputBorder()),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
                tooltip: 'Add task',
                onPressed: addTask,
                icon: const Icon(Icons.add)),
          ],
        ),
      ],
    );
  }

  Widget weekView() {
    final week = [for (var i = 6; i >= 0; i--) shift(selected, -i)];
    var done = 0, total = 0, best = 0;
    String bestDay = '';
    for (final date in week) {
      final List tasks = days[keyOf(date)]?['tasks'] ?? [];
      final count = doneIn(tasks);
      done += count;
      total += tasks.length;
      if (count > best) {
        best = count;
        bestDay = label(date);
      }
    }
    final rate = total == 0 ? 0.0 : done / total;
    final advice = total == 0
        ? 'Add tasks to see your insights.'
        : rate >= 0.8
        ? 'Excellent week. Keep it up! 🌟'
        : rate >= 0.5
        ? 'Good progress. You are building a habit. 💪'
        : 'Start small: choose one task to finish first. 🌱';

    return ListView(
      children: [
        arrows(7, '${label(week.first)} to ${label(week.last)}'),
        header('${(rate * 100).round()}%', '$done of $total tasks done', rate),
        Text(advice, style: const TextStyle(fontSize: 16)),
        if (best > 0) Text('Best day: $bestDay with $best done'),
        const SizedBox(height: 8),
        for (final date in week) dayRow(date),
      ],
    );
  }

  Widget dayRow(DateTime date) {
    final day = days[keyOf(date)] ?? blank();
    final List tasks = day['tasks'];
    final int? mood = day['mood'];
    final count = doneIn(tasks);
    return Card(
      child: ListTile(
        onTap: () => setState(() {
          selected = date;
          tab = 0;
        }),
        leading: Text(mood == null ? '▫️' : moods[mood],
            style: const TextStyle(fontSize: 24)),
        title: Text('${label(date)}: $count of ${tasks.length}'),
        subtitle: LinearProgressIndicator(
            value: tasks.isEmpty ? 0 : count / tasks.length,
            color: marigold),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: prefs == null
                ? const Center(child: CircularProgressIndicator())
                : tab == 0
                ? dayView()
                : weekView(),
          ),
        ),
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab,
      onDestinationSelected: (i) => setState(() => tab = i),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.today), label: 'Day'),
        NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Week'),
      ],
    ),
  );
}