import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/theme/app_colors.dart';
import 'tracking_page.dart';

class ReportSuccessPage extends StatefulWidget {
  final String referenceNumber;
  final String reportId;
  final String uploadToken;
  final List<PlatformFile> evidenceFiles;
  final List<int> evidenceFileSizes;

  const ReportSuccessPage({
    super.key,
    required this.referenceNumber,
    required this.reportId,
    required this.uploadToken,
    required this.evidenceFiles,
    required this.evidenceFileSizes,
  });

  @override
  State<ReportSuccessPage> createState() => _ReportSuccessPageState();
}

class _ReportSuccessPageState extends State<ReportSuccessPage> {
  bool _isUploading = false;
  bool _uploadSucceeded = false;
  String? _uploadError;

  @override
  void initState() {
    super.initState();

    if (widget.evidenceFiles.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _uploadEvidence();
        }
      });
    }
  }

  Future<void> _copyReference() async {
    await Clipboard.setData(ClipboardData(text: widget.referenceNumber));

    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('تم نسخ الرقم المرجعي بنجاح'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _uploadEvidence() async {
    if (_isUploading || _uploadSucceeded || widget.evidenceFiles.isEmpty) {
      return;
    }

    if (widget.reportId.isEmpty || widget.uploadToken.isEmpty) {
      setState(() {
        _uploadError =
            'تم حفظ البلاغ، لكن بيانات رفع الأدلة غير مكتملة. '
            'احتفظي بالرقم المرجعي.';
      });
      return;
    }

    setState(() {
      _isUploading = true;
      _uploadError = null;
    });

    try {
      final multipartFiles = <http.MultipartFile>[];

      for (final file in widget.evidenceFiles) {
        final bytes = await file.readAsBytes();

        if (bytes.isEmpty) {
          throw Exception('تعذرت قراءة أحد الملفات المختارة.');
        }

        multipartFiles.add(
          http.MultipartFile.fromBytes('files', bytes, filename: file.name),
        );
      }

      final response = await Supabase.instance.client.functions.invoke(
        'upload-evidence',
        headers: {'x-evidence-upload-token': widget.uploadToken},
        files: multipartFiles,
      );

      if (!mounted) return;

      final responseData = response.data;

      if (response.status >= 200 &&
          response.status < 300 &&
          responseData is Map &&
          responseData['success'] == true) {
        setState(() {
          _uploadSucceeded = true;
          _uploadError = null;
        });
      } else {
        final message = responseData is Map
            ? responseData['message']?.toString()
            : null;

        setState(() {
          _uploadError = message != null && message.isNotEmpty
              ? message
              : 'تم حفظ البلاغ، لكن تعذر رفع الأدلة. يمكنك إعادة المحاولة.';
        });
      }
    } on FunctionException catch (error) {
      if (!mounted) return;

      setState(() {
        _uploadError =
            'تم حفظ البلاغ، لكن خدمة رفع الأدلة لم تقبل الطلب '
            '(HTTP ${error.status}). يمكنك إعادة المحاولة إذا كان '
            'رمز الرفع ما زال صالحًا.';
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _uploadError =
            'تم حفظ البلاغ بنجاح، لكن حدث خطأ أثناء رفع الأدلة. '
            'يمكنك إعادة المحاولة.';
      });
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  void _openTrackingPage() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            TrackingPage(initialReferenceNumber: widget.referenceNumber),
      ),
    );
  }

  Future<void> _confirmCopyAndReturnHome() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            title: const Text('قبل العودة إلى الصفحة الرئيسية'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'هل نسخت رقم البلاغ المرجعي؟ ستحتاج إليه لمتابعة حالة بلاغك لاحقًا.',
                  style: TextStyle(height: 1.7),
                ),
                const SizedBox(height: 14),
                SelectableText(
                  widget.referenceNumber,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            actions: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    try {
                      await Clipboard.setData(
                        ClipboardData(text: widget.referenceNumber),
                      );

                      if (!mounted || !dialogContext.mounted) return;

                      Navigator.of(context).pop();
                      _returnHome();
                    } catch (_) {
                      if (!mounted) return;

                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text(
                              'تعذر نسخ الرقم المرجعي. يرجى المحاولة مرة أخرى.',
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'نسخ الرقم والعودة إلى الصفحة الرئيسية',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _returnHome() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  String _formatFileSize(int bytes) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Widget _buildEvidenceStatus() {
    if (widget.evidenceFiles.isEmpty) {
      return _statusContainer(
        icon: Icons.check_circle_outline,
        color: AppColors.primaryDark,
        title: 'لا توجد أدلة مرفقة',
        message: 'تم حفظ البلاغ بنجاح دون ملفات مرفقة.',
      );
    }

    if (_isUploading) {
      return _statusContainer(
        icon: Icons.cloud_upload_outlined,
        color: AppColors.primaryDark,
        title: 'جارٍ رفع الأدلة',
        message:
            'تم حفظ البلاغ، ويجري الآن رفع الملفات المرفقة. '
            'يرجى عدم إغلاق الصفحة.',
        showProgress: true,
      );
    }

    if (_uploadSucceeded) {
      return _statusContainer(
        icon: Icons.check_circle_outline,
        color: AppColors.primaryDark,
        title: 'تم رفع الأدلة بنجاح',
        message: 'تم حفظ البلاغ ورفع جميع الملفات المرفقة بنجاح.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _statusContainer(
          icon: Icons.warning_amber_rounded,
          color: AppColors.error,
          title: 'تم حفظ البلاغ، لكن تعذر رفع الأدلة',
          message:
              _uploadError ??
              'لم يكتمل رفع الملفات. يمكنك المحاولة مرة أخرى دون '
                  'إعادة تقديم البلاغ.',
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _isUploading ? null : _uploadEvidence,
            icon: const Icon(Icons.refresh),
            label: const Text('إعادة محاولة رفع الأدلة'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryDark,
              side: const BorderSide(color: AppColors.primaryDark),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'رمز رفع الأدلة صالح لمدة 15 دقيقة من وقت إصدار البلاغ. '
          'إذا انتهت صلاحيته فلن تنجح إعادة المحاولة بهذا الرمز.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            height: 1.6,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _statusContainer({
    required IconData icon,
    required Color color,
    required String title,
    required String message,
    bool showProgress = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 30, color: color),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.7,
              color: AppColors.textSecondary,
            ),
          ),
          if (showProgress) ...[
            const SizedBox(height: 14),
            const LinearProgressIndicator(
              color: AppColors.primaryDark,
              backgroundColor: AppColors.border,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReferenceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.backgroundSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          const Text(
            'الرقم المرجعي لبلاغك',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 13),
          SelectableText(
            widget.referenceNumber,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _copyReference,
            icon: const Icon(Icons.copy_outlined, size: 18),
            label: const Text('نسخ الرقم المرجعي'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryDark,
              side: const BorderSide(color: AppColors.primaryDark),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEvidenceFilesList() {
    if (widget.evidenceFiles.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'الملفات المرفقة',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          ...List.generate(widget.evidenceFiles.length, (index) {
            final file = widget.evidenceFiles[index];
            final size = widget.evidenceFileSizes[index];

            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                children: [
                  const Icon(
                    Icons.insert_drive_file_outlined,
                    size: 20,
                    color: AppColors.primaryDark,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      file.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatFileSize(size),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text(
            'تأكيد البلاغ',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          centerTitle: true,
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 82,
                      height: 82,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_circle_outline,
                        color: AppColors.primaryDark,
                        size: 48,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'تم استلام بلاغك بنجاح',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'شكرًا لثقتك. تم تسجيل البلاغ بنجاح، '
                      'واحتفظي بالرقم المرجعي لاستخدامه عند متابعة البلاغ.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.8,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 25),
                    _buildReferenceCard(),
                    const SizedBox(height: 18),
                    _buildEvidenceStatus(),
                    const SizedBox(height: 14),
                    _buildEvidenceFilesList(),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundSoft,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: AppColors.primaryDark,
                            size: 21,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'احتفظي بالرقم المرجعي في مكان آمن، '
                              'ولا تشاركيه مع أشخاص غير موثوقين؛ '
                              'فهو يُستخدم للاستعلام عن حالة البلاغ.',
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.7,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _openTrackingPage,
                        icon: const Icon(Icons.track_changes_outlined),
                        label: const Text('متابعة حالة البلاغ'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryDark,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _confirmCopyAndReturnHome,
                        icon: const Icon(Icons.home_outlined),
                        label: const Text('العودة إلى الرئيسية'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryDark,
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                      ),
                    ),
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
