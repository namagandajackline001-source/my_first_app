import 'package:flutter/material.dart';

void main() => runApp(const MyApp());

const plum = Color(0xFF5B2A86);
const marigold = Color(0xFFFFB627);

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  ThemeData theme(Brightness b) => ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: plum, brightness: b),
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'My Day',
    debugShowCheckedModeBanner: false,
    theme: theme(Brightness.light),
    darkTheme: theme(Brightness.dark),
    home: const HomePage(),
  );
}

class Task {
  Task(this.title);
  final String title;
  bool done = false;
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final tasks = <Task>[];
  final input = TextEditingController();

  void addTask() {
    final text = input.text.trim();
    if (text.isEmpty) return;
    setState(() => tasks.add(Task(text)));
    input.clear();
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Widget header() {
    final done = tasks.where((t) => t.done).length;
    final message = tasks.isEmpty
        ? 'What will you do today?'
        : done == tasks.length
        ? 'All done. Well done! 🎉'
        : '$done of ${tasks.length} done';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: plum,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('My Day',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 36,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(message,
              style: const TextStyle(color: Colors.white, fontSize: 16)),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: tasks.isEmpty ? 0 : done / tasks.length,
            minHeight: 10,
            borderRadius: BorderRadius.circular(10),
            color: marigold,
            backgroundColor: Colors.white24,
          ),
        ],
      ),
    );
  }

  Widget taskTile(Task task) => Card(
    child: CheckboxListTile(
      controlAffinity: ListTileControlAffinity.leading,
      value: task.done,
      onChanged: (v) => setState(() => task.done = v ?? false),
      title: Text(
        task.title,
        style: TextStyle(
          decoration: task.done ? TextDecoration.lineThrough : null,
        ),
      ),
      secondary: IconButton(
        tooltip: 'Delete task',
        icon: const Icon(Icons.delete_outline),
        onPressed: () => setState(() => tasks.remove(task)),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        // Keeps the app comfortable to read on wide screens
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Expanded(
                  // Header scrolls with the list, so small screens fit
                  child: ListView(
                    children: [
                      header(),
                      const SizedBox(height: 12),
                      if (tasks.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Text(
                            'No tasks yet. Type one below and press +',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      for (final task in tasks) taskTile(task),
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
                          labelText: 'New task',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Add task',
                      iconSize: 30,
                      onPressed: addTask,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}