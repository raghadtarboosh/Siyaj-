import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radii.dart';
import '../../../../core/widgets/app_button.dart';
import '../../data/staff_auth_service.dart';
import '../widgets/staff_auth_gate.dart';

class StaffInboxPage extends StatefulWidget {
  const StaffInboxPage({super.key});

  static final List<_Report> _reports = [
    _Report(
      reference: 'SIY-10001',
      name: 'سارة التجريبية',
      platform: 'واتساب',
      date: '2026-11-25',
      status: 'جديد',
      description: 'تلقت الضحية تهديدًا بنشر صورها.',
      threat: 'سأنشر صورك إن لم تحولي المال خلال 24 ساعة',
      contact: 'victim.test@example.com',
    ),
    _Report(
      reference: 'SIY-10002',
      name: 'أحمد التجريبي',
      platform: 'إنستغرام',
      date: '2026-11-26',
      status: 'قيد المراجعة',
      description: 'تعرض مقدم البلاغ لتهديد عبر حساب مجهول.',
      threat: 'سأقوم بنشر المحادثات إذا لم تستجب.',
      contact: 'test.user@example.com',
    ),
    _Report(
      reference: 'SIY-10003',
      name: 'مستخدم تجريبي',
      platform: 'فيسبوك',
      date: '2026-11-27',
      status: 'جديد',
      description: 'بلاغ عن محاولة ابتزاز إلكتروني.',
      threat: 'يجب أن ترسل المبلغ وإلا سأفضح أمرك.',
      contact: '0500000000',
    ),
  ];

  @override
  State<StaffInboxPage> createState() => _StaffInboxPageState();
}

class _StaffInboxPageState extends State<StaffInboxPage> {
  StreamSubscription<AuthState>? _authSubscription;

  bool _isRedirecting = false;

  @override
  void initState() {
    super.initState();

    _verifyAccess();

    _authSubscription = StaffAuthService.authStateChanges.listen((_) {
      _verifyAccess();
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> _verifyAccess() async {
    final valid = await StaffAuthService.hasValidStaffSession();

    if (!mounted || valid || _isRedirecting) return;

    // إذا كانت صفحة التفاصيل مفتوحة، تتولى هي إعادة التوجيه.
    if (ModalRoute.of(context)?.isCurrent != true) return;

    await _redirectToAuthGate();
  }

  Future<void> _redirectToAuthGate() async {
    if (!mounted || _isRedirecting) return;

    _isRedirecting = true;

    await Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => const StaffAuthGate()),
      (route) => false,
    );
  }

  Future<void> _signOut() async {
    try {
      await StaffAuthService.signOut();

      if (!mounted) return;

      await _redirectToAuthGate();
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('تعذر تسجيل الخروج حاليًا. يرجى المحاولة مرة أخرى'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.backgroundSoft,
        appBar: AppBar(
          backgroundColor: AppColors.white,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          title: const Text(
            'البلاغات الواردة',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              tooltip: 'تسجيل الخروج',
              onPressed: _signOut,
              icon: const Icon(Icons.logout),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'مرحبًا بك',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'راجع البلاغات الواردة وافتح تفاصيل كل بلاغ.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    const Icon(
                      Icons.inbox_outlined,
                      color: AppColors.primaryDark,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'قائمة البلاغات',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${StaffInboxPage._reports.length} بلاغات',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ...StaffInboxPage._reports.map(
                  (report) => _ReportCard(
                    report: report,
                    onTap: () {
                      Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              _StaffReportDetailsPage(report: report),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Report {
  const _Report({
    required this.reference,
    required this.name,
    required this.platform,
    required this.date,
    required this.status,
    required this.description,
    required this.threat,
    required this.contact,
  });

  final String reference;
  final String name;
  final String platform;
  final String date;
  final String status;
  final String description;
  final String threat;
  final String contact;
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report, required this.onTap});

  final _Report report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    report.reference,
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                _StatusLabel(status: report.status),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              report.name,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 18,
              runSpacing: 8,
              children: [
                _InfoItem(icon: Icons.apps_outlined, text: report.platform),
                _InfoItem(
                  icon: Icons.calendar_today_outlined,
                  text: report.date,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: 'عرض التفاصيل',
                icon: Icons.arrow_back,
                style: AppButtonStyle.secondary,
                onPressed: onTap,
                isExpanded: false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final isNew = status == 'جديد';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isNew ? AppColors.backgroundSoft : AppColors.white,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        status,
        style: const TextStyle(
          color: AppColors.primaryDark,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
      ],
    );
  }
}

class _StaffReportDetailsPage extends StatefulWidget {
  const _StaffReportDetailsPage({required this.report});

  final _Report report;

  @override
  State<_StaffReportDetailsPage> createState() =>
      _StaffReportDetailsPageState();
}

class _StaffReportDetailsPageState extends State<_StaffReportDetailsPage> {
  StreamSubscription<AuthState>? _authSubscription;

  bool _isAuthorized = true;
  bool _isRedirecting = false;

  @override
  void initState() {
    super.initState();

    _checkSession();

    _authSubscription = StaffAuthService.authStateChanges.listen((_) {
      _checkSession();
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> _checkSession() async {
    final valid = await StaffAuthService.hasValidStaffSession();

    if (!mounted || valid || _isRedirecting) return;

    setState(() => _isAuthorized = false);

    _isRedirecting = true;

    await Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => const StaffAuthGate()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAuthorized) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundSoft,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primaryDark),
        ),
      );
    }

    final report = widget.report;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.backgroundSoft,
        appBar: AppBar(
          backgroundColor: AppColors.white,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          title: const Text('تفاصيل البلاغ'),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _DetailSection(
                  title: 'المعلومات الأساسية',
                  children: [
                    _DetailRow(label: 'الرقم المرجعي', value: report.reference),
                    _DetailRow(label: 'اسم مقدم البلاغ', value: report.name),
                    _DetailRow(label: 'وسيلة التواصل', value: report.contact),
                    _DetailRow(label: 'المنصة', value: report.platform),
                    _DetailRow(label: 'تاريخ الواقعة', value: report.date),
                    _DetailRow(label: 'حالة البلاغ', value: report.status),
                  ],
                ),
                const SizedBox(height: 16),
                _DetailSection(
                  title: 'وصف الواقعة',
                  children: [
                    Text(
                      report.description,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        height: 1.8,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _DetailSection(
                  title: 'نص التهديد',
                  children: [
                    SelectableText(
                      report.threat,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        height: 1.8,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                AppButton(
                  label: 'تحليل الرسالة',
                  icon: Icons.psychology_outlined,
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'سيتم ربط خدمة تحليل الرسالة في الخطوة التالية.',
                        ),
                      ),
                    );
                  },
                  isExpanded: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
