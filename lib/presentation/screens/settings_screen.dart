import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _urlController;

  @override
  void initState() {
    super.initState();
    final provider = context.read<AppProvider>();
    _urlController = TextEditingController(text: provider.serverUrl);
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Settings")),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              SwitchListTile(
                title: const Text("Continuous Scan Mode"),
                subtitle: const Text(
                  "Scan automatically without pressing capture button",
                ),
                value: provider.continuousMode,
                onChanged: (value) async {
                  await provider.setContinuousMode(value);
                },
              ),
              const Divider(),
              const Text(
                "Server Configuration (POST Mode)",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _urlController,
                decoration: const InputDecoration(
                  labelText: "Server URL",
                  border: OutlineInputBorder(),
                  hintText: "https://example.com/api/scan",
                ),
                onChanged: (value) {
                  provider.setServerUrl(value);
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
