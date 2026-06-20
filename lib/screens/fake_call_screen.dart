import 'dart:async';
import 'ongoing_call_screen.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:vibration/vibration.dart';

class FakeCallScreen extends StatefulWidget {
  const FakeCallScreen({super.key});

  @override
  State<FakeCallScreen> createState() => _FakeCallScreenState();
}

class _FakeCallScreenState extends State<FakeCallScreen> {
  final AudioPlayer player = AudioPlayer();

  final TextEditingController callerController = TextEditingController(
    text: "Mom",
  );

  bool waitingForCall = false;

  int selectedDelay = 5;
  Timer? callTimer;

  int callSeconds = 0;

  String callDuration = "00:00";

  Future<void> startFakeCall() async {
    setState(() {
      waitingForCall = true;
    });

    // DELAY
    await Future.delayed(Duration(seconds: selectedDelay));

    setState(() {
      waitingForCall = false;
    });

    // PLAY RINGTONE
    await player.play(AssetSource('sounds/alarm.mp3'));

    // VIBRATION
    if (await Vibration.hasVibrator()) {
      Vibration.vibrate(pattern: [500, 1000, 500, 1000], repeat: 1);
    }

    if (!mounted) return;

    showFakeCallDialog(context);
  }

  void stopEffects() {
    player.stop();
    Vibration.cancel();
  }

  void startCallTimer() {
    callSeconds = 0;

    callTimer?.cancel();

    callTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      callSeconds++;

      int minutes = callSeconds ~/ 60;
      int seconds = callSeconds % 60;

      callDuration =
          "${minutes.toString().padLeft(2, '0')}:"
          "${seconds.toString().padLeft(2, '0')}";

      print(callDuration);

      if (mounted) {
        setState(() {});
      }
    });
  }

  void stopCallTimer() {
    callTimer?.cancel();
    callTimer = null;

    callSeconds = 0;
    callDuration = "00:00";
  }

  // INCOMING CALL SCREEN
  void showFakeCallDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircleAvatar(
                  radius: 60,
                  child: Icon(Icons.person, size: 60),
                ),

                const SizedBox(height: 20),

                Text(
                  "${callerController.text} Calling...",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  "Incoming Call",
                  style: TextStyle(color: Colors.grey, fontSize: 18),
                ),

                const SizedBox(height: 60),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // RED BUTTON
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        shape: const CircleBorder(),
                        padding: const EdgeInsets.all(25),
                      ),
                      onPressed: () {
                        stopEffects();
                        stopCallTimer();

                        Navigator.pop(context);
                      },
                      child: const Icon(
                        Icons.call_end,
                        color: Colors.white,
                        size: 35,
                      ),
                    ),

                    // GREEN BUTTON
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        shape: const CircleBorder(),
                        padding: const EdgeInsets.all(25),
                      ),
                      onPressed: () async {
                        // STOP RINGTONE + VIBRATION
                        stopEffects();

                        // CLOSE INCOMING CALL SCREEN
                        Navigator.pop(context);

                        // OPEN NEW SCREEN
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => OngoingCallScreen(
                              callerName: callerController.text,
                            ),
                          ),
                        );

                        // AUDIO SETTINGS
                        await player.setVolume(1.0);

                        await player.setReleaseMode(ReleaseMode.stop);

                        // PLAY FAKE VOICE
                        await player.play(AssetSource('sounds/fake_voice.mp3'));

                        if (!mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              "${callerController.text} Call Accepted",
                            ),
                          ),
                        );
                      },
                      child: const Icon(
                        Icons.call,
                        color: Colors.white,
                        size: 35,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ONGOING CALL SCREEN
  void showOngoingCallScreen(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircleAvatar(
                  radius: 70,
                  child: Icon(Icons.person, size: 70),
                ),

                const SizedBox(height: 30),

                Text(
                  callerController.text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 15),

                Column(
                  children: [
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
                  ],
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
                    stopEffects();
                    stopCallTimer();

                    Navigator.pop(context);
                  },
                  child: const Icon(
                    Icons.call_end,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    stopEffects();
    stopCallTimer();

    callerController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Fake Call"),
        backgroundColor: Colors.pink,
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: callerController,
              decoration: const InputDecoration(
                labelText: "Caller Name",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 30),

            DropdownButtonFormField<int>(
              value: selectedDelay,
              decoration: const InputDecoration(
                labelText: "Call Delay",
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 5, child: Text("5 Seconds")),
                DropdownMenuItem(value: 10, child: Text("10 Seconds")),
                DropdownMenuItem(value: 30, child: Text("30 Seconds")),
              ],
              onChanged: (value) {
                setState(() {
                  selectedDelay = value!;
                });
              },
            ),

            const SizedBox(height: 40),

            waitingForCall
                ? Column(
                    children: [
                      const CircularProgressIndicator(),

                      const SizedBox(height: 20),

                      Text(
                        "Fake call arriving in $selectedDelay seconds...",
                        style: const TextStyle(fontSize: 18),
                      ),
                    ],
                  )
                : ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.pink,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 40,
                        vertical: 20,
                      ),
                    ),
                    onPressed: () {
                      startFakeCall();
                    },
                    child: const Text(
                      "Trigger Fake Call",
                      style: TextStyle(fontSize: 20),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}
