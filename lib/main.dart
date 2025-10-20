import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(TaskApp());
}

enum Priority { low, medium, high }

extension PriorityExt on Priority {
  String get label {
    switch (this) {
      case Priority.high:
        return 'High';
      case Priority.medium:
        return 'Medium';
      case Priority.low:
      default:
        return 'Low';
    }
  }

  static Priority fromString(String s) {
    switch (s.toLowerCase()) {
      case 'high':
        return Priority.high;
      case 'medium':
        return Priority.medium;
      case 'low':
      default:
        return Priority.low;
    }
  }
}

class Task {
  String name;
  bool done;
  Priority priority;

  Task({
    required this.name,
    this.done = false,
    this.priority = Priority.medium,
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      name: json['name'] ?? '',
      done: json['done'] ?? false,
      priority: PriorityExt.fromString(json['priority'] ?? 'medium'),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'done': done,
        'priority': priority.label,
      };
}

class TaskApp extends StatefulWidget {
  @override
  State<TaskApp> createState() => _TaskAppState();
}

class _TaskAppState extends State<TaskApp> {
  ThemeMode _themeMode = ThemeMode.light;

  // Gold and Blue color scheme
  final Color gold = Color(0xFFFFC107);
  final Color deepBlue = Color(0xFF1565C0);

  @override
  Widget build(BuildContext context) {
    final light = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: deepBlue,
    brightness: Brightness.light,
    primary: deepBlue,
    secondary: gold,
  ),
  useMaterial3: true,
  appBarTheme: AppBarTheme(backgroundColor: deepBlue),
  floatingActionButtonTheme:
      FloatingActionButtonThemeData(backgroundColor: gold),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(backgroundColor: deepBlue),
  ),
);

final dark = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: gold,
    brightness: Brightness.dark,
    primary: gold,
    secondary: deepBlue,
  ),
  useMaterial3: true,
  appBarTheme: AppBarTheme(backgroundColor: Colors.black87),
  floatingActionButtonTheme:
      FloatingActionButtonThemeData(backgroundColor: deepBlue),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(backgroundColor: gold),
  ),
);


    return MaterialApp(
      title: 'Task Manager',
      theme: light,
      darkTheme: dark,
      themeMode: _themeMode,
      home: TaskListScreen(
        onToggleTheme: () {
          setState(() {
            _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
          });
        },
        gold: gold,
        deepBlue: deepBlue,
        isDarkMode: _themeMode == ThemeMode.dark,
      ),
    );
  }
}

class TaskListScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final Color gold;
  final Color deepBlue;
  final bool isDarkMode;

  TaskListScreen({
    required this.onToggleTheme,
    required this.gold,
    required this.deepBlue,
    required this.isDarkMode,
  });

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final TextEditingController _controller = TextEditingController();
  Priority _selectedPriority = Priority.medium;
  List<Task> _tasks = [];
  late SharedPreferences _prefs;

  static const String tasksKey = 'tasks_v1';

  @override
  void initState() {
    super.initState();
    _loadPrefsAndTasks();
  }

  Future<void> _loadPrefsAndTasks() async {
    _prefs = await SharedPreferences.getInstance();
    final String? jsonString = _prefs.getString(tasksKey);
    if (jsonString != null) {
      try {
        final List<dynamic> decoded = json.decode(jsonString);
        _tasks = decoded.map((e) => Task.fromJson(e as Map<String, dynamic>)).toList();
      } catch (e) {
        _tasks = [];
      }
    } else {
      _tasks = [];
    }
    _sortTasks();
    setState(() {});
  }

  Future<void> _saveTasks() async {
    final String jsonString = json.encode(_tasks.map((t) => t.toJson()).toList());
    await _prefs.setString(tasksKey, jsonString);
  }

  void _addTask() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    setState(() {
      _tasks.add(Task(name: name, priority: _selectedPriority, done: false));
      _controller.clear();
      _selectedPriority = Priority.medium;
      _sortTasks();
      _saveTasks();
    });
  }

  void _toggleDone(int index, bool? value) {
    if (value == null) return;
    setState(() {
      _tasks[index].done = value;
      _saveTasks();
    });
  }

  void _deleteTask(int index) {
    setState(() {
      _tasks.removeAt(index);
      _saveTasks();
    });
  }

  void _changePriority(int index, Priority newPriority) {
    setState(() {
      _tasks[index].priority = newPriority;
      _sortTasks();
      _saveTasks();
    });
  }

  void _sortTasks() {
    _tasks.sort((a, b) {
      // Higher priority first
      int pA = _priorityRank(a.priority);
      int pB = _priorityRank(b.priority);
      if (pA != pB) return pB.compareTo(pA); // descending
      // Optional: keep undone above done at same priority (so unfinished tasks are more visible)
      if (a.done != b.done) return (a.done ? 1 : 0).compareTo(b.done ? 1 : 0);
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
  }

  int _priorityRank(Priority p) {
    switch (p) {
      case Priority.high:
        return 3;
      case Priority.medium:
        return 2;
      case Priority.low:
      default:
        return 1;
    }
  }

  Widget _priorityChip(Priority p) {
    Color bg;
    switch (p) {
      case Priority.high:
        bg = Colors.redAccent;
        break;
      case Priority.medium:
        bg = Colors.orangeAccent;
        break;
      case Priority.low:
      default:
        bg = Colors.greenAccent;
        break;
    }
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
      child: Text(p.label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('Task Manager'),
        actions: [
          IconButton(
            icon: Icon(widget.isDarkMode ? Icons.wb_sunny : Icons.nights_stay),
            tooltip: 'Toggle theme',
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            // Input row
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      labelText: 'New task',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _addTask(),
                  ),
                ),
                SizedBox(width: 8),
                // Priority dropdown for new task
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: theme.dividerColor)),
                  child: DropdownButton<Priority>(
                    value: _selectedPriority,
                    underline: SizedBox(),
                    items: Priority.values
                        .map((p) => DropdownMenuItem(value: p, child: Text(p.label)))
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _selectedPriority = v);
                    },
                  ),
                ),
                SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _addTask,
                  child: Text('Add'),
                ),
              ],
            ),
            SizedBox(height: 12),
            // Stats row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Tasks: ${_tasks.length}'),
                Text('Completed: ${_tasks.where((t) => t.done).length}'),
              ],
            ),
            SizedBox(height: 12),
            Expanded(
              child: _tasks.isEmpty
                  ? Center(child: Text('No tasks yet — add one!'))
                  : ListView.separated(
                      itemCount: _tasks.length,
                      separatorBuilder: (_, __) => Divider(),
                      itemBuilder: (context, index) {
                        final task = _tasks[index];
                        return ListTile(
                          leading: Checkbox(
                            value: task.done,
                            onChanged: (v) => _toggleDone(index, v),
                          ),
                          title: Text(
                            task.name,
                            style: TextStyle(decoration: task.done ? TextDecoration.lineThrough : TextDecoration.none),
                          ),
                          subtitle: Row(
                            children: [
                              _priorityChip(task.priority),
                              SizedBox(width: 8),
                              // allow priority change inline
                              Text(''),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // inline priority selector
                              DropdownButton<Priority>(
                                value: task.priority,
                                underline: SizedBox(),
                                items: Priority.values
                                    .map((p) => DropdownMenuItem(
                                          value: p,
                                          child: Text(p.label),
                                        ))
                                    .toList(),
                                onChanged: (newP) {
                                  if (newP == null) return;
                                  _changePriority(index, newP);
                                },
                              ),
                              IconButton(
                                icon: Icon(Icons.delete),
                                onPressed: () => _confirmDelete(index),
                                tooltip: 'Delete task',
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showClearCompletedDialog,
        child: Icon(Icons.cleaning_services),
        tooltip: 'Clear completed',
      ),
    );
  }

  void _confirmDelete(int index) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Delete task?'),
        content: Text('Delete "${_tasks[index].name}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel')),
          TextButton(
            onPressed: () {
              _deleteTask(index);
              Navigator.pop(context);
            },
            child: Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showClearCompletedDialog() {
    final completedCount = _tasks.where((t) => t.done).length;
    if (completedCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No completed tasks to clear.')));
      return;
    }
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Clear completed tasks?'),
        content: Text('Remove $completedCount completed task(s)?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel')),
          TextButton(
              onPressed: () {
                setState(() {
                  _tasks.removeWhere((t) => t.done);
                  _saveTasks();
                });
                Navigator.pop(context);
              },
              child: Text('Clear')),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
