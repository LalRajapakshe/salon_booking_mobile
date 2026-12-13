class Customer {
  final int id;
 final String customerCode;
  final String firstName;
  final String lastName;
  final String mobileNumber;
  final String? email;
  final String? gender;
  final DateTime? dateOfBirth;
  final String? address;
  final String? notes;
  final String? photoPath;
  final bool isActive;
  final bool whatsAppOptIn;
  final int branchId;
  final DateTime createdDate;
  final CustomerOnboardingNotice? onboarding;

  const Customer({
    required this.id,
   required this.customerCode,
    required this.firstName,
    required this.lastName,
    required this.mobileNumber,
    this.email,
    this.gender,
    this.dateOfBirth,
    this.address,
    this.notes,
    this.photoPath,
    this.isActive = true,
    this.whatsAppOptIn = false,
    this.branchId = 0,
    required this.createdDate,
    this.onboarding,
    //, required String name, required String phone, required int visits, required String lastVisit, required String membership, required String status,
  });

  String get fullName => '$firstName $lastName';

  bool get hasPhoto => photoPath != null && photoPath!.isNotEmpty;

  Customer copyWith({
    int? id,
    String? customerCode,
    String? firstName,
    String? lastName,
    String? mobileNumber,
    String? email,
    String? gender,
    DateTime? dateOfBirth,
    String? address,
    String? notes,
    String? photoPath,
    bool? isActive,
    bool? whatsAppOptIn,
    int? branchId,
    DateTime? createdDate,
    CustomerOnboardingNotice? onboarding,
  }) {
    return Customer(
      id: id ?? this.id,
      customerCode: customerCode ?? this.customerCode,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      email: email ?? this.email,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      address: address ?? this.address,
      notes: notes ?? this.notes,
      photoPath: photoPath ?? this.photoPath,
      isActive: isActive ?? this.isActive,
      whatsAppOptIn: whatsAppOptIn ?? this.whatsAppOptIn,
      branchId: branchId ?? this.branchId,
      createdDate: createdDate ?? this.createdDate,
      onboarding: onboarding ?? this.onboarding,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
       'customerCode': customerCode,
      'firstName': firstName,
      'lastName': lastName,
      'mobileNumber': mobileNumber,
      'email': email,
      'gender': gender,
      'dateOfBirth': dateOfBirth?.toIso8601String(),
      'address': address,
      'notes': notes,
      'photoPath': photoPath,
      'isActive': isActive,
      'whatsAppOptIn': whatsAppOptIn,
      'createdDate': createdDate.toIso8601String(),
    };
  }

  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      id: map['id'] ?? 0,
      customerCode: map['customerCode'] ?? '',
      firstName: map['firstName'] ?? '',
      lastName: map['lastName'] ?? '',
      mobileNumber: map['mobileNumber'] ?? '',
      email: map['email'],
      gender: map['gender'],
      dateOfBirth: map['dateOfBirth'] != null
          ? DateTime.parse(map['dateOfBirth'])
          : null,
      address: map['address'],
      notes: map['notes'],
      photoPath: map['photoPath'],
      isActive: map['isActive'] ?? true,
      whatsAppOptIn: map['whatsAppOptIn'] == true,
      createdDate: DateTime.parse(map['createdDate']),
    );
  }
}

class CustomerOnboardingNotice {
  const CustomerOnboardingNotice({
    required this.accountCreated,
    required this.pendingActivation,
    required this.status,
    required this.message,
  });

  final bool accountCreated;
  final bool pendingActivation;
  final String status;
  final String message;

  bool get messagingNeedsRetry => status == 'Failed' || status == 'NotConfigured';

  static CustomerOnboardingNotice? tryParse(Map<String, dynamic> json) {
    if (!json.containsKey('accountCreated') && !json.containsKey('onboardingStatus')) {
      return null;
    }
    return CustomerOnboardingNotice(
      accountCreated: json['accountCreated'] == true,
      pendingActivation: json['pendingActivation'] == true,
      status: json['onboardingStatus'] as String? ?? '',
      message: json['onboardingMessage'] as String? ?? '',
    );
  }
}