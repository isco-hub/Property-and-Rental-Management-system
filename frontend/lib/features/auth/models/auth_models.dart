import 'package:json_annotation/json_annotation.dart';
import 'package:equatable/equatable.dart';

part 'auth_models.g.dart';

@JsonSerializable()
class User extends Equatable {
  final String id;
  final String email;
  final String phone;
  @JsonKey(name: 'first_name')
  final String firstName;
  @JsonKey(name: 'last_name')
  final String lastName;
  @JsonKey(name: 'full_name')
  final String fullName;
  final String role;
  @JsonKey(name: 'is_phone_verified')
  final bool isPhoneVerified;
  @JsonKey(name: 'is_email_verified')
  final bool isEmailVerified;
  @JsonKey(name: 'date_joined')
  final DateTime dateJoined;

  const User({
    required this.id,
    required this.email,
    required this.phone,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.role,
    required this.isPhoneVerified,
    required this.isEmailVerified,
    required this.dateJoined,
  });

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
  Map<String, dynamic> toJson() => _$UserToJson(this);

  @override
  List<Object?> get props => [
        id,
        email,
        phone,
        firstName,
        lastName,
        role,
        isPhoneVerified,
        isEmailVerified,
      ];
}

@JsonSerializable()
class AuthTokens extends Equatable {
  final String access;
  final String refresh;

  const AuthTokens({
    required this.access,
    required this.refresh,
  });

  factory AuthTokens.fromJson(Map<String, dynamic> json) => _$AuthTokensFromJson(json);
  Map<String, dynamic> toJson() => _$AuthTokensToJson(this);

  @override
  List<Object?> get props => [access, refresh];
}

class AuthResponse extends Equatable {
  final bool success;
  final String message;
  final User? user;
  final AuthTokens? tokens;

  const AuthResponse({
    required this.success,
    required this.message,
    this.user,
    this.tokens,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>?;
    return AuthResponse(
      success: json['success'] as bool,
      message: json['message'] as String? ?? '',
      user: data?['user'] != null ? User.fromJson(data!['user'] as Map<String, dynamic>) : null,
      tokens: data?['tokens'] != null ? AuthTokens.fromJson(data!['tokens'] as Map<String, dynamic>) : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'success': success,
    'message': message,
    'data': {'user': user?.toJson(), 'tokens': tokens?.toJson()},
  };

  @override
  List<Object?> get props => [success, message, user, tokens];
}

@JsonSerializable()
class RegisterRequest extends Equatable {
  final String email;
  final String phone;
  @JsonKey(name: 'first_name')
  final String firstName;
  @JsonKey(name: 'last_name')
  final String lastName;
  final String role;
  final String password;
  @JsonKey(name: 'password_confirm')
  final String passwordConfirm;

  const RegisterRequest({
    required this.email,
    required this.phone,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.password,
    required this.passwordConfirm,
  });

  factory RegisterRequest.fromJson(Map<String, dynamic> json) => _$RegisterRequestFromJson(json);
  Map<String, dynamic> toJson() => _$RegisterRequestToJson(this);

  @override
  List<Object?> get props => [email, phone, firstName, lastName, role, password];
}

@JsonSerializable()
class LoginRequest extends Equatable {
  final String email;
  final String password;

  const LoginRequest({
    required this.email,
    required this.password,
  });

  factory LoginRequest.fromJson(Map<String, dynamic> json) => _$LoginRequestFromJson(json);
  Map<String, dynamic> toJson() => _$LoginRequestToJson(this);

  @override
  List<Object?> get props => [email, password];
}