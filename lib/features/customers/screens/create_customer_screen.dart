import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/api/api_exception.dart';
import '../../../shared/utils/app_constants.dart';
import '../../../shared/utils/validators.dart';
import '../../../shared/widgets/app_date_picker.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../../shared/widgets/app_primary_button.dart';
import '../../../shared/widgets/app_secondary_button.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../data/customer_repository.dart';
import '../models/customer_model.dart';
import '../widgets/customer_photo_field.dart';

class CreateCustomerScreen extends StatefulWidget {
  final CustomerRepository? repository;
  final Customer? customer;
  final Future<Uint8List?> Function()? choosePhoto;
  final Future<Uint8List?> Function()? takePhoto;

  const CreateCustomerScreen({
    super.key,
    this.repository,
    this.customer,
    this.choosePhoto,
    this.takePhoto,
  });

  bool get isEditing => customer != null;

  @override
  State<CreateCustomerScreen> createState() => _CreateCustomerScreenState();
}

class _CreateCustomerScreenState extends State<CreateCustomerScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ScrollController _scrollController = ScrollController();

  final TextEditingController _customerCodeController = TextEditingController();
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _mobileNumberController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  String? _gender;
  DateTime? _dateOfBirth;
  bool _isActive = true;
  bool _validateOnInteraction = false;
  bool _saving = false;
  bool _whatsAppOptIn = false;
  bool _canResendOnboarding = false;
  String? _saveError;
  Uint8List? _photoBytes;
  int? _savedCustomerId;
  late final CustomerRepository _repository;

  bool get _apiBacked => _repository.isApiBacked;

  /// Gender values already stored on existing customer records.
  static const List<String> _genderOptions = ['Female', 'Male'];

  static const double _formMaxWidth = 840;
  static const double _twoColumnBreakpoint = 640;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? CustomerRepository();
    final customer = widget.customer;
    if (customer != null) {
      _savedCustomerId = customer.id;
      _customerCodeController.text = customer.customerCode;
      _firstNameController.text = customer.firstName;
      _lastNameController.text = customer.lastName;
      _mobileNumberController.text = customer.mobileNumber;
      _emailController.text = customer.email ?? '';
      _addressController.text = customer.address ?? '';
      _notesController.text = customer.notes ?? '';
      _gender = _genderOptions.contains(customer.gender) ? customer.gender : null;
      _dateOfBirth = customer.dateOfBirth;
      _isActive = customer.isActive;
      _whatsAppOptIn = customer.whatsAppOptIn;
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _customerCodeController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _mobileNumberController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _cancel() {
    Navigator.of(context).pop();
  }

  Future<void> _save({bool sendOnboarding = false}) async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      setState(() => _validateOnInteraction = true);
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
      return;
    }

    if (_apiBacked) {
      setState(() {
        _saving = true;
        _saveError = null;
      });
      try {
        var savedId = widget.customer == null ? _savedCustomerId : widget.customer!.id;
        var savedName = '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}';
        CustomerOnboardingNotice? onboarding;
        if (widget.customer != null) {
          final current = widget.customer!;
          final updated = await _repository.update(
            Customer(
              id: current.id,
              customerCode: current.customerCode,
              firstName: _firstNameController.text.trim(),
              lastName: _lastNameController.text.trim(),
              mobileNumber: _mobileNumberController.text.trim(),
              email: _emptyToNull(_emailController.text),
              gender: _gender,
              dateOfBirth: _dateOfBirth,
              address: _emptyToNull(_addressController.text),
              notes: _emptyToNull(_notesController.text),
              photoPath: current.photoPath,
              isActive: _isActive,
              whatsAppOptIn: _whatsAppOptIn,
              branchId: current.branchId,
              createdDate: current.createdDate,
            ),
          );
          savedId = updated.id;
          savedName = updated.fullName;
        }
        if (widget.customer == null && _savedCustomerId == null) {
          final created = await _repository.create(
            firstName: _firstNameController.text,
            lastName: _lastNameController.text,
            mobileNo: _mobileNumberController.text,
            email: _emptyToNull(_emailController.text),
            gender: _gender,
            dateOfBirth: _dateOfBirth,
            remarks: _emptyToNull(_notesController.text),
            whatsAppOptIn: _whatsAppOptIn,
          );
          savedId = created.id;
          savedName = created.fullName;
          _savedCustomerId = created.id;
          onboarding = created.onboarding;
        }

        final photo = _photoBytes;
        if (photo != null && savedId != null) {
          try {
            await _repository.uploadPhoto(savedId, photo);
          } on ApiException catch (error) {
            if (!mounted) return;
            setState(() {
              _saving = false;
              _canResendOnboarding = onboarding?.messagingNeedsRetry == true;
              _saveError = '$savedName was saved, but the photo was not stored. ${error.message}';
            });
            return;
          }
        }

        if (sendOnboarding && savedId != null) {
          final sent = await _repository.resendOnboarding(
            savedId,
            whatsAppOptIn: _whatsAppOptIn,
          );
          onboarding = sent.onboarding;
        }

        if (!mounted) return;
        if (onboarding == null && _canResendOnboarding) {
          setState(() => _saving = false);
          return;
        }
        if (onboarding?.messagingNeedsRetry == true) {
          setState(() {
            _saving = false;
            _canResendOnboarding = true;
            _saveError = onboarding!.message;
          });
          return;
        }
        final notice = onboarding?.message.trim();
        AppSnackBar.success(
          context,
          notice != null && notice.isNotEmpty ? notice : '$savedName was saved.',
        );
        Navigator.of(context).pop(true);
      } on ApiException catch (error) {
        if (!mounted) return;
        setState(() {
          _saving = false;
          _saveError = error.message;
        });
      }
      return;
    }

    // Signed-out save stays on this device. The server assigns id and code.
    final existing = widget.customer;
    final customer = Customer(
      id: existing?.id ?? 0,
      customerCode: existing?.customerCode ?? _customerCodeController.text.trim(),
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      mobileNumber: _mobileNumberController.text.trim(),
      email: _emptyToNull(_emailController.text),
      gender: _gender,
      dateOfBirth: _dateOfBirth,
      address: _emptyToNull(_addressController.text),
      notes: _emptyToNull(_notesController.text),
      isActive: _isActive,
      branchId: existing?.branchId ?? 0,
      createdDate: existing?.createdDate ?? DateTime.now(),
    );

    AppSnackBar.success(
      context,
      existing == null ? '${customer.fullName} was saved.' : '${customer.fullName} was updated.',
    );
    Navigator.of(context).pop(existing == null ? null : customer);
  }

  Future<void> _resendOnboarding() async {
    final customerId = _savedCustomerId;
    if (customerId == null || _saving) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final updated = await _repository.resendOnboarding(
        customerId,
        whatsAppOptIn: _whatsAppOptIn,
      );
      if (!mounted) return;
      final notice = updated.onboarding;
      if (notice?.messagingNeedsRetry == true) {
        setState(() {
          _saving = false;
          _canResendOnboarding = true;
          _saveError = notice!.message;
        });
        return;
      }
      final message = notice?.message.trim();
      AppSnackBar.success(
        context,
        message != null && message.isNotEmpty ? message : '${updated.fullName} was updated.',
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveError = error.message;
      });
    }
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String? _requiredText(String? value, String label) {
    if (Validators.required(value) != null) {
      return '$label is required';
    }
    return Validators.maxLength(value, AppConstants.maxNameLength);
  }

  String? _optionalEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    return Validators.email(value.trim());
  }

  String? _optionalLongText(String? value) {
    return Validators.maxLength(value, AppConstants.maxDescriptionLength);
  }

  DateTime get _latestBirthDate {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, 23, 59, 59);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF4F6FA),
      appBar: AppBar(
        elevation: 0,
        title: Text(
          widget.isEditing ? 'Edit Customer' : 'Create Customer',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final padding = constraints.maxWidth < 520 ? 16.0 : 24.0;

          return SingleChildScrollView(
            controller: _scrollController,
            padding: EdgeInsets.all(padding),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _formMaxWidth),
                child: Form(
                  key: _formKey,
                  autovalidateMode: _validateOnInteraction
                      ? AutovalidateMode.onUserInteraction
                      : AutovalidateMode.disabled,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 24),
                      _buildFormCard(),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.isEditing ? 'Edit Customer' : 'Create Customer',
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          widget.isEditing
              ? 'Code ${widget.customer!.customerCode} stays the same'
              : 'Enter customer details and save the record',
          style: const TextStyle(color: Colors.grey, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildFormCard() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns = constraints.maxWidth >= _twoColumnBreakpoint;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_apiBacked) ...[
                  CustomerPhotoField(
                    bytes: _photoBytes,
                    errorText: _photoBytes == null ? _saveError : null,
                    enabled: !_saving,
                    choosePhoto: widget.choosePhoto,
                    takePhoto: widget.takePhoto,
                    onSelected: (bytes) => setState(() {
                      _photoBytes = bytes;
                      _saveError = null;
                    }),
                    onInvalid: (message) => setState(() => _saveError = message),
                    onRemove: () => setState(() {
                      _photoBytes = null;
                      _saveError = null;
                    }),
                  ),
                  const SizedBox(height: 16),
                ],
                if (!_apiBacked) ...[
                  AppTextField(
                    controller: _customerCodeController,
                    labelText: 'Customer Code',
                    hintText: 'Enter customer code',
                    prefixIcon: Icons.badge_outlined,
                    textInputAction: TextInputAction.next,
                    validator: (value) => _requiredText(value, 'Customer code'),
                  ),
                  const SizedBox(height: 16),
                ],
                _pair(
                  twoColumns: twoColumns,
                  first: AppTextField(
                    controller: _firstNameController,
                    labelText: 'First Name',
                    hintText: 'Enter first name',
                    prefixIcon: Icons.person_outline,
                    textInputAction: TextInputAction.next,
                    validator: (value) => _requiredText(value, 'First name'),
                  ),
                  second: AppTextField(
                    controller: _lastNameController,
                    labelText: 'Last Name',
                    hintText: 'Enter last name',
                    prefixIcon: Icons.person_outline,
                    textInputAction: TextInputAction.next,
                    validator: (value) => _requiredText(value, 'Last name'),
                  ),
                ),
                const SizedBox(height: 16),
                _pair(
                  twoColumns: twoColumns,
                  first: AppTextField(
                    controller: _mobileNumberController,
                    labelText: 'Mobile Number',
                    hintText: '10-digit mobile number',
                    prefixIcon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    validator: _apiBacked ? Validators.optionalPhone : Validators.phone,
                  ),
                  second: AppTextField(
                    controller: _emailController,
                    labelText: 'Email',
                    hintText: 'name@example.com',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: _optionalEmail,
                  ),
                ),
                const SizedBox(height: 16),
                _pair(
                  twoColumns: twoColumns,
                  first: AppDropdown<String>(
                    labelText: 'Gender',
                    hintText: 'Select gender',
                    value: _gender,
                    items: [
                      for (final gender in _genderOptions)
                        DropdownMenuItem<String>(
                          value: gender,
                          child: Text(gender),
                        ),
                    ],
                    onChanged: (value) => setState(() => _gender = value),
                  ),
                  second: AppDatePicker(
                    labelText: 'Date of Birth',
                    hintText: 'Select date of birth',
                    selectedDate: _dateOfBirth,
                    firstDate: DateTime(1900),
                    lastDate: _latestBirthDate,
                    onDateSelected: (date) {
                      setState(() => _dateOfBirth = date);
                    },
                  ),
                ),
                if (!_apiBacked) ...[
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _addressController,
                    labelText: 'Address',
                    hintText: 'Enter address',
                    prefixIcon: Icons.location_on_outlined,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    maxLines: 3,
                    validator: _optionalLongText,
                  ),
                ],
                const SizedBox(height: 16),
                AppTextField(
                  controller: _notesController,
                  labelText: 'Notes',
                  hintText: 'Enter notes',
                  prefixIcon: Icons.notes_outlined,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  maxLines: 4,
                  validator: _optionalLongText,
                ),
                const SizedBox(height: 8),
                if (_apiBacked) ...[
                  CheckboxListTile(
                    key: const Key('whatsapp-opt-in'),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      widget.isEditing
                          ? 'WhatsApp onboarding consent'
                          : 'Send WhatsApp onboarding',
                    ),
                    subtitle: Text(
                      widget.isEditing
                          ? 'Update whether the customer has agreed to receive the onboarding message. Saving this preference does not send a message.'
                          : 'The customer agrees to a WhatsApp message with the app download links and a one-time activation code. A sign-in account is created when a mobile number is entered. No message is sent without this consent.',
                    ),
                    value: _whatsAppOptIn,
                    onChanged: _saving ? null : (value) => setState(() => _whatsAppOptIn = value ?? false),
                  ),
                ],
                if (_apiBacked && widget.isEditing && _whatsAppOptIn) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('save-and-send-whatsapp'),
                      onPressed: _saving ? null : () => _save(sendOnboarding: true),
                      icon: const Icon(Icons.send_outlined),
                      label: const Text('Save & send WhatsApp onboarding'),
                    ),
                  ),
                ],
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  subtitle: Text(
                    _apiBacked && !widget.isEditing
                        ? 'A new customer is saved as active'
                        : 'Customer is active',
                  ),
                  value: _apiBacked && !widget.isEditing ? true : _isActive,
                  onChanged: _apiBacked && !widget.isEditing
                      ? null
                      : (value) => setState(() => _isActive = value),
                ),
                if (_apiBacked && _photoBytes != null && _saveError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _saveError!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ],
                if (_apiBacked && _canResendOnboarding && _whatsAppOptIn) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      key: const Key('resend-whatsapp'),
                      onPressed: _saving ? null : _resendOnboarding,
                      child: const Text('Resend WhatsApp'),
                    ),
                  ),
                ],
                if (!_apiBacked && _saveError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _saveError!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ],
                const SizedBox(height: 8),
                _buildActions(constraints.maxWidth),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _pair({
    required bool twoColumns,
    required Widget first,
    required Widget second,
  }) {
    if (!twoColumns) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          first,
          const SizedBox(height: 16),
          second,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: 16),
        Expanded(child: second),
      ],
    );
  }

  Widget _buildActions(double maxWidth) {
    final cancel = AppSecondaryButton(
      text: 'Cancel',
      icon: Icons.close,
      width: maxWidth < 520 ? double.infinity : 160,
      onPressed: _saving ? null : _cancel,
    );
    final save = AppPrimaryButton(
      text: 'Save',
      icon: Icons.check,
      width: maxWidth < 520 ? double.infinity : 160,
      isLoading: _saving,
      onPressed: _saving ? null : _save,
    );

    if (maxWidth < 520) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          save,
          const SizedBox(height: 12),
          cancel,
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        cancel,
        const SizedBox(width: 12),
        save,
      ],
    );
  }
}
