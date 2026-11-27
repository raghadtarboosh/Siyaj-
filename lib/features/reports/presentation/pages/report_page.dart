import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import 'success_page.dart';

enum ContactMethod { email, phone }

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  final _formKey = GlobalKey<FormState>();

  // مفاتيح للوصول إلى أول حقل يحتاج إلى تصحيح.
  final _nameFieldKey = GlobalKey();
  final _contactFieldKey = GlobalKey();
  final _dateFieldKey = GlobalKey();
  final _platformFieldKey = GlobalKey();
  final _descriptionFieldKey = GlobalKey();
  final _threatFieldKey = GlobalKey();
  final _privacySectionKey = GlobalKey();

  bool _showValidationSummary = false;

  final _nameController = TextEditingController();
  final _contactController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _threatController = TextEditingController();
  final _suspectNameController = TextEditingController();
  final _suspectAccountController = TextEditingController();
  final _suspectPhoneController = TextEditingController();

  ContactMethod _contactMethod = ContactMethod.email;
  String? _platform;
  DateTime? _incidentDate;

  final List<PlatformFile> _evidenceFiles = [];

  // نخزن أحجام الملفات في قائمة متزامنة مع قائمة الملفات.
  final List<int> _evidenceFileSizes = [];

  bool _isPickingFiles = false;
  bool _privacyAccepted = false;

  static const int _maxFileSize = 20 * 1024 * 1024;

  static const List<String> _platforms = [
    'واتساب',
    'إنستغرام',
    'فيسبوك',
    'تيليجرام',
    'سناب شات',
    'تيك توك',
    'إكس (تويتر سابقًا)',
    'البريد الإلكتروني',
    'موقع إلكتروني',
    'أخرى',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _descriptionController.dispose();
    _threatController.dispose();
    _suspectNameController.dispose();
    _suspectAccountController.dispose();
    _suspectPhoneController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  Future<void> _selectIncidentDate() async {
    final now = DateTime.now();

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _incidentDate ?? now,
      firstDate: DateTime(2000),
      lastDate: now,
      helpText: 'تحديد تاريخ الواقعة',
      cancelText: 'إلغاء',
      confirmText: 'تأكيد',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme
                .copyWith(primary: AppColors.primaryDark),
          ),
          child: child!,
        );
      },
    );

    if (selectedDate != null && mounted) {
      setState(() => _incidentDate = selectedDate);
    }
  }

  // اختيار الأدلة الرقمية - متوافق مع file_picker 12 و13.
  Future<void> _pickEvidence() async {
    if (_isPickingFiles) return;

    setState(() => _isPickingFiles = true);

    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'jpg',
          'jpeg',
          'png',
          'webp',
          'pdf',
          'mp4',
          'mp3',
          'txt',
        ],
      );

      if (!mounted) return;

      if (result.isNotEmpty) {
        final newFiles = <PlatformFile>[];
        final newFileSizes = <int>[];

        var oversizedCount = 0;
        var unreadableCount = 0;

        for (final file in result) {
          // قراءة الحجم بالطريقة الجديدة.
          final int? fileSize = file.lengthSync() ?? await file.length();

          if (!mounted) return;

          // لا نقبل ملفًا تعذّر التحقق من حجمه.
          if (fileSize == null) {
            unreadableCount++;
            continue;
          }

          if (fileSize > _maxFileSize) {
            oversizedCount++;
            continue;
          }

          final alreadyAdded = _evidenceFiles.asMap().entries.any(
            (entry) =>
                entry.value.name == file.name &&
                _evidenceFileSizes[entry.key] == fileSize,
          );

          if (!alreadyAdded) {
            newFiles.add(file);
            newFileSizes.add(fileSize);
          }
        }

        if (!mounted) return;

        setState(() {
          _evidenceFiles.addAll(newFiles);
          _evidenceFileSizes.addAll(newFileSizes);
        });

        if (oversizedCount > 0) {
          _showMessage('تم تجاهل $oversizedCount ملف يتجاوز 20 ميجابايت.');
        }

        if (unreadableCount > 0) {
          _showMessage(
            'تعذر قراءة حجم $unreadableCount ملف، لذلك لم تتم إضافته.',
          );
        }

        if (newFiles.isNotEmpty &&
            oversizedCount == 0 &&
            unreadableCount == 0) {
          _showMessage('تم اختيار ${newFiles.length} ملف بنجاح.');
        }
      }
    } catch (_) {
      if (mounted) {
        _showMessage('تعذر اختيار الملفات. يرجى المحاولة مرة أخرى.');
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingFiles = false);
      }
    }
  }

  void _removeEvidence(int index) {
    setState(() {
      _evidenceFiles.removeAt(index);
      _evidenceFileSizes.removeAt(index);
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  String? _validateContact(String? value) {
    final contact = value?.trim() ?? '';

    if (contact.isEmpty) {
      return 'بيانات التواصل مطلوبة';
    }

    if (_contactMethod == ContactMethod.email) {
      final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

      if (!emailPattern.hasMatch(contact)) {
        return 'صيغة البريد الإلكتروني غير صحيحة';
      }
    } else {
      final phonePattern = RegExp(r'^\+?[0-9\s()-]{7,20}$');

      if (!phonePattern.hasMatch(contact)) {
        return 'صيغة رقم الهاتف غير صحيحة';
      }
    }

    return null;
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'هذا الحقل مطلوب';
    }

    return null;
  }

  String? _descriptionValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'يرجى وصف الواقعة';
    }

    if (value.trim().length < 20) {
      return 'يرجى كتابة تفاصيل أكثر (20 حرفًا على الأقل)';
    }

    return null;
  }

  void _scrollToField(GlobalKey fieldKey) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final fieldContext = fieldKey.currentContext;
      if (fieldContext == null) return;

      Scrollable.ensureVisible(
        fieldContext,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
        alignment: 0.16,
      );
    });
  }

  GlobalKey? _findFirstInvalidFieldKey() {
    if (_nameController.text.trim().length < 2) {
      return _nameFieldKey;
    }

    if (_validateContact(_contactController.text) != null) {
      return _contactFieldKey;
    }

    if (_incidentDate == null) {
      return _dateFieldKey;
    }

    if (_platform == null || _platform!.isEmpty) {
      return _platformFieldKey;
    }

    if (_descriptionValidator(_descriptionController.text) != null) {
      return _descriptionFieldKey;
    }

    if (_requiredValidator(_threatController.text) != null) {
      return _threatFieldKey;
    }

    if (!_privacyAccepted) {
      return _privacySectionKey;
    }

    return null;
  }

  void _validateReport() {
    final isFormValid = _formKey.currentState?.validate() ?? false;
    final isPrivacyAccepted = _privacyAccepted;

    if (!isFormValid || !isPrivacyAccepted) {
      setState(() => _showValidationSummary = true);

      final firstInvalidField = _findFirstInvalidFieldKey();
      if (firstInvalidField != null) {
        _scrollToField(firstInvalidField);
      }

      return;
    }

    setState(() => _showValidationSummary = false);

    // إنشاء الرقم المرجعي الذي يُعرض بعد إكمال نموذج البلاغ.
    final referenceNumber =
        'SIY-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';

    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) =>
            ReportSuccessPage(referenceNumber: referenceNumber),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    IconData? icon,
    String? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixText: suffix,
      prefixIcon: icon == null ? null : Icon(icon),
      filled: true,
      fillColor: AppColors.backgroundSoft.withValues(alpha: 0.35),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AppColors.error),
      ),
    );
  }

  Widget _textField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required String? Function(String?) validator,
    Key? fieldKey,
    IconData? icon,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      key: fieldKey,
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      textDirection: TextDirection.rtl,
      decoration: _inputDecoration(label: label, hint: hint, icon: icon),
      validator: validator,
    );
  }

  Widget _sectionHeader({
    required String number,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.backgroundSoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            number,
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.6,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.65)),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.035),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildContactSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            number: '01',
            title: 'بيانات مقدم البلاغ',
            subtitle: 'نحتاج إلى معلومات أساسية ووسيلة تواصل للمتابعة.',
          ),
          const SizedBox(height: 22),
          _textField(
            label: 'اسم مقدم البلاغ',
            controller: _nameController,
            fieldKey: _nameFieldKey,
            hint: 'الاسم الكامل',
            icon: Icons.person_outline,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'الاسم مطلوب';
              }

              if (value.trim().length < 2) {
                return 'يرجى إدخال اسم صحيح';
              }

              return null;
            },
          ),
          const SizedBox(height: 18),
          const Text(
            'وسيلة التواصل المفضلة',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<ContactMethod>(
            initialValue: _contactMethod,
            isExpanded: true,
            decoration: _inputDecoration(
              label: 'وسيلة التواصل',
              icon: Icons.contact_mail_outlined,
            ),
            items: const [
              DropdownMenuItem(
                value: ContactMethod.email,
                child: Text('البريد الإلكتروني'),
              ),
              DropdownMenuItem(
                value: ContactMethod.phone,
                child: Text('رقم الهاتف'),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _contactMethod = value;
                  _contactController.clear();
                });
              }
            },
          ),
          const SizedBox(height: 18),
          _textField(
            label: _contactMethod == ContactMethod.email
                ? 'البريد الإلكتروني'
                : 'رقم الهاتف',
            controller: _contactController,
            fieldKey: _contactFieldKey,
            hint: _contactMethod == ContactMethod.email
                ? 'example@email.com'
                : '+967 7XX XXX XXX',
            icon: _contactMethod == ContactMethod.email
                ? Icons.email_outlined
                : Icons.phone_outlined,
            keyboardType: _contactMethod == ContactMethod.email
                ? TextInputType.emailAddress
                : TextInputType.phone,
            validator: _validateContact,
          ),
          const SizedBox(height: 10),
          const Text(
            'بيانات التواصل مطلوبة حتى تتمكن الجهة المختصة من التواصل معك.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIncidentSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            number: '02',
            title: 'تفاصيل الواقعة',
            subtitle: 'تفاصيل تساعد على فهم ما حدث ومراجعة البلاغ.',
          ),
          const SizedBox(height: 22),
          FormField<DateTime>(
            key: _dateFieldKey,
            validator: (_) {
              if (_incidentDate == null) {
                return 'تاريخ الواقعة مطلوب';
              }

              return null;
            },
            builder: (field) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () async {
                      await _selectIncidentDate();
                      field.didChange(_incidentDate);
                    },
                    borderRadius: BorderRadius.circular(13),
                    child: InputDecorator(
                      decoration: _inputDecoration(
                        label: 'تاريخ الواقعة',
                        icon: Icons.calendar_month_outlined,
                      ).copyWith(errorText: field.errorText),
                      child: Text(
                        _incidentDate == null
                            ? 'لم يتم تحديد تاريخ الواقعة'
                            : _formatDate(_incidentDate!),
                        style: TextStyle(
                          color: _incidentDate == null
                              ? AppColors.textMuted
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            key: _platformFieldKey,
            initialValue: _platform,
            isExpanded: true,
            decoration: _inputDecoration(
              label: 'المنصة التي حدثت عليها الواقعة',
              icon: Icons.language_outlined,
            ),
            items: _platforms.map((platform) {
              return DropdownMenuItem(value: platform, child: Text(platform));
            }).toList(),
            onChanged: (value) {
              setState(() => _platform = value);
            },
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'يرجى اختيار المنصة';
              }

              return null;
            },
          ),
          const SizedBox(height: 18),
          _textField(
            label: 'وصف الواقعة',
            controller: _descriptionController,
            fieldKey: _descriptionFieldKey,
            hint: 'تفاصيل الواقعة وكيف بدأ التهديد...',
            icon: Icons.description_outlined,
            maxLines: 5,
            validator: _descriptionValidator,
          ),
          const SizedBox(height: 18),
          _textField(
            label: 'نص التهديد',
            controller: _threatController,
            fieldKey: _threatFieldKey,
            hint: 'نص الرسالة أو التهديد كما ورد...',
            icon: Icons.chat_bubble_outline,
            maxLines: 5,
            validator: _requiredValidator,
          ),
        ],
      ),
    );
  }

  Widget _buildSuspectSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            number: '03',
            title: 'معلومات المشتبه به',
            subtitle:
                'هذه المعلومات اختيارية، ويمكن تركها فارغة عند عدم توفرها.',
          ),
          const SizedBox(height: 22),
          _textField(
            label: 'اسم المشتبه به (اختياري)',
            controller: _suspectNameController,
            hint: 'الاسم إن كان معروفًا',
            icon: Icons.person_search_outlined,
            validator: (_) => null,
          ),
          const SizedBox(height: 18),
          _textField(
            label: 'حساب المشتبه به (اختياري)',
            controller: _suspectAccountController,
            hint: '@username',
            icon: Icons.alternate_email,
            validator: (_) => null,
          ),
          const SizedBox(height: 18),
          _textField(
            label: 'رقم المشتبه به (اختياري)',
            controller: _suspectPhoneController,
            hint: 'رقم الهاتف إن كان معروفًا',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            validator: (_) => null,
          ),
        ],
      ),
    );
  }

  Widget _buildEvidenceSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            number: '04',
            title: 'الأدلة الرقمية',
            subtitle: 'إرفاق الأدلة اختياري، ويساعد في توضيح تفاصيل الواقعة.',
          ),
          const SizedBox(height: 20),
          InkWell(
            onTap: _isPickingFiles ? null : _pickEvidence,
            borderRadius: BorderRadius.circular(15),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.backgroundSoft.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.65),
                  width: 1.3,
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: const BoxDecoration(
                      color: AppColors.backgroundMuted,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isPickingFiles
                          ? Icons.hourglass_top
                          : Icons.cloud_upload_outlined,
                      color: AppColors.primaryDark,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 13),
                  Text(
                    _isPickingFiles
                        ? 'جارٍ اختيار الملفات...'
                        : 'اختيار الملفات من الجهاز',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'صور، PDF، فيديو، صوت أو ملفات نصية',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'الحد الأقصى 20 ميجابايت لكل ملف',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ),
          if (_evidenceFiles.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'الملفات المختارة (${_evidenceFiles.length})',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            ...List.generate(_evidenceFiles.length, (index) {
              final file = _evidenceFiles[index];
              final fileSize = _evidenceFileSizes[index];

              return Container(
                margin: const EdgeInsets.only(bottom: 9),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.backgroundSoft.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.insert_drive_file_outlined,
                      color: AppColors.primaryDark,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            file.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'إزالة الملف',
                      onPressed: () => _removeEvidence(index),
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildPrivacySection() {
    return Material(
      key: _privacySectionKey,
      color: AppColors.backgroundSoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.15)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: CheckboxListTile(
          value: _privacyAccepted,
          onChanged: (value) {
            setState(() => _privacyAccepted = value ?? false);
          },
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          activeColor: AppColors.primaryDark,
          title: const Text(
            'أقر بأن المعلومات التي قدمتها صحيحة حسب علمي، '
            'وأوافق على استخدامها لمراجعة البلاغ والتواصل بشأنه.',
            style: TextStyle(
              fontSize: 13,
              height: 1.7,
              color: AppColors.textPrimary,
            ),
          ),
        ),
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
            'تقديم بلاغ جديد',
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
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(19),
                        decoration: BoxDecoration(
                          color: AppColors.backgroundSoft,
                          borderRadius: BorderRadius.circular(17),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.shield_outlined,
                              color: AppColors.primaryDark,
                              size: 30,
                            ),
                            SizedBox(width: 13),
                            Expanded(
                              child: Text(
                                'يمكن تقديم البلاغ دون إنشاء حساب. '
                                'يرجى إدخال البيانات المتاحة، وتجنب '
                                'مشاركة معلومات غير ضرورية.',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  height: 1.8,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_showValidationSummary) ...[
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.error.withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: AppColors.error,
                                size: 21,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'يرجى مراجعة الحقول المحددة وإكمال البيانات المطلوبة.',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    height: 1.6,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 28),
                      const Text(
                        'نموذج الإبلاغ عن الابتزاز الإلكتروني',
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'يرجى تعبئة الحقول المطلوبة بعناية.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildContactSection(),
                      const SizedBox(height: 18),
                      _buildIncidentSection(),
                      const SizedBox(height: 18),
                      _buildSuspectSection(),
                      const SizedBox(height: 18),
                      _buildEvidenceSection(),
                      const SizedBox(height: 20),
                      _buildPrivacySection(),
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 54,
                        child: ElevatedButton.icon(
                          onPressed: _validateReport,
                          icon: const Icon(Icons.send_rounded),
                          label: const Text(
                            'إرسال البلاغ',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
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
              ),
            ),
          ),
        ),
      ),
    );
  }
}
