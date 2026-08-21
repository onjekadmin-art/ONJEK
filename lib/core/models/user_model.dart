class UserModel {
  final int id;
  final String name;
  final String email;
  final String? phone;
  final String role;
  final bool isActive;
  final double? latitude;
  final double? longitude;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    required this.role,
    required this.isActive,
    this.latitude,
    this.longitude,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      role: json['role']?.toString() ?? 'customer',
      isActive: json['is_active'] == true ||
          json['is_active'] == 1,
      latitude: json['latitude'] == null
          ? null
          : double.tryParse(
              json['latitude'].toString(),
            ),
      longitude: json['longitude'] == null
          ? null
          : double.tryParse(
              json['longitude'].toString(),
            ),
    );
  }
}