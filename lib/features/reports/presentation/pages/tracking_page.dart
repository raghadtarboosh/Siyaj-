import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

class TrackingPage extends StatefulWidget {
  const TrackingPage({super.key, this.initialReferenceNumber});

  final String? initialReferenceNumber;

  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _referenceController;
  bool _showResult = false;

  @override
  void initState() {
    super.initState();
    _referenceController = TextEditingController(
      text: widget.initialReferenceNumber ?? '',
    );
  }

  @override
  void dispose() {
    _referenceController.dispose();
    super.dispose();
  }

  void _checkReference() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      setState(() => _showResult = false);
      return;
    }

    setState(() => _showResult = true);
  }

  String? _validateReference(String? value) {
    final reference = value?.trim() ?? '';
    if (reference.isEmpty) {
      return 'يرجى إدخال الرقم المرجعي';
    }
    if (!RegExp(r'^SIY-\d{5,}$', caseSensitive: false).hasMatch(reference)) {
      return 'صيغة الرقم غير صحيحة. مثال: SIY-12345678';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text(
            'متابعة بلاغ',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          centerTitle: true,
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 650),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundSoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.manage_search_rounded,
                            color: AppColors.primaryDark,
                            size: 38,
                          ),
                          SizedBox(height: 14),
                          Text(
                            'تابع حالة البلاغ',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'أدخل الرقم المرجعي للاطلاع على آخر حالة للبلاغ.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              height: 1.8,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _referenceController,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.center,
                            textCapitalization: TextCapitalization.characters,
                            decoration: InputDecoration(
                              labelText: 'الرقم المرجعي',
                              hintText: 'SIY-12345678',
                              prefixIcon: const Icon(Icons.tag_rounded),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(13),
                                borderSide: BorderSide(
                                  color: AppColors.primaryDark.withValues(
                                    alpha: 0.22,
                                  ),
                                ),
                              ),
                            ),
                            validator: _validateReference,
                            onChanged: (_) {
                              if (_showResult) {
                                setState(() => _showResult = false);
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: _checkReference,
                              icon: const Icon(Icons.search_rounded),
                              label: const Text(
                                'متابعة البلاغ',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryDark,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_showResult) ...[
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppColors.primaryDark.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.assignment_turned_in_outlined,
                                  color: AppColors.primaryDark,
                                ),
                                SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    'تفاصيل حالة البلاغ',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 17,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'الرقم المرجعي',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              _referenceController.text.trim().toUpperCase(),
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                color: AppColors.primaryDark,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Divider(height: 28),
                            const Text(
                              'حالة البلاغ',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryDark.withValues(
                                    alpha: 0.10,
                                  ),
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: const Text(
                                  'قيد المراجعة',
                                  style: TextStyle(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
