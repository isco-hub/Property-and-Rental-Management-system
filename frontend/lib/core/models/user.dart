class User {
  final String id;
  final String email;
  final String phone;
  final String firstName;
  final String lastName;
  final String fullName;
  final String role;
  final bool isPhoneVerified;
  final bool isEmailVerified;

  User({
    required this.id,
    required this.email,
    required this.phone,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.role,
    required this.isPhoneVerified,
    required this.isEmailVerified,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id']?.toString() ?? '',
        email: json['email'] ?? '',
        phone: json['phone'] ?? '',
        firstName: json['first_name'] ?? '',
        lastName: json['last_name'] ?? '',
        fullName: json['full_name'] ?? '',
        role: json['role'] ?? 'tenant',
        isPhoneVerified: json['is_phone_verified'] ?? false,
        isEmailVerified: json['is_email_verified'] ?? false,
      );
}
