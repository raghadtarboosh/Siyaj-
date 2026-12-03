import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radii.dart';

class AiAnalysisCard extends StatelessWidget {
  const AiAnalysisCard({
    super.key,
    required this.result,
  });

  final Map<String, dynamic> result;

  String _value(dynamic input, [String fallback = 'غير محدد']) {
    if (input == null || input.toString().trim().isEmpty) {
      return fallback;
    }
    return input.toString();
  }

  String _threatLabel(dynamic input) {
    const labels = {
      'financial_extortion': 'ابتزاز مالي',
      'publication_threat': 'تهديد بالنشر',
      'coercion': 'إكراه أو تهديد',
      'other_threat': 'تهديد من نوع آخر',
      'unclear': 'تهديد غير واضح',
      'no_clear_threat': 'لا يوجد تهديد واضح',
    };

    return labels[input?.toString()] ?? 'غير محدد';
  }

  String _confidenceLabel(dynamic input) {
    const labels = {
      'high': 'مرتفعة',
      'medium': 'متوسطة',
      'low': 'منخفضة',
    };

    return labels[input?.toString()] ?? 'غير محددة';
  }

  String _indicatorLabel(dynamic input) {
    const labels = {
      'Financial demand': 'مطالبة مالية',
      'Publication threat': 'تهديد بالنشر',
      'Claim of possessing private content': 'ادعاء امتلاك محتوى خاص',
      'Possession of private content': 'ادعاء امتلاك محتوى خاص',
    };

    final original = input?.toString() ?? '';
    return labels[original] ?? _value(input);
  }

  String _missingLabel(dynamic input) {
    const labels = {
      'The specific monetary amount being demanded.':
          'قيمة المبلغ المالي المطلوب غير محددة.',
    };

    final original = input?.toString() ?? '';
    final normalized = original.toLowerCase();

    if (normalized.contains('monetary amount') ||
        normalized.contains('amount demanded') ||
        normalized.contains('specific amount')) {
      return 'قيمة المبلغ المالي المطلوب غير محددة.';
    }

    return labels[original] ?? _value(input);
  }

  Widget _heading(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryDark, size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoBox(String label, String content, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.backgroundSoft,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primaryDark, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  content,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final indicators = result['threat_indicators'] is List
        ? result['threat_indicators'] as List
        : <dynamic>[];

    final missing = result['missing_information'] is List
        ? result['missing_information'] as List
        : <dynamic>[];

    final moneyDemand = result['money_demand'] == true;
    final publicationThreat = result['publication_threat'] == true;
    final amount = result['money_amount'];
    final currency = result['money_currency'];

    final moneyText = !moneyDemand
        ? 'لم يتم رصد مطالبة مالية واضحة'
        : amount == null
            ? 'توجد مطالبة مالية، لكن المبلغ غير محدد'
            : '${_value(amount)} ${_value(currency, '')}'.trim();

    final confidence = _confidenceLabel(result['confidence']);

    return Card(
      color: AppColors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.psychology_outlined,
                  color: AppColors.primaryDark,
                  size: 27,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'نتيجة تحليل الذكاء الاصطناعي',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _badge(
                  _threatLabel(result['threat_type']),
                  AppColors.primaryDark,
                ),
                _badge(
                  'مستوى الثقة: $confidence',
                  confidence == 'مرتفعة'
                      ? AppColors.success
                      : AppColors.warning,
                ),
              ],
            ),

            _heading('ملخص التحليل', Icons.summarize_outlined),
            Text(
              _value(result['summary']),
              style: const TextStyle(
                color: AppColors.textPrimary,
                height: 1.8,
              ),
            ),

            _heading('مؤشرات التهديد والأدلة', Icons.manage_search),
            if (indicators.isEmpty)
              const Text('لم يتم استخراج مؤشرات تهديد.')
            else
              ...indicators.map((item) {
                final data = item is Map ? item : <dynamic, dynamic>{};

                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 9),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundSoft,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _indicatorLabel(data['indicator']),
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        'الدليل النصي: ${_value(data['evidence'])}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.7,
                        ),
                      ),
                    ],
                  ),
                );
              }),

            _heading('المطالبة المالية', Icons.payments_outlined),
            _infoBox(
              'تفاصيل المطالبة',
              moneyText,
              Icons.account_balance_wallet_outlined,
            ),

            _heading('تفاصيل التهديد', Icons.gpp_maybe_outlined),
            _infoBox(
              'التهديد بالنشر',
              publicationThreat
                  ? 'تم رصد تهديد بالنشر'
                  : 'لم يتم رصد تهديد بالنشر',
              Icons.public_outlined,
            ),
            const SizedBox(height: 9),
            _infoBox(
              'المهلة المحددة',
              _value(result['deadline']),
              Icons.timer_outlined,
            ),

            _heading('المعلومات الناقصة', Icons.info_outline),
            if (missing.isEmpty)
              const Text(
                'لم يحدد النموذج معلومات أساسية ناقصة.',
                style: TextStyle(color: AppColors.textSecondary),
              )
            else
              ...missing.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: AppColors.warning,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _missingLabel(item),
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            height: 1.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.backgroundSoft,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(color: AppColors.border),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: AppColors.primaryDark,
                  ),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'هذه النتيجة مساعدة للمراجعة والتحقق، وليست حكمًا أو قرارًا جنائيًا نهائيًا.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        height: 1.7,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

