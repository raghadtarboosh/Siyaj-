import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radii.dart';
import '../../../../core/widgets/app_button.dart';
import '../../data/staff_auth_service.dart';
import '../widgets/ai_analysis_card.dart';
import '../widgets/staff_auth_gate.dart';

class StaffInboxPage extends StatefulWidget {
  const StaffInboxPage({super.key});

  @override
  State<StaffInboxPage> createState() => _StaffInboxPageState();
}

class _StaffInboxPageState extends State<StaffInboxPage> {
  StreamSubscription<AuthState>? _authSubscription;
  final List<_Report> _reports = [];

  bool _isLoading = true;
  bool _isRedirecting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadReports();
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

  Future<void> _loadReports() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final response = await Supabase.instance.client
          .from('reports')
          .select(
            'report_id, reference_number, victim_name, contact_method, '
            'contact_value, incident_description, incident_date, platform, '
            'threat_content, suspect_name, suspect_account, suspect_phone, '
            'status, created_at',
          )
          .order('created_at', ascending: false);

      final loadedReports = (response as List)
          .map((item) => _Report.fromMap(item as Map<String, dynamic>))
          .toList();

      if (!mounted) return;

      setState(() {
        _reports
          ..clear()
          ..addAll(loadedReports);
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = 'تعذر تحميل البلاغات. تأكدي من الاتصال وحاولي مرة أخرى.';
        _isLoading = false;
      });

      debugPrint('Failed to load reports: $error');
    }
  }

  Future<void> _verifyAccess() async {
    final valid = await StaffAuthService.hasValidStaffSession();

    if (!mounted || valid || _isRedirecting) return;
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
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر تسجيل الخروج حاليًا. يرجى المحاولة مرة أخرى'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openReport(_Report report) async {
    final updatedReport = await Navigator.of(context).push<_Report>(
      MaterialPageRoute<_Report>(
        builder: (_) => _StaffReportDetailsPage(report: report),
      ),
    );

    if (!mounted || updatedReport == null) return;

    setState(() {
      final index = _reports.indexWhere((item) => item.id == updatedReport.id);

      if (index != -1) {
        _reports[index] = updatedReport;
      }
    });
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
              tooltip: 'تحديث البلاغات',
              onPressed: _isLoading ? null : _loadReports,
              icon: const Icon(Icons.refresh),
            ),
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
                      '${_reports.length} بلاغات',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primaryDark,
                      ),
                    ),
                  )
                else if (_error != null)
                  _MessageView(
                    message: _error!,
                    icon: Icons.cloud_off_outlined,
                    action: TextButton.icon(
                      onPressed: _loadReports,
                      icon: const Icon(Icons.refresh),
                      label: const Text('إعادة المحاولة'),
                    ),
                  )
                else if (_reports.isEmpty)
                  const _MessageView(
                    message: 'لا توجد بلاغات مسجلة حاليًا.',
                    icon: Icons.inbox_outlined,
                  )
                else
                  ..._reports.map(
                    (report) => _ReportCard(
                      report: report,
                      onTap: () => _openReport(report),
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
    required this.id,
    required this.reference,
    required this.name,
    required this.platform,
    required this.date,
    required this.status,
    required this.description,
    required this.threat,
    required this.contactMethod,
    required this.contact,
    required this.suspectName,
    required this.suspectAccount,
    required this.suspectPhone,
  });

  final String id;
  final String reference;
  final String name;
  final String platform;
  final String date;
  final String status;
  final String description;
  final String threat;
  final String contactMethod;
  final String contact;
  final String suspectName;
  final String suspectAccount;
  final String suspectPhone;

  String get contactMethodLabel {
    switch (contactMethod.toLowerCase()) {
      case 'email':
        return 'البريد الإلكتروني';
      case 'phone':
        return 'رقم الهاتف';
      default:
        return contactMethod.isEmpty ? 'غير محدد' : contactMethod;
    }
  }

  factory _Report.fromMap(Map<String, dynamic> map) {
    final incidentDate = map['incident_date']?.toString();
    final createdAt = map['created_at']?.toString();

    var formattedDate = 'غير محدد';

    final dateValue = incidentDate?.isNotEmpty == true
        ? incidentDate
        : createdAt;

    if (dateValue != null) {
      final parsed = DateTime.tryParse(dateValue);

      if (parsed != null) {
        formattedDate =
            '${parsed.year}-${parsed.month.toString().padLeft(2, '0')}-${parsed.day.toString().padLeft(2, '0')}';
      }
    }

    return _Report(
      id: map['report_id']?.toString() ?? '',
      reference: map['reference_number']?.toString() ?? 'غير متوفر',
      name: map['victim_name']?.toString() ?? 'غير معروف',
      platform: map['platform']?.toString() ?? 'غير معروف',
      date: formattedDate,
      status: map['status']?.toString() ?? 'new',
      description: map['incident_description']?.toString() ?? '',
      threat: map['threat_content']?.toString() ?? '',
      contactMethod: map['contact_method']?.toString() ?? '',
      contact: map['contact_value']?.toString() ?? 'غير متوفر',
      suspectName: map['suspect_name']?.toString() ?? '',
      suspectAccount: map['suspect_account']?.toString() ?? '',
      suspectPhone: map['suspect_phone']?.toString() ?? '',
    );
  }

  String get statusLabel {
    switch (status.toLowerCase()) {
      case 'new':
        return 'جديد';
      case 'under_review':
        return 'قيد المراجعة';
      case 'closed':
        return 'مغلق';
      case 'resolved':
        return 'تم الحل';
      default:
        return status;
    }
  }

  _Report copyWith({String? status}) {
    return _Report(
      id: id,
      reference: reference,
      name: name,
      platform: platform,
      date: date,
      status: status ?? this.status,
      description: description,
      threat: threat,
      contactMethod: contactMethod,
      contact: contact,
      suspectName: suspectName,
      suspectAccount: suspectAccount,
      suspectPhone: suspectPhone,
    );
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({required this.message, required this.icon, this.action});

  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 45),
      child: Column(
        children: [
          Icon(icon, size: 42, color: AppColors.textSecondary),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          ?action,
        ],
      ),
    );
  }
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
                _StatusLabel(status: report.statusLabel),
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

