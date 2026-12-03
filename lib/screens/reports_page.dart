import 'package:flutter/material.dart';
import '../config/supabase_config.dart';
import '../models/sample_data.dart';
import '../services/supabase_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_widgets.dart';
import 'create_report_page.dart';
import 'detail_page.dart';
import 'login_page.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => ReportsPageState();
}

class ReportsPageState extends State<ReportsPage> {
  List<Item> _myReports = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    isSignedInNotifier.addListener(_onAuthChanged);
    loadReports();
  }

  @override
  void dispose() {
    isSignedInNotifier.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    loadReports();
  }

  Future<void> loadReports() async {
    if (!mounted) return;
    final user = SupabaseService.currentUser;
    if (!SupabaseConfig.isInitialized || user == null) {
      if (mounted) {
        setState(() {
          _myReports = [];
          _errorMessage = null;
        });
      }
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await SupabaseService.fetchUserReports();
      if (mounted) {
        setState(() {
          _myReports = data.map((m) => Item.fromMap(m)).toList();
        });
      }
    } catch (e) {
      debugPrint('Error loading user reports: $e');
      if (mounted) {
        setState(() {
          _errorMessage = formatErrorMessage(e);
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildReportTile(Item item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ItemRowCard(
        item: item,
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => DetailPage(
                item: item,
                isOwn: true,
                origin: 'reports',
              ),
            ),
          );
          loadReports();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: loadReports,
          color: AppColors.green,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
            child: ValueListenableBuilder<bool>(
              valueListenable: isSignedInNotifier,
              builder: (context, isSignedIn, _) {
                final user = SupabaseService.currentUser;
                if (!isSignedIn || user == null) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AppHeading(
                        title: 'Laporan saya',
                        subtitle: 'Satu laporan bisa membuka jalan pulang.',
                      ),
                      const SizedBox(height: 20),
                      AppPanel(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.search_rounded,
                              size: 38,
                              color: AppColors.green,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Masuk untuk melihat laporan',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Kelola barang yang kamu laporkan di sini.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppPrimaryButton(
                        label: 'Masuk',
                        onPressed: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LoginPage(),
                            ),
                          );
                          loadReports();
                        },
                      ),
                    ],
                  );
                }

                final activeReports =
                    _myReports.where((item) => item.isActive).toList();
                final historyReports =
                    _myReports.where((item) => !item.isActive).toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AppHeading(
                      title: 'Laporan saya',
                      subtitle: 'Satu laporan bisa membuka jalan pulang.',
                    ),
                    const SizedBox(height: 20),
                    AppPrimaryButton(
                      label: '+  Buat laporan baru',
                      onPressed: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CreateReportPage(),
                          ),
                        );
                        loadReports();
                      },
                    ),
                    const SizedBox(height: 18),
                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(
                          child: CircularProgressIndicator(color: AppColors.green),
                        ),
                      )
                    else if (_errorMessage != null)
                      ErrorRetryState(
                        message: _errorMessage!,
                        onRetry: loadReports,
                      )
                    else if (_myReports.isEmpty)
                      const EmptyState(
                        title: 'Belum ada laporan',
                        subtitle:
                            'Kamu belum membuat laporan barang. Ketuk "+ Buat laporan baru" untuk mulai melapor.',
                      )
                    else ...[
                      if (activeReports.isNotEmpty) ...[
                        Align(
                          alignment: Alignment.centerLeft,
                          child: AppBadge(
                            text: '${activeReports.length} LAPORAN AKTIF',
                            backgroundColor: AppColors.lime,
                            textColor: AppColors.green,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...activeReports.map(_buildReportTile),
                      ],
                      if (historyReports.isNotEmpty) ...[
                        if (activeReports.isNotEmpty) const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: AppBadge(
                            text: '${historyReports.length} RIWAYAT LAPORAN',
                            backgroundColor: AppColors.badgeBg,
                            textColor: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...historyReports.map(_buildReportTile),
                      ],
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
