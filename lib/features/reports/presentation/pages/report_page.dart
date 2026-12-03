import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

  final _nameFieldKey = GlobalKey();
  final _contactFieldKey = GlobalKey();
  final _dateFieldKey = GlobalKey();
  final _platformFieldKey = GlobalKey();
  final _descriptionFieldKey = GlobalKey();
  final _threatFieldKey = GlobalKey();
  final _privacySectionKey = GlobalKey();

  bool _showValidationSummary = false;
  bool _isSubmitting = false;
  bool _hasSubmittedSuccessfully = false;
  bool _isPickingFiles = false;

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
  final List<int> _evidenceFileSizes = [];

  bool _privacyAccepted = false;

  static const int _maxFileSize = 10 * 1024 * 1024;
  static const int _maxTotalSize = 20 * 1024 * 1024;
  static const int _maxFiles = 5;

  static const String _countryCode = '+967';
  static const int _phoneLength = 9;

  static const List<String> _allowedEvidenceExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
    'mp4',
    'mov',
    'mp3',
    'wav',
    'm4a',
    'pdf',
    'doc',
    'docx',
  ];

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

  int get _totalEvidenceSize =>
      _evidenceFileSizes.fold<int>(0, (total, size) => total + size);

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

  String _formatFileSize(int bytes) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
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

  Future<void> _pickEvidence() async {
    if (_isPickingFiles || _hasSubmittedSuccessfully) return;

    final remainingSlots = _maxFiles - _evidenceFiles.length;

    if (remainingSlots <= 0) {
      _showMessage('وصلت إلى الحد الأقصى المسموح به وهو 5 ملفات.');
      return;
    }

    setState(() => _isPickingFiles = true);

    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: _allowedEvidenceExtensions,
      );

      if (!mounted || result.isEmpty) return;

      final newFiles = <PlatformFile>[];
      final newFileSizes = <int>[];

      var oversizedCount = 0;
      var unsupportedCount = 0;
      var unreadableCount = 0;
      var duplicateCount = 0;
      var countLimitReached = 0;
      var totalLimitReached = 0;

      for (final file in result) {
        final extension = (file.extension ?? '').toLowerCase();

        if (!_allowedEvidenceExtensions.contains(extension)) {
          unsupportedCount++;
          continue;
        }

        final fileSize = await file.length();

        if (!mounted) return;

        if (fileSize == null || fileSize <= 0) {
          unreadableCount++;
          continue;
        }

        if (fileSize > _maxFileSize) {
          oversizedCount++;
          continue;
        }

        final alreadyAdded = _evidenceFiles.asMap().entries.any(
          (entry) =>
              entry.value.name.toLowerCase() == file.name.toLowerCase() &&
              _evidenceFileSizes[entry.key] == fileSize,
        );

        final duplicateInSelection = newFiles.asMap().entries.any(
          (entry) =>
              entry.value.name.toLowerCase() == file.name.toLowerCase() &&
              newFileSizes[entry.key] == fileSize,
        );

        if (alreadyAdded || duplicateInSelection) {
          duplicateCount++;
          continue;
        }

        if (_evidenceFiles.length + newFiles.length >= _maxFiles) {
          countLimitReached++;
          continue;
        }

        final currentTotal =
            _totalEvidenceSize +
            newFileSizes.fold<int>(0, (total, size) => total + size);

        if (currentTotal + fileSize > _maxTotalSize) {
          totalLimitReached++;
          continue;
        }

        newFiles.add(file);
        newFileSizes.add(fileSize);
      }

      if (!mounted) return;

      setState(() {
        _evidenceFiles.addAll(newFiles);
        _evidenceFileSizes.addAll(newFileSizes);
      });

      if (newFiles.isNotEmpty) {
        _showMessage('تم اختيار ${newFiles.length} ملف بنجاح.');
      }

      if (oversizedCount > 0) {
        _showMessage('تم تجاهل $oversizedCount ملف يتجاوز 10 ميجابايت.');
      }

      if (unsupportedCount > 0) {
        _showMessage('تم تجاهل $unsupportedCount ملف بصيغة غير مدعومة.');
      }

      if (unreadableCount > 0) {
        _showMessage('تم تجاهل $unreadableCount ملف فارغ أو غير صالح.');
      }

      if (duplicateCount > 0) {
        _showMessage('تم تجاهل $duplicateCount ملف مكرر.');
      }

      if (countLimitReached > 0) {
        _showMessage('تم تجاهل $countLimitReached ملف لتجاوز حد 5 ملفات.');
      }

      if (totalLimitReached > 0) {
        _showMessage(
          'تم تجاهل $totalLimitReached ملف لتجاوز الحد الإجمالي 20 ميجابايت.',
        );
      }

      if (newFiles.isEmpty &&
          oversizedCount == 0 &&
          unsupportedCount == 0 &&
          unreadableCount == 0 &&
          duplicateCount == 0 &&
          countLimitReached == 0 &&
          totalLimitReached == 0) {
        _showMessage('لم تتم إضافة ملفات جديدة.');
      }
    } catch (error) {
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
    if (_hasSubmittedSuccessfully) return;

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
      final phonePattern = RegExp(r'^[0-9]{9}$');

      if (!phonePattern.hasMatch(contact)) {
        return 'يرجى إدخال رقم هاتف مكوّن من 9 أرقام';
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

  Future<void> _validateReport() async {
    if (_isSubmitting || _hasSubmittedSuccessfully) return;

    final isFormValid = _formKey.currentState?.validate() ?? false;
    final isPrivacyAccepted = _privacyAccepted;

    if (!isFormValid || !isPrivacyAccepted) {
      setState(() => _showValidationSummary = true);

      final firstInvalidField = _findFirstInvalidFieldKey();

      if (firstInvalidField != null) {
        _scrollToField(firstInvalidField);
      }

      if (!isPrivacyAccepted) {
        _showMessage('يرجى الموافقة على إقرار صحة المعلومات قبل المتابعة.');
      }

      return;
    }

    setState(() => _showValidationSummary = false);
    await _submitReport();
  }

  Future<void> _submitReport() async {
    if (_isSubmitting || _hasSubmittedSuccessfully) return;

    setState(() => _isSubmitting = true);

    var submissionSucceeded = false;

    final contactValue = _contactMethod == ContactMethod.phone
        ? '$_countryCode${_contactController.text.trim()}'
        : _contactController.text.trim();

    final payload = <String, dynamic>{
      'victim_name': _nameController.text.trim(),
      'contact_method': _contactMethod == ContactMethod.email
          ? 'email'
          : 'phone',
      'contact_value': contactValue,
      'incident_date': _incidentDate?.toIso8601String().split('T').first,
      'platform': _platform,
      'incident_description': _descriptionController.text.trim(),
      'threat_content': _threatController.text.trim(),
      'suspect_name': _suspectNameController.text.trim().isEmpty
          ? null
          : _suspectNameController.text.trim(),
      'suspect_account': _suspectAccountController.text.trim().isEmpty
          ? null
          : _suspectAccountController.text.trim(),
      'suspect_phone': _suspectPhoneController.text.trim().isEmpty
          ? null
          : _suspectPhoneController.text.trim(),
    };

    try {
      final response = await Supabase.instance.client.functions.invoke(
        'submit-report',
        body: payload,
      );

      if (!mounted) return;

      final responseData = response.data;

      if (response.status < 200 ||
          response.status >= 300 ||
          responseData is! Map ||
          responseData['success'] != true) {
        _showMessage('تعذر تأكيد حفظ البلاغ. يرجى المحاولة مرة أخرى.');
        return;
      }

      final referenceNumber =
          responseData['reference_number']?.toString().trim() ?? '';

      final reportId = responseData['report_id']?.toString().trim() ?? '';

      final uploadToken = responseData['upload_token']?.toString().trim() ?? '';

      if (referenceNumber.isEmpty) {
        submissionSucceeded = true;
        setState(() => _hasSubmittedSuccessfully = true);

        _showMessage(
          'تم حفظ البلاغ، لكن تعذر استلام الرقم المرجعي. '
          'يرجى التواصل مع الجهة المختصة وعدم إعادة إرسال البلاغ.',
        );
        return;
      }

      submissionSucceeded = true;
      setState(() => _hasSubmittedSuccessfully = true);

      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (context) => ReportSuccessPage(
            referenceNumber: referenceNumber,
            reportId: reportId,
            uploadToken: uploadToken,
            evidenceFiles: List<PlatformFile>.unmodifiable(_evidenceFiles),
            evidenceFileSizes: List<int>.unmodifiable(_evidenceFileSizes),
          ),
        ),
      );
    } on FunctionException catch (error) {
      if (!mounted) return;

      _showMessage(
        'تعذر تأكيد إرسال البلاغ (HTTP ${error.status}). '
        'تحققي من نتيجة الإرسال قبل إعادة المحاولة إذا لم تتأكدي من حفظ البلاغ.',
      );
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        'تعذر الاتصال بخدمة إرسال البلاغ. '
        'تحققي من نتيجة الإرسال قبل إعادة المحاولة إذا لم تتأكدي من حفظ البلاغ.',
      );
    } finally {
      if (mounted && !submissionSucceeded) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    IconData? icon,
    String? suffix,
    String? helperText,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixText: suffix,
      helperText: helperText,
      helperMaxLines: 4,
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
    String? helperText,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      key: fieldKey,
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      textDirection: TextDirection.rtl,
      decoration: _inputDecoration(
        label: label,
        hint: hint,
        icon: icon,
        helperText: helperText,
      ),
      validator: validator,
    );
  }

  Widget _buildPhoneField() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextFormField(
            key: _contactFieldKey,
            controller: _contactController,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.left,
            maxLength: _phoneLength,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(_phoneLength),
            ],
            decoration: _inputDecoration(
              label: 'رقم الهاتف',
              hint: '7XXXXXXXX',
              icon: Icons.phone_outlined,
              helperText: 'أدخل رقم الهاتف المكوّن من 9 أرقام.',
            ).copyWith(counterText: ''),
            validator: _validateContact,
          ),
        ),
        const SizedBox(width: 10),
        Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            color: AppColors.backgroundSoft.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: AppColors.border),
          ),
          alignment: Alignment.center,
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              '+967',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                fontSize: 15,
              ),
            ),
          ),
        ),
      ],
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
            onChanged: _hasSubmittedSuccessfully
                ? null
                : (value) {
                    if (value != null) {
                      setState(() {
                        _contactMethod = value;
                        _contactController.clear();
                      });
                    }
                  },
          ),
          const SizedBox(height: 18),
          if (_contactMethod == ContactMethod.email)
            _textField(
              label: 'البريد الإلكتروني',
              controller: _contactController,
              fieldKey: _contactFieldKey,
              hint: 'example@email.com',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: _validateContact,
            )
          else
            _buildPhoneField(),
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
                    onTap: _hasSubmittedSuccessfully
                        ? null
                        : () async {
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
            onChanged: _hasSubmittedSuccessfully
                ? null
                : (value) {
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
            label: 'وصف الواقعة (ماذا حدث؟)',
            controller: _descriptionController,
            fieldKey: _descriptionFieldKey,
            hint: 'تواصل معي شخص عبر إنستغرام، وبدأ يهددني بنشر محادثات وصور خاصة إذا لم أرسل له مبلغًا ماليًا.',
            helperText: 'اشرح ما حدث بالتفصيل، مثل: كيف بدأ الابتزاز؟ ماذا طلب منك الشخص؟ وكيف تواصل معك؟ اذكر الأحداث بالترتيب قدر الإمكان.',
            icon: Icons.description_outlined,
            maxLines: 5,
            validator: _descriptionValidator,
          ),
          const SizedBox(height: 18),
          _textField(
            label: 'رسالة المبتز',
            controller: _threatController,
            fieldKey: _threatFieldKey,
            hint: 'اكتب نص الرسالة أو التهديد كما وصلك...',
            helperText: 'انسخ نص الرسالة أو التهديد كما وصلك من الشخص دون إعادة صياغته. إذا كان التهديد في رسالة صوتية أو خلال مكالمة، حاول كتابة الكلام كما قاله الشخص، مع ذكر أي طلب مالي أو تهديد أو موعد حدده لك.',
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
            title: 'معلومات عن الشخص المشتبه به (اختياري)',
            subtitle: 'إذا كانت لديك معلومات عن الشخص الذي يبتزك، مثل اسمه أو اسم حسابه أو رقم هاتفه، يمكنك إضافتها هنا. إذا لم تكن تعرف هويته، اترك الخانة فارغة.',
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
            onTap: _isPickingFiles || _hasSubmittedSuccessfully
                ? null
                : _pickEvidence,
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
                    'صور JPG وPNG وWEBP، فيديو MP4 وMOV، '
                    'صوت MP3 وWAV وM4A، ومستندات PDF وDOC وDOCX',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.6,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'حتى 5 ملفات | 10 ميجابايت لكل ملف | '
                    '20 ميجابايت إجماليًا',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ),
          if (_evidenceFiles.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'الملفات المختارة (${_evidenceFiles.length}/$_maxFiles)',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'الحجم الإجمالي: ${_formatFileSize(_totalEvidenceSize)} / '
              '20.00 MB',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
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
                            _formatFileSize(fileSize),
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
                      onPressed: _hasSubmittedSuccessfully
                          ? null
                          : () => _removeEvidence(index),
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
          onChanged: _hasSubmittedSuccessfully
              ? null
              : (value) {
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
                                  fontSize: 13,
                                  height: 1.7,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      _buildContactSection(),
                      const SizedBox(height: 20),
                      _buildIncidentSection(),
                      const SizedBox(height: 20),
                      _buildSuspectSection(),
                      const SizedBox(height: 20),
                      _buildEvidenceSection(),
                      const SizedBox(height: 20),
                      _buildPrivacySection(),
                      if (_showValidationSummary) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.error.withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Text(
                            'يرجى مراجعة الحقول المطلوبة والموافقة '
                            'على الإقرار قبل إرسال البلاغ.',
                            style: TextStyle(
                              color: AppColors.error,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed:
                              (_isSubmitting || _hasSubmittedSuccessfully)
                              ? null
                              : _validateReport,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryDark,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'إرسال البلاغ',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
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
