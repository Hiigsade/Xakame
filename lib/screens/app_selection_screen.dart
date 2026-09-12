import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/app_info.dart';

import '../providers/app_provider.dart';
import '../theme/xakame_theme.dart';
import '../widgets/shared_widgets.dart';

class AppSelectionScreen extends StatefulWidget {
  const AppSelectionScreen({super.key});

  @override
  State<AppSelectionScreen> createState() => _AppSelectionScreenState();
}

class _AppSelectionScreenState extends State<AppSelectionScreen> {
  List<AppInfo> _installedApps = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadApps();
  }

  Future<void> _loadApps() async {
    try {
      // Get all apps excluding system apps
      List<AppInfo> apps = await InstalledApps.getInstalledApps();

      // Sort alphabetically
      apps.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

      if (mounted) {
        setState(() {
          _installedApps = apps;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final blockedPackages = provider.blockedAppPackages;

    // Filter by search query
    final filteredApps = _installedApps.where((app) {
      final name = app.name.toLowerCase();
      return name.contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Apps-ka Xanniban'),
        actions: [
          if (blockedPackages.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: Text(
                  '${blockedPackages.length} la doortay',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Raadi application...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      filled: true,
                      fillColor: Colors.grey.withOpacity(0.1),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text(
                    'Dooro barnaamijyada aad jeceshahay in lagaa xannibo xilliga foojignaanta.',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: filteredApps.isEmpty
                      ? const Center(child: Text('App lama helin'))
                      : ListView.builder(
                          itemCount: filteredApps.length,
                          itemBuilder: (context, index) {
                            final app = filteredApps[index];
                            final isBlocked = blockedPackages.contains(
                              app.packageName,
                            );

                            return ListTile(
                              leading: app.icon != null
                                  ? Image.memory(
                                      app.icon!,
                                      width: 40,
                                      height: 40,
                                    )
                                  : const Icon(Icons.android, size: 40),
                              title: Text(
                                app.name,
                                style: TextStyle(
                                  fontWeight: isBlocked
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                              subtitle: Text(
                                app.packageName,
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: Switch(
                                value: isBlocked,
                                activeColor: Theme.of(context).primaryColor,
                                onChanged: (value) {
                                  provider.toggleAppBlocked(app.packageName);
                                },
                              ),
                              onTap: () {
                                provider.toggleAppBlocked(app.packageName);
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