class _Evidence {
  const _Evidence({
    required this.id,
    required this.fileName,
    required this.fileType,
    required this.mimeType,
    required this.fileSize,
    required this.storagePath,
    required this.uploadStatus,
    required this.uploadedAt,
  });

  final String id;
  final String fileName;
  final String fileType;
  final String mimeType;
  final int fileSize;
  final String storagePath;
  final String uploadStatus;
  final String? uploadedAt;

  factory _Evidence.fromMap(Map<String, dynamic> map) {
    return _Evidence(
      id: map['evidence_id']?.toString() ?? '',
      fileName: map['file_name']?.toString() ?? 'ملف بدون اسم',
      fileType: map['file_type']?.toString() ?? 'غير محدد',
      mimeType: map['mime_type']?.toString() ?? 'غير محدد',
      fileSize: (map['file_size'] as num?)?.toInt() ?? 0,
      storagePath: map['storage_path']?.toString() ?? '',
      uploadStatus: map['upload_status']?.toString() ?? 'unknown',
      uploadedAt: map['uploaded_at']?.toString(),
    );
  }

  String get fileSizeLabel {
    if (fileSize < 1024) {
      return '$fileSize B';
    }

    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    }

    return '${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  String get statusLabel {
    switch (uploadStatus.toLowerCase()) {
      case 'uploaded':
        return 'تم الرفع';
      case 'pending':
        return 'قيد المعالجة';
      case 'failed':
        return 'فشل الرفع';
      default:
        return uploadStatus;
    }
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

