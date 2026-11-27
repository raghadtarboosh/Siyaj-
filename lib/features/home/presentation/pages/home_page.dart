import 'package:flutter/material.dart';

import '../../../../features/staff/presentation/pages/staff_login_page.dart';
import '../../../../features/staff/presentation/pages/staff_inbox_page.dart';
import '../../../../features/reports/presentation/pages/tracking_page.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radii.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_section_title.dart';
import '../../../../features/reports/presentation/pages/report_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ScrollController _scrollController = ScrollController();

  final GlobalKey _howItWorksKey = GlobalKey();
  final GlobalKey _privacyKey = GlobalKey();

  static const String _logoPath =
      'assets/images/Gemini_Generated_Image_tizohrtizohrtizo.jpg';

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollTo(GlobalKey key) {
    final targetContext = key.currentContext;
    if (targetContext == null) return;

    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeInOut,
      alignment: 0.08,
    );
  }

  void _openReportPage() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (context) => const ReportPage()),
    );
  }

  void _openTrackingPage() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (context) => const TrackingPage()),
    );
  }

  void _openStaffLoginPage() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => StaffLoginPage(
          onLogin: (email, password) async {
            // Prototype navigation only.
            // Replace with Supabase authentication before production.
            Navigator.of(context).pushReplacement<void, void>(
              MaterialPageRoute<void>(
                builder: (context) => const StaffInboxPage(),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isWide = width >= 850;
            final horizontalPadding = width >= 1200
                ? 72.0
                : width >= 700
                ? 40.0
                : 20.0;

            return SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(isWide, horizontalPadding),
                  _buildHero(isWide, horizontalPadding),
                  _buildFeatures(horizontalPadding),
                  _buildHowItWorks(horizontalPadding),
                  _buildPrivacy(horizontalPadding),
                  _buildFooter(horizontalPadding),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(bool isWide, double horizontalPadding) {
    return Container(
      color: AppColors.white,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Image.asset(
                      _logoPath,
                      height: 62,
                      width: 175,
                      fit: BoxFit.contain,
                      alignment: Alignment.centerRight,
                      errorBuilder: (context, error, stackTrace) {
                        return const Text(
                          'سِياج | SIYAJ',
                          style: TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                if (isWide) ...[
                  _navItem(
                    'الرئيسية',
                    () => _scrollController.animateTo(
                      0,
                      duration: const Duration(milliseconds: 450),
                      curve: Curves.easeInOut,
                    ),
                  ),
                  const SizedBox(width: 24),
                  _navItem('كيف تعمل المنصة؟', () => _scrollTo(_howItWorksKey)),
                  const SizedBox(width: 24),
                  _navItem('الخصوصية', () => _scrollTo(_privacyKey)),
                  const SizedBox(width: 24),
                ],
                AppButton(
                  label: 'تقديم بلاغ',
                  onPressed: _openReportPage,
                  isExpanded: false,
                ),
                if (isWide) ...[
                  const SizedBox(width: 10),
                  AppButton(
                    label: 'متابعة بلاغ',
                    style: AppButtonStyle.secondary,
                    onPressed: _openTrackingPage,
                    isExpanded: false,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(String label, VoidCallback onPressed) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(foregroundColor: AppColors.textPrimary),
      child: Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildHero(bool isWide, double horizontalPadding) {
    return Container(
      color: AppColors.backgroundSoft,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 56,
            ),
            child: isWide
                ? Row(
                    children: [
                      Expanded(flex: 6, child: _buildHeroText()),
                      const SizedBox(width: 48),
                      const Expanded(flex: 5, child: _HeroVisual()),
                    ],
                  )
                : Column(
                    children: [
                      _buildHeroText(),
                      const SizedBox(height: 36),
                      const _HeroVisual(),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroText() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
          child: const Text(
            'منصة للمساعدة والإبلاغ بسرية',
            style: TextStyle(
              color: AppColors.primaryDark,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'لا تواجه الابتزاز الإلكتروني وحدك',
          style: AppTypography.display.copyWith(fontSize: 38, height: 1.45),
        ),
        const SizedBox(height: 16),
        const Text(
          'سِياج منصة تساعدك على طلب المساعدة وتقديم بلاغك '
          'بسهولة، وتنظيم المعلومات والأدلة المرتبطة بالواقعة '
          'لمساعدة المختصين على مراجعتها.',
          style: TextStyle(
            fontSize: 17,
            height: 1.9,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 28),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            AppButton(
              label: 'ابدأ بتقديم بلاغ',
              icon: Icons.edit_document,
              onPressed: _openReportPage,
            ),
            AppButton(
              label: 'تعرّف على المنصة',
              style: AppButtonStyle.secondary,
              onPressed: () => _scrollTo(_howItWorksKey),
            ),
            AppButton(
              label: 'متابعة بلاغ',
              style: AppButtonStyle.secondary,
              icon: Icons.search,
              onPressed: _openTrackingPage,
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Row(
          children: [
            Icon(Icons.lock_outline, color: AppColors.primaryDark, size: 19),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'لا يتطلب تقديم البلاغ إنشاء حساب',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFeatures(double horizontalPadding) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: 64,
          ),
          child: Column(
            children: [
              const AppSectionTitle(
                title: 'كيف تساعدك سِياج؟',
                subtitle:
                    'خطوات واضحة تساعدك على الوصول إلى المساعدة وتنظيم بلاغك.',
                centered: true,
              ),
              const SizedBox(height: 36),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cardWidth = constraints.maxWidth >= 850
                      ? (constraints.maxWidth - 40) / 3
                      : constraints.maxWidth >= 550
                      ? (constraints.maxWidth - 20) / 2
                      : constraints.maxWidth;

                  return Wrap(
                    spacing: 20,
                    runSpacing: 20,
                    children: [
                      SizedBox(
                        width: cardWidth,
                        child: _FeatureCard(
                          icon: Icons.assignment_outlined,
                          title: 'تقديم البلاغ',
                          description:
                              'أرسل تفاصيل الواقعة بطريقة منظمة '
                              'ومن دون الحاجة إلى إنشاء حساب.',
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _FeatureCard(
                          icon: Icons.folder_open_outlined,
                          title: 'تنظيم الأدلة',
                          description:
                              'أرفق المعلومات والملفات المرتبطة '
                              'بالبلاغ لتسهيل مراجعتها.',
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _FeatureCard(
                          icon: Icons.psychology_outlined,
                          title: 'تحليل مساعد',
                          description:
                              'استفد من تحليل أولي لنصوص التهديد '
                              'لمساعدة المختصين في المراجعة.',
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHowItWorks(double horizontalPadding) {
    return Container(
      key: _howItWorksKey,
      color: AppColors.backgroundSoft,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 64,
            ),
            child: Column(
              children: [
                const AppSectionTitle(
                  title: 'كيف تعمل المنصة؟',
                  subtitle:
                      'رحلة واضحة من تقديم البلاغ إلى مراجعته من المختصين.',
                  centered: true,
                ),
                const SizedBox(height: 36),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cardWidth = constraints.maxWidth >= 800
                        ? (constraints.maxWidth - 40) / 3
                        : constraints.maxWidth >= 550
                        ? (constraints.maxWidth - 20) / 2
                        : constraints.maxWidth;

                    return Wrap(
                      spacing: 20,
                      runSpacing: 20,
                      children: [
                        SizedBox(
                          width: cardWidth,
                          child: const _StepCard(
                            number: '01',
                            title: 'قدّم بلاغك',
                            description:
                                'أدخل المعلومات الأساسية وأرفق '
                                'ما يتوفر لديك من أدلة.',
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: const _StepCard(
                            number: '02',
                            title: 'مراجعة البلاغ',
                            description:
                                'يتم تنظيم البلاغ ليتمكن الموظف '
                                'المختص من مراجعته.',
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: const _StepCard(
                            number: '03',
                            title: 'تحليل ومتابعة',
                            description:
                                'تُستخدم أدوات التحليل المساعدة '
                                'لدعم المراجعة البشرية للبلاغ.',
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPrivacy(double horizontalPadding) {
    return Container(
      key: _privacyKey,
      color: AppColors.white,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 64,
            ),
            child: AppCard(
              backgroundColor: AppColors.backgroundSoft,
              borderColor: AppColors.backgroundSoft,
              padding: const EdgeInsets.all(28),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final content = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('خصوصيتك مهمة', style: AppTypography.heading2),
                      const SizedBox(height: 12),
                      const Text(
                        'نحرص على تقليل البيانات المطلوبة عند تقديم البلاغ، '
                        'وتقييد الوصول إلى واجهات المراجعة بالمستخدمين '
                        'المصرح لهم. وتظل مراجعة المختصين ضرورية '
                        'لأي نتائج يقدمها التحليل الآلي.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 15,
                          height: 1.9,
                        ),
                      ),
                    ],
                  );

                  if (constraints.maxWidth < 520) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.shield_outlined,
                          size: 48,
                          color: AppColors.primaryDark,
                        ),
                        const SizedBox(height: 16),
                        content,
                      ],
                    );
                  }

                  return Row(
                    children: [
                      const Icon(
                        Icons.shield_outlined,
                        size: 64,
                        color: AppColors.primaryDark,
                      ),
                      const SizedBox(width: 24),
                      Expanded(child: content),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(double horizontalPadding) {
    return Container(
      color: AppColors.textPrimary,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 28,
            ),
            child: Column(
              children: [
                const Text(
                  'سِياج | SIYAJ',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'منصة مساعدة للإبلاغ عن الابتزاز الإلكتروني',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 14),
                TextButton.icon(
                  onPressed: _openStaffLoginPage,
                  icon: const Icon(
                    Icons.admin_panel_settings_outlined,
                    size: 18,
                  ),
                  label: const Text('دخول الموظفين'),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                ),
                const SizedBox(height: 8),
                const Divider(color: Colors.white24),
                const SizedBox(height: 12),
                const Text(
                  '© 2026 SIYAJ',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroVisual extends StatelessWidget {
  const _HeroVisual();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 300),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.07),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.backgroundSoft,
              borderRadius: BorderRadius.circular(AppRadii.xl),
            ),
            child: const Icon(
              Icons.shield_outlined,
              color: AppColors.primaryDark,
              size: 66,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'خطوة آمنة نحو طلب المساعدة',
            textAlign: TextAlign.center,
            style: AppTypography.heading3,
          ),
          const SizedBox(height: 10),
          const Text(
            'ابدأ بتوضيح ما حدث، وساعد المختصين '
            'على فهم البلاغ ومراجعته.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, height: 1.8),
          ),
          const SizedBox(height: 24),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline, color: AppColors.success, size: 18),
              SizedBox(width: 8),
              Text(
                'الخصوصية أولوية',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.backgroundSoft,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Icon(icon, size: 28, color: AppColors.primaryDark),
          ),
          const SizedBox(height: 20),
          Text(title, style: AppTypography.heading3),
          const SizedBox(height: 10),
          Text(
            description,
            style: const TextStyle(
              color: AppColors.textSecondary,
              height: 1.8,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.number,
    required this.title,
    required this.description,
  });

  final String number;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            number,
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Text(title, style: AppTypography.heading3),
          const SizedBox(height: 10),
          Text(
            description,
            style: const TextStyle(
              color: AppColors.textSecondary,
              height: 1.8,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
