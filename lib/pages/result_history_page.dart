import 'package:flutter/material.dart';
import '../services/local_storage_service.dart';
import '../constants/app_colors.dart';
import '../widgets/ui_components.dart';
import 'patient_records_view_page.dart';

class ResultHistoryPage extends StatefulWidget {
  const ResultHistoryPage({super.key});

  @override
  State<ResultHistoryPage> createState() => _ResultHistoryPageState();
}

class _ResultHistoryPageState extends State<ResultHistoryPage> {
  final _searchController = TextEditingController();
  List<String> _allPatients = [];
  List<String> _filtered = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPatients();
    _searchController.addListener(_applyFilter);
  }

  Future<void> _loadPatients() async {
    final records = await LocalStorageService.getSignupRecords();
    final patients = records
        .where((r) => (r['role'] as String?)?.toLowerCase().startsWith('patient') == true)
        .map((r) => r['username'] as String)
        .toList();
    // If no records yet, show sample placeholders from screenshot.
    if (patients.isEmpty) {
      patients.addAll(['Kim Leong', 'Kim Sang', 'Kim Heng', 'Kim hut', 'Kim go', 'Kim huy']);
    }
    setState(() {
      _allPatients = patients;
      _filtered = patients;
      _loading = false;
    });
  }

  void _applyFilter() {
    final q = _searchController.text.trim().toLowerCase();
    setState(() {
      _filtered = q.isEmpty
          ? _allPatients
          : _allPatients.where((p) => p.toLowerCase().contains(q)).toList();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : Column(
                children: [
                  // Header
                  AppHeader(
                    backButton: true,
                    gradient: true,
                    title: 'Patient History',
                    subtitle: '${_filtered.length} patients',
                    actionIcon: Icons.refresh_rounded,
                    onActionPressed: () => setState(() => _load()),
                  ),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Search field
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.shadowLight,
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                )
                              ],
                            ),
                            child: TextField(
                              controller: _searchController,
                              decoration: InputDecoration(
                                hintText: 'Search patients...',
                                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textTertiary),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                                hintStyle: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textTertiary,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),

                          // Results header
                          Text(
                            'Patients (${_filtered.length})',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Patients list
                          if (_filtered.isEmpty)
                            Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.person_outline_rounded,
                                    size: 64,
                                    color: AppColors.textTertiary,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No patients found',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ..._filtered.map((name) => _PatientTile(name: name)).toList(),

                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _load() async {
    await _loadPatients();
  }
}

class _PatientTile extends StatelessWidget {
  const _PatientTile({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PatientRecordsViewPage(
                patientUsername: name,
                patientName: name,
              ),
            ),
          );
        },
        child: Container(
          decoration: AppColors.cardDecoration(),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    name[0].toUpperCase(),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'View history',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 18,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
