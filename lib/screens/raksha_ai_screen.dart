import 'dart:async';
import 'package:flutter/material.dart';
import '../services/gemini_service.dart';

class RakshaAIScreen extends StatefulWidget {
  final Future<void> Function() onSOS;

  const RakshaAIScreen({super.key, required this.onSOS});

  @override
  State<RakshaAIScreen> createState() => _RakshaAIScreenState();
}

class _RakshaAIScreenState extends State<RakshaAIScreen> {
  final TextEditingController controller = TextEditingController();

  List<Map<String, String>> messages = [];
  List<String> conversationHistory = [];

  bool loading = false;

  Timer? inactivityTimer;

  @override
  void dispose() {
    inactivityTimer?.cancel();
    controller.dispose();
    super.dispose();
  }

  void startInactivityTimer() {
    inactivityTimer?.cancel();

    inactivityTimer = Timer(const Duration(seconds: 10), () {
      showSafetyCheck();
    });
  }

  Future<void> showSafetyCheck() async {
    if (!mounted) return;

    bool safePressed = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return AlertDialog(
          title: const Text("Safety Check"),
          content: const Text("Are you safe?\n\nPress YES within 10 seconds."),
          actions: [
            ElevatedButton(
              onPressed: () {
                safePressed = true;
                Navigator.pop(context);
              },
              child: const Text("YES"),
            ),
          ],
        );
      },
    );

    await Future.delayed(const Duration(seconds: 10));

    if (!safePressed && mounted) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      await widget.onSOS();
    }
  }

  Future<void> showSOSDialog() async {
    if (!mounted) return;

    int countdown = 5;

    Timer? timer;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            timer ??= Timer.periodic(const Duration(seconds: 1), (t) {
              if (countdown > 1) {
                setState(() {
                  countdown--;
                });
              } else {
                t.cancel();

                Navigator.pop(dialogContext);

                widget.onSOS();
              }
            });

            return AlertDialog(
              title: const Text("Emergency Alert"),
              content: Text("SOS will trigger in $countdown seconds"),
              actions: [
                ElevatedButton(
                  onPressed: () {
                    timer?.cancel();
                    Navigator.pop(dialogContext);
                  },
                  child: const Text("Cancel"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> sendMessage() async {
    String text = controller.text.trim();

    if (text.isEmpty) return;

    inactivityTimer?.cancel();

    // SOS keyword
    if (text.toLowerCase().contains("raksha")) {
      await widget.onSOS();

      return;
    }

    setState(() {
      messages.add({"role": "user", "text": text});

      loading = true;
    });

    controller.clear();

    conversationHistory.add("User: $text");

    String fullConversation = conversationHistory.join("\n");

    String reply = await GeminiService.sendMessage(fullConversation);

    conversationHistory.add("AI: $reply");

    setState(() {
      messages.add({"role": "ai", "text": reply});

      loading = false;
    });

    startInactivityTimer();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("RakshaAI"),
        backgroundColor: Colors.pink,
      ),

      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: messages.length,
              itemBuilder: (context, index) {
                bool isUser = messages[index]["role"] == "user";

                return Container(
                  alignment: isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,

                  padding: const EdgeInsets.all(10),

                  child: Container(
                    padding: const EdgeInsets.all(12),

                    decoration: BoxDecoration(
                      color: isUser
                          ? Colors.pink.shade100
                          : Colors.grey.shade300,

                      borderRadius: BorderRadius.circular(12),
                    ),

                    child: Text(messages[index]["text"]!),
                  ),
                );
              },
            ),
          ),

          if (loading)
            const Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(),
            ),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    hintText: "Ask RakshaAI...",
                  ),
                ),
              ),

              IconButton(onPressed: sendMessage, icon: const Icon(Icons.send)),
            ],
          ),
        ],
      ),
    );
  }
}
