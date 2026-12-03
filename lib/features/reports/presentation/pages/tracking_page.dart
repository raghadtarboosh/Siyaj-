import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

  bool _isLoading = false;
  bool _showResult = false;
  String? _errorMessage;
  String? _reportStatus;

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

  Future<void> _checkReference() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      setState(() {
        _showResult = false;
        _errorMessage = null;
        _reportStatus = null;
      });
      return;
    }

    final reference = _referenceController.text.trim().toUpperCase();

    setState(() {
      _isLoading = true;
      _showResult = false;
      _errorMessage = null;
      _reportStatus = null;
    });

    try {
      final response = await Supabase.instance.client.functions.invoke(
        'track-report',
        body: {'reference_number': reference},
      );

      if (!mounted) return;

      final responseData = response.data;

      if (response.status >= 200 &&
          response.status < 300 &&
          responseData is Map &&
          responseData['success'] == true) {
        final status = responseData['status']?.toString();

        if (status == null || status.isEmpty) {
          setState(() {
            _errorMessage = 'لم تصل حالة البلاغ بصورة صحيحة.';
          });
          return;
        }

        setState(() {
          _reportStatus = status;
          _showResult = true;
        });
      } else {
        final serverMessage = responseData is Map
            ? responseData['error']?.toString()
            : null;

        setState(() {
          _errorMessage =
              serverMessage ?? 'تعذر العثور على البلاغ بهذا الرقم المرجعي.';
        });
      }
    } on FunctionException catch (error) {
      if (!mounted) return;

      final details = error.details;
      final serverMessage = details is Map
          ? details['error']?.toString()
          : null;

      setState(() {
        _errorMessage =
            serverMessage ?? 'تعذر التحقق من البلاغ. يرجى المحاولة لاحقًا.';
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            'حدث خطأ أثناء متابعة البلاغ. تحقق من اتصالك وحاول مرة أخرى.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _statusLabel(String? status) {
    switch (status) {
      case 'new':
        return 'جديد';
      case 'under_review':
        return 'قيد المراجعة';
      case 'resolved':
        return 'تم الحل';
      case 'closed':
        return 'مغلق';
      default:
        return 'حالة غير معروفة';
    }
  }

  IconData _statusIcon(String? status) {
    switch (status) {
      case 'new':
        return Icons.fiber_new_rounded;
      case 'under_review':
        return Icons.hourglass_top_rounded;
      case 'resolved':
        return Icons.check_circle_outline_rounded;
      case 'closed':
        return Icons.lock_outline_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  Color _statusColor(String? status) {
    switch (status) {
      case 'resolved':
        return Colors.green.shade700;
      case 'closed':
        return AppColors.textSecondary;
      case 'new':
        return Colors.orange.shade800;
      case 'under_review':
        return AppColors.primaryDark;
      default:
        return AppColors.textSecondary;
    }
  }

  String? _validateReference(String? value) {
    final reference = value?.trim() ?? '';

    if (reference.isEmpty) {
      return 'يرجى إدخال الرقم المرجعي';
    }

    // Supports new random references and previously issued references.
    final isNewFormat = RegExp(
      r'^SYJ-[A-F0-9]{32}$',
      caseSensitive: false,
    ).hasMatch(reference);

    final isLegacyFormat = RegExp(
      r'^SYJ-\d{4}-\d{4}$',
      caseSensitive: false,
    ).hasMatch(reference);

    if (!isNewFormat && !isLegacyFormat) {
      return 'صيغة الرقم غير صحيحة. تحقق من الرقم الذي استلمته.';
    }

    return null;
  }

  void _clearResult() {
    if (_showResult || _errorMessage != null) {
      setState(() {
        _showResult = false;
        _errorMessage = null;
        _reportStatus = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(_reportStatus);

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
                            'أدخل الرقم المرجعي الذي حصلت عليه بعد تقديم البلاغ للاطلاع على آخر حالة له.',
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
                            autocorrect: false,
                            enableSuggestions: false,
                            decoration: InputDecoration(
                              labelText: 'الرقم المرجعي',
                              hintText: 'SYJ-XXXXXXXX...',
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
                            onChanged: (_) => _clearResult(),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: _isLoading ? null : _checkReference,
                              icon: _isLoading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.search_rounded),
                              label: Text(
                                _isLoading ? 'جارٍ التحقق...' : 'متابعة البلاغ',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryDark,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: AppColors.primaryDark
                                    .withValues(alpha: 0.6),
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
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.red.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(
                            color: Colors.red.shade800,
                            height: 1.6,
                          ),
                        ),
                      ),
                    ],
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
                                  color: statusColor.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _statusIcon(_reportStatus),
                                      color: statusColor,
                                      size: 17,
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      _statusLabel(_reportStatus),
                                      style: TextStyle(
                                        color: statusColor,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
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
