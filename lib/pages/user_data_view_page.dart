import 'package:flutter/material.dart';
import '../services/local_storage_service.dart';
import '../constants/app_colors.dart';

class UserDataViewPage extends StatefulWidget {
  const UserDataViewPage({super.key});

  @override
  State<UserDataViewPage> createState() => _UserDataViewPageState();
}

class _UserDataViewPageState extends State<UserDataViewPage> {
  bool _loading = true;
  List<Map<String, dynamic>> _signups = const [];
  List<Map<String, dynamic>> _logins = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final signups = await LocalStorageService.getSignupRecords();
    final logins = await LocalStorageService.getLoginRecords();
    // Sort by ts ascending; newest last for readability
    signups.sort((a, b) => (a['ts'] ?? '').toString().compareTo((b['ts'] ?? '').toString()));
    logins.sort((a, b) => (a['ts'] ?? '').toString().compareTo((b['ts'] ?? '').toString()));
    if (!mounted) return;
    setState(() {
      _signups = signups;
      _logins = logins;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Heartfelt', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                    'User data (read-only)',
                    style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                decoration: AppColors.sheetDecoration,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(12, 16, 12, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Section(
                              title: 'Signups (${_signups.length})',
                              child: _signups.isEmpty
                                  ? const _Empty(text: 'No signup records')
                                  : Column(
                                      children: _signups
                                          .map(
                                            (r) => _KVCard(
                                              items: [
                                                _kv('ts', r['ts']),
                                                _kv('username', r['username']),
                                                _kv('name', r['name']),
                                                _kv('email', r['email']),
                                                _kv('role', r['role']),
                                                _kv('dob', r['dob']),
                                              ],
                                            ),
                                          )
                                          .toList(),
                                    ),
                            ),
                            const SizedBox(height: 16),
                            _Section(
                              title: 'Logins (${_logins.length})',
                              child: _logins.isEmpty
                                  ? const _Empty(text: 'No login records')
                                  : Column(
                                      children: _logins
                                          .map(
                                            (r) => _KVCard(
                                              items: [
                                                _kv('ts', r['ts']),
                                                _kv('username', r['username']),
                                                _kv('success', r['success']),
                                              ],
                                            ),
                                          )
                                          .toList(),
                                    ),
                            ),
                            const SizedBox(height: 24),
                            Center(
                              child: IconButton(
                                icon: const Icon(Icons.keyboard_return),
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  MapEntry<String, String> _kv(String key, Object? value) => MapEntry(key, value?.toString() ?? '');
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _KVCard extends StatelessWidget {
  const _KVCard({required this.items});
  final List<MapEntry<String, String>> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F7),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items
            .map(
              (kv) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 90, child: Text('${kv.key}:', style: const TextStyle(fontWeight: FontWeight.w600))),
                    Expanded(child: Text(kv.value)),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Text(text, style: const TextStyle(color: Colors.black54)),
    );
  }
}
