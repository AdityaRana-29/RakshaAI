import 'dart:async';

import 'package:flutter/material.dart';

class OngoingCallScreen extends StatefulWidget {
  final String callerName;

  const OngoingCallScreen({super.key, required this.callerName});

  @override
  State<OngoingCallScreen> createState() => _OngoingCallScreenState();
}

class _OngoingCallScreenState extends State<OngoingCallScreen> {
  Timer? timer;

  int seconds = 0;

  String callDuration = "00:00";

  @override
  void initState() {
    super.initState();
    startTimer();
  }

  void startTimer() {
    timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      seconds++;

      int mins = seconds ~/ 60;
      int secs = seconds % 60;

      setState(() {
        callDuration =
            "${mins.toString().padLeft(2, '0')}:"
            "${secs.toString().padLeft(2, '0')}";
      });
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircleAvatar(radius: 70, child: Icon(Icons.person, size: 70)),

            const SizedBox(height: 30),

            Text(
              widget.callerName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 15),

            const Text(
              "Call Connected",
              style: TextStyle(color: Colors.grey, fontSize: 22),
            ),

            const SizedBox(height: 8),

            Text(
              callDuration,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 60),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                  children: const [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.grey,
                      child: Icon(Icons.mic_off),
                    ),
                    SizedBox(height: 8),
                    Text("Mute", style: TextStyle(color: Colors.white)),
                  ],
                ),

                Column(
                  children: const [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.grey,
                      child: Icon(Icons.volume_up),
                    ),
                    SizedBox(height: 8),
                    Text("Speaker", style: TextStyle(color: Colors.white)),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 80),

            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                shape: const CircleBorder(),
                padding: const EdgeInsets.all(28),
              ),
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Icon(Icons.call_end, color: Colors.white, size: 40),
            ),
          ],
        ),
      ),
    );
  }
}
