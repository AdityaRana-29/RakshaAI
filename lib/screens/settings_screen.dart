import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool shakeSOS = true;
  bool volumeSOS = true;
  bool voiceSOS = false;

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  Future<void> loadSettings() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();

    setState(() {
      shakeSOS = prefs.getBool('shakeSOS') ?? true;
      volumeSOS = prefs.getBool('volumeSOS') ?? true;
      voiceSOS = prefs.getBool('voiceSOS') ?? false;
    });
  }

  Future<void> saveSettings() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();

    await prefs.setBool('shakeSOS', shakeSOS);
    await prefs.setBool('volumeSOS', volumeSOS);
    await prefs.setBool('voiceSOS', voiceSOS);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings"),
        backgroundColor: Colors.purple,
      ),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text("Enable Shake SOS"),
            value: shakeSOS,
            onChanged: (value) async {
              setState(() {
                shakeSOS = value;
              });
              await saveSettings();
            },
          ),
          SwitchListTile(
            title: const Text("Enable Volume Button SOS"),
            value: volumeSOS,
            onChanged: (value) async {
              setState(() {
                volumeSOS = value;
              });
              await saveSettings();
            },
          ),
          SwitchListTile(
            title: const Text("Enable Voice SOS"),
            value: voiceSOS,
            onChanged: (value) async {
              setState(() {
                voiceSOS = value;
              });
              await saveSettings();
            },
          ),
          const Divider(),
          const ListTile(
            leading: Icon(Icons.info),
            title: Text("RakshaAI"),
            subtitle: Text("Women Safety Application"),
          ),
        ],
      ),
    );
  }
}