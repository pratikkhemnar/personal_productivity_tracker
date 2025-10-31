import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class FocusBreakScreen extends StatefulWidget {
  const FocusBreakScreen({super.key});

  @override
  State<FocusBreakScreen> createState() => _FocusBreakScreenState();
}

class _FocusBreakScreenState extends State<FocusBreakScreen> {
  // Example usage data in minutes (could be fetched from app usage)
  int totalFocusMinutes = 120; // e.g., total focus time
  int focusInterval = 60; // Suggest a break every 60 minutes
  String nextBreakTime = '';

  @override
  void initState() {
    super.initState();
    calculateNextBreak();
  }

  void calculateNextBreak() {
    DateTime now = DateTime.now();
    int remainingMinutes = focusInterval - (totalFocusMinutes % focusInterval);
    DateTime suggestedBreak = now.add(Duration(minutes: remainingMinutes));

    setState(() {
      nextBreakTime = DateFormat.jm().format(suggestedBreak);
    });
  }

  @override
  Widget build(BuildContext context) {
    double progressPercent =
        (totalFocusMinutes % focusInterval) / focusInterval;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Focus & Break Tracker"),
        backgroundColor: Colors.deepPurple,
      ),
      body: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.deepPurple.shade50, Colors.deepPurple.shade100],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            const Text(
              "Focus Progress",
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple),
            ),
            const SizedBox(height: 12),
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 180,
                  height: 180,
                  child: CircularProgressIndicator(
                    value: progressPercent.clamp(0.0, 1.0),
                    strokeWidth: 12,
                    backgroundColor: Colors.deepPurple.shade100,
                    valueColor:
                    const AlwaysStoppedAnimation<Color>(Colors.deepPurple),
                  ),
                ),
                Text(
                  "${(progressPercent * 100).toStringAsFixed(0)}%",
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.deepPurple),
                ),
              ],
            ),
            const SizedBox(height: 30),
            Card(
              elevation: 4,
              shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text(
                      "Suggested Break Time",
                      style:
                      TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      nextBreakTime,
                      style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.deepPurple),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "Based on your current focus session, we recommend taking a short break to refresh yourself.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: () {
                // Reset focus timer
                setState(() {
                  totalFocusMinutes = 0;
                  calculateNextBreak();
                });
              },
              icon: const Icon(Icons.refresh),
              label: const Text("Reset Focus Timer"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                padding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
