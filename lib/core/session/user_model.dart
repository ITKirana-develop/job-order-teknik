import 'package:html/dom.dart';

/// Satu kartu menu, dibaca dari halaman /home Laravel.
class HomeMenu {
  const HomeMenu({required this.path, required this.title, required this.desc});

  final String path, title, desc;

  /// Laravel sudah menyaring menu sesuai hak akses user.
  static List<HomeMenu> baca(Document home) => home
      .querySelectorAll('.kw-page a.kw-card')
      .map((a) => HomeMenu(
            path: Uri.tryParse(a.attributes['href'] ?? '')?.path ?? '',
            title: a.querySelector('.kw-card-title')?.text.trim() ?? '',
            desc: a.querySelector('.kw-card-desc')?.text.trim() ?? '',
          ))
      .where((menu) => menu.title.isNotEmpty)
      .toList();
}

class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.username,
    this.email,
    this.phone,
    this.roleName,
    this.roleSlug,
    this.divisionName,
    this.departmentName,
    this.lastLogin,
    this.menus = const [],
  });

  final int? id;
  final String name;
  final String username;
  final String? email;
  final String? phone;
  final String? roleName;
  final String? roleSlug;
  final String? divisionName;
  final String? departmentName;
  final String? lastLogin;
  final List<HomeMenu> menus;

  /// Untuk sapaan, misalnya "Halo, Budi".
  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  /// Untuk avatar, misalnya "Budi Santoso" menjadi "BS".
  String get initials => name
      .trim()
      .split(RegExp(r'\s+'))
      .where((kata) => kata.isNotEmpty)
      .take(2)
      .map((kata) => kata[0].toUpperCase())
      .join();

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final role = json['role'] is Map
        ? Map<String, dynamic>.from(json['role'])
        : <String, dynamic>{};

    final division = json['division'] is Map
        ? Map<String, dynamic>.from(json['division'])
        : <String, dynamic>{};

    final department = json['department'] is Map
        ? Map<String, dynamic>.from(json['department'])
        : <String, dynamic>{};

    return UserModel(
      id: int.tryParse('${json['id'] ?? ''}'),
      name: '${json['name'] ?? json['full_name'] ?? ''}',
      username: '${json['username'] ?? ''}',
      email: json['email']?.toString(),
      phone: (json['phone'] ?? json['phone_number'])?.toString(),
      roleName: (role['name'] ?? json['role_name'])?.toString(),
      roleSlug: (role['slug'] ?? json['role_slug'])?.toString(),
      divisionName:
          (division['name'] ?? json['division_name'])?.toString(),
      departmentName:
          (department['name'] ?? json['department_name'])?.toString(),
    );
  }
}