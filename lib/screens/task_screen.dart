import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:intl/intl.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'Work';
  String _selectedFilter = 'All'; // All, Completed, Pending

  late stt.SpeechToText _speech;
  bool _isListening = false;
  String _voiceInput = '';
  late Box tasksBox;

  final List<String> _categories = [
    'Work',
    'Study',
    'Personal',
    'Health',
    'Shopping',
    'Other'
  ];

  final List<String> _filters = ['All', 'Pending', 'Completed'];

  final Map<String, Color> _categoryColors = {
    'Work': Colors.blue,
    'Study': Colors.purple,
    'Personal': Colors.green,
    'Health': Colors.red,
    'Shopping': Colors.orange,
    'Other': Colors.grey,
  };

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    tasksBox = Hive.box('tasksBox');
    _searchController.addListener(() => setState(() {}));
  }

  void _addTask(String task) {
    if (task.trim().isEmpty) return;
    tasksBox.add({
      'task': task.trim(),
      'completed': false,
      'category': _selectedCategory,
      'createdAt': DateTime.now().toIso8601String(),
      'priority': 'Medium',
    });
    _controller.clear();
    setState(() {});
    _showSnackBar('Task added successfully!');
  }

  void _toggleTask(int index) {
    final task = tasksBox.getAt(index) as Map;
    tasksBox.putAt(index, {
      'task': task['task'],
      'completed': !task['completed'],
      'category': task['category'],
      'createdAt': task['createdAt'],
      'priority': task['priority'],
    });
    setState(() {});
  }

  void _deleteTask(int index) {
    final task = tasksBox.getAt(index) as Map;
    tasksBox.deleteAt(index);
    setState(() {});
    _showSnackBar('Task "${task['task']}" deleted');
  }

  void _clearAllTasks() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Clear All Tasks"),
        content: const Text(
            "Are you sure you want to delete all tasks? This action cannot be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              tasksBox.clear();
              setState(() {});
              Navigator.pop(context);
              _showSnackBar('All tasks cleared');
            },
            child:
            const Text("Clear All", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: Colors.teal.shade600,
      ),
    );
  }

  void _startListening() async {
    bool available = await _speech.initialize();
    if (available) {
      setState(() => _isListening = true);
      _speech.listen(
        onResult: (result) {
          setState(() {
            _voiceInput = result.recognizedWords;
          });
        },
        listenFor: const Duration(seconds: 30),
      );
    } else {
      _showSnackBar('Speech recognition not available');
    }
  }

  void _stopListening() {
    _speech.stop();
    setState(() {
      _isListening = false;
      if (_voiceInput.isNotEmpty) {
        _addTask(_voiceInput);
        _voiceInput = '';
      }
    });
  }

  List<Map> _getFilteredTasks() {
    final query = _searchController.text.toLowerCase();
    final allTasks = tasksBox.values.toList().cast<Map>();

    var filteredTasks = allTasks.where((task) {
      final matchesSearch = query.isEmpty ||
          (task['task'] as String).toLowerCase().contains(query) ||
          (task['category'] as String).toLowerCase().contains(query);

      final matchesFilter = _selectedFilter == 'All' ||
          (_selectedFilter == 'Completed' && task['completed']) ||
          (_selectedFilter == 'Pending' && !task['completed']);

      return matchesSearch && matchesFilter;
    }).toList();

    filteredTasks.sort((a, b) {
      if (a['completed'] != b['completed']) {
        return a['completed'] ? 1 : -1;
      }
      return DateTime.parse(b['createdAt'])
          .compareTo(DateTime.parse(a['createdAt']));
    });

    return filteredTasks;
  }

  Map<String, int> _getDailyStats() {
    final allTasks = tasksBox.values.toList().cast<Map>();
    final completedTasks = allTasks.where((t) => t['completed']).toList();

    Map<String, int> dailyCounts = {};
    for (var task in completedTasks) {
      final date =
      DateFormat('MMM dd').format(DateTime.parse(task['createdAt']).toLocal());
      dailyCounts[date] = (dailyCounts[date] ?? 0) + 1;
    }
    return dailyCounts;
  }

  Widget _buildStatsCard(String title, int count, Color color, IconData icon) {
    return Expanded(
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 8),
              Text(
                count.toString(),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasks = _getFilteredTasks();
    final totalTasks = tasksBox.length;
    final completedTasks =
        tasksBox.values.where((task) => (task as Map)['completed']).length;
    final pendingTasks = totalTasks - completedTasks;

    return Scaffold(
      body: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding:
            const EdgeInsets.only(top: 60, bottom: 20, left: 20, right: 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.teal.shade600, Colors.blue.shade600],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              children: [
                const Text(
                  "My Tasks",
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "$completedTasks/$totalTasks tasks completed",
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
                const SizedBox(height: 16),

                // Quick Stats
                Row(
                  children: [
                    _buildStatsCard(
                        'Total', totalTasks, Colors.white, Icons.list_alt),
                    const SizedBox(width: 12),
                    _buildStatsCard('Done', completedTasks,
                        Colors.green.shade300, Icons.check_circle),
                    const SizedBox(width: 12),
                    _buildStatsCard('Pending', pendingTasks,
                        Colors.orange.shade300, Icons.pending_actions),
                  ],
                ),
              ],
            ),
          ),

          // Tasks & Input
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Search Bar
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: "Search tasks...",
                      prefixIcon: const Icon(Icons.search, color: Colors.teal),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Category Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _categories.map((category) {
                        final isSelected = _selectedCategory == category;
                        return Container(
                          margin: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            selected: isSelected,
                            label: Text(category),
                            backgroundColor: Colors.white,
                            selectedColor:
                            _categoryColors[category]!.withOpacity(0.2),
                            checkmarkColor: _categoryColors[category],
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? _categoryColors[category]
                                  : Colors.grey.shade700,
                              fontWeight: FontWeight.w500,
                            ),
                            onSelected: (_) =>
                                setState(() => _selectedCategory = category),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Filter Tabs
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: _filters.map((filter) {
                        final isSelected = _selectedFilter == filter;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedFilter = filter),
                            child: Container(
                              padding:
                              const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.teal.shade100
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                filter,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? Colors.teal.shade800
                                      : Colors.grey.shade600,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Input Row
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          decoration: InputDecoration(
                            hintText: "Add a new task...",
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          onSubmitted: _addTask,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.teal.shade500,
                              Colors.blue.shade500
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: IconButton(
                          onPressed: () => _addTask(_controller.text),
                          icon: const Icon(Icons.add, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Voice Input Button
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: double.infinity,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: _isListening
                          ? LinearGradient(
                        colors: [
                          Colors.red.shade400,
                          Colors.orange.shade400
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                          : LinearGradient(
                        colors: [
                          Colors.teal.shade500,
                          Colors.blue.shade500
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: InkWell(
                      onTap: _isListening ? _stopListening : _startListening,
                      borderRadius: BorderRadius.circular(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _isListening ? Icons.mic : Icons.mic_none,
                            color: Colors.white,
                            size: 24,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            _isListening
                                ? "Listening... Speak now"
                                : "Add Task by Voice",
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Task List
                  if (tasks.isEmpty)
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.task_outlined,
                            size: 80, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        const Text("No tasks found",
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text(
                          _searchController.text.isEmpty
                              ? "Add your first task using the input above"
                              : "No tasks match your search",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 14, color: Colors.grey.shade600),
                        ),
                      ],
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: tasks.length,
                      itemBuilder: (context, index) {
                        final task = tasks[index];
                        final categoryColor =
                            _categoryColors[task['category']] ?? Colors.grey;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              leading: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: task['completed']
                                      ? Colors.green.shade100
                                      : categoryColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: task['completed']
                                        ? Colors.green.shade300
                                        : categoryColor.withOpacity(0.3),
                                    width: 2,
                                  ),
                                ),
                                child: Icon(
                                  task['completed']
                                      ? Icons.check
                                      : Icons.access_time,
                                  color: task['completed']
                                      ? Colors.green
                                      : categoryColor,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                task['task'],
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  decoration: task['completed']
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                  color: task['completed']
                                      ? Colors.grey.shade600
                                      : Colors.black87,
                                ),
                              ),
                              subtitle: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: categoryColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      task['category'],
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: categoryColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    DateFormat('MMM d, h:mm a').format(
                                        DateTime.parse(task['createdAt'])
                                            .toLocal()),
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade500),
                                  ),
                                ],
                              ),
                              trailing: IconButton(
                                icon: Icon(Icons.delete_outline,
                                    color: Colors.red.shade400),
                                onPressed: () => _deleteTask(tasksBox.keys
                                    .toList()
                                    .indexWhere(
                                        (key) => tasksBox.get(key) == task)),
                              ),
                              onTap: () => _toggleTask(tasksBox.keys
                                  .toList()
                                  .indexWhere(
                                      (key) => tasksBox.get(key) == task)),
                            ),
                          ),
                        );
                      },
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
