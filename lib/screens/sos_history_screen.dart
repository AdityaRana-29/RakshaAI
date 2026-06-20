import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SOSHistoryScreen extends StatefulWidget {
  const SOSHistoryScreen({super.key});

  @override
  State<SOSHistoryScreen> createState() => _SOSHistoryScreenState();
}

class _SOSHistoryScreenState extends State<SOSHistoryScreen> {
  List<String> history = [];

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Future<void> loadHistory() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();

    setState(() {
      history = prefs.getStringList('sos_history') ?? [];
    });
  }

  Future<void> clearHistory() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();

    await prefs.remove('sos_history');

    setState(() {
      history.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("SOS History"),
        backgroundColor: Colors.pink,
        actions: [
          IconButton(onPressed: clearHistory, icon: const Icon(Icons.delete)),
        ],
      ),
      body: history.isEmpty
          ? const Center(
              child: Text(
                "No SOS History Found",
                style: TextStyle(fontSize: 18),
              ),
            )
          : ListView.builder(
              itemCount: history.length,
              itemBuilder: (context, index) {
                return Card(
                  margin: const EdgeInsets.all(10),
                  child: ListTile(
                    leading: const Icon(Icons.warning, color: Colors.red),
                    title: Text(history[index]),
                  ),
                );
              },
            ),
    );
  }
}