  late String _selectedStatus;

  bool _isAuthorized = true;
  bool _isRedirecting = false;
  bool _isSavingStatus = false;
  bool _isAnalyzing = false;

  bool _isLoadingEvidence = true;
  String? _evidenceError;

  final List<_Evidence> _evidenceFiles = [];
  final Set<String> _downloadingEvidenceIds = {};

  Map<String, dynamic>? _analysisResult;

  static const Map<String, String> _statusOptions = {
    'new': 'جديد',
    'under_review': 'قيد المراجعة',
    'closed': 'مغلق',
    'resolved': 'تم الحل',
  };

  @override
  void initState() {
    super.initState();

    _selectedStatus = _statusOptions.containsKey(widget.report.status)
        ? widget.report.status
        : 'new';

    _checkSession();
    _loadSavedAnalysis();
    _loadEvidence();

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

  Future<void> _loadEvidence() async {
    if (!mounted) return;

    setState(() {
      _isLoadingEvidence = true;
      _evidenceError = null;
    });

    try {
      final validSession = await StaffAuthService.hasValidStaffSession();

      if (!mounted) return;

      if (!validSession) {
        await _checkSession();
        return;
      }

      final response = await Supabase.instance.client
          .from('evidence')
          .select(
            'evidence_id, file_name, file_type, mime_type, file_size, '
            'storage_path, upload_status, uploaded_at',
          )
          .eq('report_id', widget.report.id)
          .order('uploaded_at', ascending: true);

      final loadedEvidence = (response as List)
          .map((item) => _Evidence.fromMap(item as Map<String, dynamic>))
          .toList();

      if (!mounted) return;

      setState(() {
        _evidenceFiles
          ..clear()
          ..addAll(loadedEvidence);
        _isLoadingEvidence = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _evidenceError = 'تعذر تحميل الأدلة. تحققي من الاتصال وحاولي مرة أخرى.';
        _isLoadingEvidence = false;
      });

      debugPrint('Failed to load evidence: $error');
    }
  }

  Future<void> _downloadEvidence(_Evidence evidence) async {
    if (_downloadingEvidenceIds.contains(evidence.id)) return;

    if (evidence.storagePath.trim().isEmpty) {
      _showMessage('مسار الملف غير متوفر، ولا يمكن تنزيله.');
      return;
    }

    if (evidence.uploadStatus.toLowerCase() != 'uploaded') {
      _showMessage('هذا الملف لم يكتمل رفعه بعد.');
      return;
    }

    final validSession = await StaffAuthService.hasValidStaffSession();

    if (!mounted) return;

    if (!validSession) {
      await _checkSession();
      return;
    }

    setState(() {
      _downloadingEvidenceIds.add(evidence.id);
    });

    try {
      // إنشاء رابط مؤقت للموظف من الـPrivate Bucket.
      // صلاحية الرابط 60 ثانية فقط.
      final signedUrl = await Supabase.instance.client.storage
          .from('siyaj-evidence')
          .createSignedUrl(evidence.storagePath, 60);

      if (!mounted) return;

      final downloadResponse = await http.get(Uri.parse(signedUrl));

      if (!mounted) return;

      if (downloadResponse.statusCode != 200) {
        throw Exception(
          'تعذر تنزيل الملف (HTTP ${downloadResponse.statusCode}).',
        );
      }

      if (downloadResponse.bodyBytes.isEmpty) {
        throw Exception('الملف الذي تم تنزيله فارغ.');
      }

      // يعرض نافذة حفظ الملف أو يبدأ التنزيل حسب المنصة.
      await FilePicker.saveFile(
        fileName: evidence.fileName,
        bytes: downloadResponse.bodyBytes,
      );

      if (!mounted) return;

      _showMessage('تم تجهيز الملف للتنزيل.');
    } on StorageException catch (error) {
      if (!mounted) return;

      _showMessage(
        'تعذر الوصول إلى الملف. تحققي من صلاحيات التخزين: ${error.message}',
      );
    } catch (error) {
      if (!mounted) return;

      _showMessage('تعذر تنزيل الملف. يرجى المحاولة مرة أخرى.');

      debugPrint('Failed to download evidence: $error');
    } finally {
      if (mounted) {
        setState(() {
          _downloadingEvidenceIds.remove(evidence.id);
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _saveStatus() async {
    if (_isSavingStatus || _selectedStatus == widget.report.status) {
      return;
    }

    setState(() => _isSavingStatus = true);

    try {
      await Supabase.instance.client
          .from('reports')
          .update({'status': _selectedStatus})
          .eq('report_id', widget.report.id);

      if (!mounted) return;

      final updatedReport = widget.report.copyWith(status: _selectedStatus);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم تحديث حالة البلاغ بنجاح'),
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.of(context).pop(updatedReport);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر تحديث حالة البلاغ: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSavingStatus = false);
      }
    }
  }

  Future<void> _loadSavedAnalysis() async {
    try {
      final validSession = await StaffAuthService.hasValidStaffSession();

      if (!mounted || !validSession) return;

      final savedAnalysis = await Supabase.instance.client
          .from('ai_analysis')
          .select('analysis_result')
          .eq('report_id', widget.report.id)
          .eq('analysis_status', 'completed')
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (!mounted || savedAnalysis == null) return;

      final result = savedAnalysis['analysis_result'];

      if (result is Map) {
        setState(() {
          _analysisResult = Map<String, dynamic>.from(result);
        });
      }
    } catch (error) {
      debugPrint('Failed to load saved AI analysis: $error');
    }
  }

  Future<void> _analyzeReport() async {
    if (_isAnalyzing) return;

    if (widget.report.id.trim().isEmpty) {
      _showMessage('معرّف البلاغ غير متوفر.');
      return;
    }

    final validSession = await StaffAuthService.hasValidStaffSession();

    if (!mounted) return;

    if (!validSession) {
      await _checkSession();
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _analysisResult = null;
    });

    try {
      final response = await Supabase.instance.client.functions.invoke(
        'analyze-report',
        body: {'report_id': widget.report.id},
      );

      if (!mounted) return;

      final data = response.data;

      if (response.status < 200 || response.status >= 300) {
        throw Exception('Analysis request failed.');
      }

      if (data is! Map || data['success'] != true) {
        throw Exception('Invalid analysis response.');
      }

      final result = data['result'];

      if (result is! Map) {
        throw Exception('Analysis result is missing.');
      }

      setState(() {
        _analysisResult = Map<String, dynamic>.from(result);
      });
    } on FunctionException catch (error) {
      if (!mounted) return;

      _showMessage(
        'تعذر تنفيذ التحليل (HTTP ${error.status}). '
        'تحققي من صلاحية الجلسة وإعدادات الوظيفة.',
      );
    } catch (error) {
      if (!mounted) return;

      _showMessage('تعذر تحليل البلاغ. تحققي من الاتصال وحاولي مجددًا.');

      debugPrint('Failed to analyze report: $error');
    } finally {
      if (mounted) {
        setState(() => _isAnalyzing = false);
      }
    }
  }

  Widget _buildEvidenceSection() {
    return _DetailSection(
      title: 'الأدلة الرقمية',
      children: [
        if (_isLoadingEvidence)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primaryDark),
            ),
          )
        else if (_evidenceError != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _evidenceError!,
                style: const TextStyle(color: AppColors.error, height: 1.6),
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: _loadEvidence,
                icon: const Icon(Icons.refresh),
                label: const Text('إعادة تحميل الأدلة'),
              ),
            ],
          )
        else if (_evidenceFiles.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'لا توجد أدلة رقمية مرفقة بهذا البلاغ.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          )
        else ...[
          Text(
            'عدد الملفات: ${_evidenceFiles.length}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          ..._evidenceFiles.map(_buildEvidenceItem),
        ],
      ],
    );
  }

