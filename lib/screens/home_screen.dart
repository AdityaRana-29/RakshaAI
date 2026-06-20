import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'guardian_tracking_screen.dart';
import 'safe_route_screen.dart';
import 'raksha_ai_screen.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:telephony/telephony.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:volume_controller/volume_controller.dart';

import 'sos_history_screen.dart';
import 'contacts_screen.dart';
import 'fake_call_screen.dart';
import 'location_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  final int initialIndex;

  const HomeScreen({super.key, this.initialIndex = 0});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int currentIndex;

  @override
  void initState() {
    super.initState();
    currentIndex = widget.initialIndex;
  }

  final List<Widget> screens = [
    const HomePage(),
    const ContactsScreen(),
    const LocationScreen(),
    const FakeCallScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: currentIndex, children: screens),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        selectedItemColor: Colors.pink,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,

        onTap: (index) {
          setState(() {
            currentIndex = index;
          });
        },

        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),

          BottomNavigationBarItem(
            icon: Icon(Icons.contacts),
            label: "Contacts",
          ),

          BottomNavigationBarItem(
            icon: Icon(Icons.location_on),
            label: "Location",
          ),

          BottomNavigationBarItem(icon: Icon(Icons.call), label: "Fake Call"),

          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
        ],
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  stt.SpeechToText speech = stt.SpeechToText();

  bool isListening = false;
  bool shakeSOSEnabled = true;
  bool volumeSOSEnabled = true;
  bool voiceSOSEnabled = false;
  StreamSubscription? accelerometerSubscription;

  bool isSOSRunning = false;

  final Telephony telephony = Telephony.instance;

  int volumePressCount = 0;

  Timer? volumeResetTimer;

  Future<void> startVoiceSOS() async {
    if (speech.isListening || isListening) return;

    isListening = true;
    bool available = await speech.initialize(
      onStatus: (status) {
        print("STATUS: $status");
        if (status == "done" || status == "notListening") {
          isListening = false;
        }

        if (!voiceSOSEnabled) return;

        if ((status == "done" || status == "notListening") &&
            !speech.isListening &&
            !isSOSRunning) {
          Future.delayed(const Duration(seconds: 1), () async {
            if (mounted &&
                voiceSOSEnabled &&
                !speech.isListening &&
                !isSOSRunning) {
              startVoiceSOS();
            }
          });
        }
      },
      onError: (error) {
        print("ERROR: $error");
      },
    );

    print("AVAILABLE: $available");

    if (available) {
      print("LISTENING STARTED");

      speech.listen(
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),

        onResult: (result) async {
          print("VOICE: ${result.recognizedWords}");

          String words = result.recognizedWords.toLowerCase();

          if (!voiceSOSEnabled) return;

          if (words.contains("raksha")) {
            if (isSOSRunning) return;

            isSOSRunning = true;

            print("RAKSHA DETECTED");

            await speech.stop();
            isListening = false;

            await saveSOSHistory("Voice SOS");

            await startSOSCountdown(context);

            isSOSRunning = false;
          }
        },
      );
    }
  }

  Future<void> loadSettings() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();

    shakeSOSEnabled = prefs.getBool('shakeSOS') ?? true;
    volumeSOSEnabled = prefs.getBool('volumeSOS') ?? true;
    voiceSOSEnabled = prefs.getBool('voiceSOS') ?? false;
  }

  @override
  void initState() {
    super.initState();

    initializeApp();
  }

  Future<void> initializeApp() async {
    await loadSettings();

    await requestPermissions();

    setupShakeDetection();

    setupVolumeButtonTrigger();

    if (voiceSOSEnabled) {
      startVoiceSOS();
    }
  }

  // FIXED VOLUME BUTTON TRIGGER
  void setupVolumeButtonTrigger() {
    bool isProcessing = false;

    VolumeController().listener((volume) async {
      if (!volumeSOSEnabled) return;
      if (isProcessing) return;

      isProcessing = true;

      volumePressCount++;

      print("VOLUME BUTTON PRESSED: $volumePressCount");

      volumeResetTimer?.cancel();

      volumeResetTimer = Timer(const Duration(seconds: 2), () {
        volumePressCount = 0;
      });

      if (volumePressCount >= 3) {
        volumePressCount = 0;

        print("VOLUME SOS TRIGGERED");
        await saveSOSHistory("Volume Button");
        await startSOSCountdown(context);
      }

      await Future.delayed(const Duration(milliseconds: 700));

      isProcessing = false;
    });
  }

  // SHAKE DETECTION
  void setupShakeDetection() {
    accelerometerSubscription = accelerometerEvents.listen((event) async {
      double x = event.x;
      double y = event.y;
      double z = event.z;

      double acceleration = sqrt(x * x + y * y + z * z);

      if (!shakeSOSEnabled) return;

      if (acceleration > 25) {
        if (!isSOSRunning) {
          isSOSRunning = true;

          print("SHAKE DETECTED");
          await saveSOSHistory("Shake Detection");
          await startSOSCountdown(context);

          isSOSRunning = false;
        }
      }
    });
  }

  Future<void> requestPermissions() async {
    await telephony.requestPhoneAndSmsPermissions;
    await Permission.microphone.request();
  }

  @override
  void dispose() {
    accelerometerSubscription?.cancel();

    volumeResetTimer?.cancel();

    VolumeController().removeListener();

    speech.stop();
    super.dispose();
  }

  Future<void> startSOSCountdown(BuildContext context) async {
    int countdown = 5;
    bool cancelled = false;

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

                if (!cancelled && Navigator.canPop(dialogContext)) {
                  Navigator.pop(dialogContext);
                }
              }
            });

            return AlertDialog(
              title: const Text("SOS Alert"),
              content: Text(
                "SOS will be sent in $countdown seconds",
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              actions: [
                ElevatedButton(
                  onPressed: () {
                    cancelled = true;
                    timer?.cancel();

                    isSOSRunning = false;

                    Navigator.pop(context);
                    if (voiceSOSEnabled) {
                      startVoiceSOS();
                    }
                  },
                  child: const Text("Cancel"),
                ),
              ],
            );
          },
        );
      },
    );

    if (!cancelled) {
      await sendSOS(context);
    }
  }

  Future<void> sendSOS(BuildContext context) async {
    try {
      // PLAY ALARM
      final player = AudioPlayer();

      await player.play(AssetSource('sounds/alarm.mp3'));

      // GET CONTACTS
      SharedPreferences prefs = await SharedPreferences.getInstance();

      List<String>? savedContacts = prefs.getStringList('contacts');

      if (savedContacts == null || savedContacts.isEmpty) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("No emergency contacts added")),
        );

        return;
      }

      List<String> phoneNumbers = [];

      for (var contact in savedContacts) {
        Map<String, dynamic> data = jsonDecode(contact);

        phoneNumbers.add(data['phone']);
      }

      print("PHONE NUMBERS: $phoneNumbers");

      // LOCATION PERMISSION
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      // GET LOCATION
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      print("LOCATION: ${position.latitude}, ${position.longitude}");

      // MESSAGE
      String message =
          "EMERGENCY! I need help.\n\n"
          "My Live Location:\n"
          "https://www.google.com/maps/search/?api=1&query="
          "${position.latitude},${position.longitude}";

      print("MESSAGE READY");

      // SEND SMS
      for (String number in phoneNumbers) {
        try {
          await telephony.sendSms(to: number, message: message);

          print("SMS SENT TO: $number");
        } catch (e) {
          print("SMS FAILED");
        }
      }

      // CALL FIRST CONTACT
      if (phoneNumbers.isNotEmpty) {
        final Uri callUri = Uri(scheme: 'tel', path: phoneNumbers[0]);

        bool launched = await launchUrl(
          callUri,
          mode: LaunchMode.externalApplication,
        );

        print("CALL STATUS: $launched");
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("SOS Triggered Successfully")),
      );
    } catch (e) {
      print("ERROR: $e");

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("ERROR: $e")));
    }
  }

  Future<void> saveSOSHistory(String triggerMethod) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();

    List<String> history = prefs.getStringList('sos_history') ?? [];

    String dateTime = DateTime.now().toString();

    history.insert(0, "SOS Triggered\nMethod: $triggerMethod\n$dateTime");

    await prefs.setStringList('sos_history', history);
  }

  Future<void> openNearbyPoliceStations() async {
    final Uri uri = Uri.parse(
      "https://www.google.com/maps/search/?api=1&query=police+station",
    );

    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> openNearbyHospitals() async {
    final Uri uri = Uri.parse(
      "https://www.google.com/maps/search/?api=1&query=hospital",
    );

    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void showEmergencyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Emergency Alert"),

          content: const Text("Are you safe?"),

          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),

              onPressed: () {
                Navigator.pop(context);

                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text("Marked as Safe")));
              },

              child: const Text("SAFE"),
            ),

            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),

              onPressed: () async {
                Navigator.pop(context);

                await saveSOSHistory("SOS Button");
                await startSOSCountdown(context);
              },

              child: const Text("SOS"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("RakshaAI"),
        backgroundColor: Colors.pink,
      ),

      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () {
                  showEmergencyDialog(context);
                },
                child: Container(
                  height: 180,
                  width: 180,
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Center(
                    child: Text(
                      "SOS",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 50),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                    ),
                    onPressed: () async {
                      final Uri uri = Uri(scheme: 'tel', path: '112');
                      await launchUrl(uri);
                    },
                    icon: const Icon(Icons.local_police),
                    label: const Text("Police"),
                  ),

                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                    onPressed: () async {
                      final Uri uri = Uri(scheme: 'tel', path: '108');
                      await launchUrl(uri);
                    },
                    icon: const Icon(Icons.medical_services),
                    label: const Text("Ambulance"),
                  ),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  await openNearbyPoliceStations();
                },
                icon: const Icon(Icons.location_on),
                label: const Text("Nearby Police"),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  await openNearbyHospitals();
                },
                icon: const Icon(Icons.local_hospital),
                label: const Text(
                  "Nearby Hospital",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),

              const SizedBox(height: 20),

              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                onPressed: () async {
                  final Uri uri = Uri(scheme: 'tel', path: '101');
                  await launchUrl(uri);
                },
                icon: const Icon(Icons.fire_truck),
                label: const Text("Fire Brigade"),
              ),
              const SizedBox(height: 20),

              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 10,
                  ),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SOSHistoryScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.history),
                label: const Text(
                  "SOS History",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 15),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),

                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const GuardianTrackingScreen(),
                      ),
                    );
                  },

                  icon: const Icon(Icons.location_searching,color: Colors.white,),

                  label: const Text(
                    "Guardian Tracking",
                    style: TextStyle(color: Colors.white,fontSize: 18),
                  ),
                ),
              ),
              const SizedBox(height: 15),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SafeRouteScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.route),
                label: const Text("Safe Route"),
              ),
              const SizedBox(height: 15),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RakshaAIScreen(
                        onSOS: () async {
                          await saveSOSHistory("RakshaAI");
                          await startSOSCountdown(context);
                        },
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.smart_toy),
                label: const Text("RakshaAI"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