  Widget _buildEvidenceItem(_Evidence evidence) {
    final isDownloading = _downloadingEvidenceIds.contains(evidence.id);

    final canDownload =
        evidence.storagePath.isNotEmpty &&
        evidence.uploadStatus.toLowerCase() == 'uploaded';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.backgroundSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.insert_drive_file_outlined,
                color: AppColors.primaryDark,
                size: 25,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(
                      evidence.fileName,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'النوع: ${evidence.fileType}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'MIME: ${evidence.mimeType}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'الحجم: ${evidence.fileSizeLabel}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'الحالة: ${evidence.statusLabel}',
                      style: TextStyle(
                        color: canDownload
                            ? AppColors.primaryDark
                            : AppColors.error,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: !canDownload || isDownloading
                  ? null
                  : () => _downloadEvidence(evidence),
              icon: isDownloading
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download_outlined, size: 18),
              label: Text(
                isDownloading ? 'جارٍ تجهيز التنزيل...' : 'تنزيل الملف',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryDark,
                side: const BorderSide(color: AppColors.primaryDark),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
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
                    _DetailRow(
                      label: 'وسيلة التواصل',
                      value: report.contactMethodLabel,
                    ),
                    _DetailRow(label: 'بيانات التواصل', value: report.contact),
                    _DetailRow(label: 'المنصة', value: report.platform),
                    _DetailRow(label: 'تاريخ الواقعة', value: report.date),
                    _DetailRow(label: 'حالة البلاغ', value: report.statusLabel),
                  ],
                ),
                const SizedBox(height: 16),
                _DetailSection(
                  title: 'معلومات المشتبه به',
                  children: [
                    _DetailRow(
                      label: 'الاسم',
                      value: report.suspectName.isEmpty
                          ? 'غير متوفر'
                          : report.suspectName,
                    ),
                    _DetailRow(
                      label: 'الحساب',
                      value: report.suspectAccount.isEmpty
                          ? 'غير متوفر'
                          : report.suspectAccount,
                    ),
                    _DetailRow(
                      label: 'رقم الهاتف',
                      value: report.suspectPhone.isEmpty
                          ? 'غير متوفر'
                          : report.suspectPhone,
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // تحميل الأدلة يحدث داخل صفحة التفاصيل فقط.
                _buildEvidenceSection(),

                const SizedBox(height: 16),
                _DetailSection(
                  title: 'تحديث حالة البلاغ',
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _selectedStatus,
                      decoration: const InputDecoration(
                        labelText: 'الحالة الجديدة',
                        border: OutlineInputBorder(),
                      ),
                      items: _statusOptions.entries
                          .map(
                            (entry) => DropdownMenuItem<String>(
                              value: entry.key,
                              child: Text(entry.value),
                            ),
                          )
                          .toList(),
                      onChanged: _isSavingStatus
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() {
                                  _selectedStatus = value;
                                });
                              }
                            },
                    ),
                    const SizedBox(height: 14),
                    AppButton(
                      label: _isSavingStatus
                          ? 'جارٍ حفظ الحالة...'
                          : 'حفظ الحالة',
                      icon: Icons.save_outlined,
                      onPressed:
                          _isSavingStatus || _selectedStatus == report.status
                          ? null
                          : _saveStatus,
                      isExpanded: true,
                    ),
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
                  label: _isAnalyzing
                      ? 'جارٍ تحليل الرسالة...'
                      : 'تحليل الرسالة',
                  icon: Icons.psychology_outlined,
                  onPressed: _isAnalyzing ? null : _analyzeReport,
                  isLoading: _isAnalyzing,
                  isExpanded: true,
                ),
                if (_analysisResult != null) ...[
                  const SizedBox(height: 16),
                  AiAnalysisCard(result: _analysisResult!),
                ],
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
