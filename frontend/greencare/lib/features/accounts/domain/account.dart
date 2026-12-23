/// صلاحيات مستردّة من قاعدة البيانات؛ الاسم وبيانات المستخدم القابلة للتعديل لا يمنحان دوراً.
class AccountInfo {
  const AccountInfo({
    required this.userId,
    required this.username,
    required this.active,
    required this.passwordChangeRequired,
    required this.isPlatformAdmin,
    required this.memberships,
  });
  final String userId, username;
  final bool active, passwordChangeRequired, isPlatformAdmin;
  final List<PharmacyAccess> memberships;
  factory AccountInfo.fromJson(Map<String, dynamic> json) => AccountInfo(
    userId: json['user_id'] as String,
    username: json['username'] as String,
    active: json['active'] == true,
    passwordChangeRequired: json['password_change_required'] == true,
    isPlatformAdmin: json['is_platform_admin'] == true,
    memberships: List.unmodifiable(
      (json['memberships'] as List).map(
        (m) => PharmacyAccess(
          pharmacyId: m['pharmacy_id'] as String,
          name: m['name'] as String,
          role: m['role'] as String,
        ),
      ),
    ),
  );
}

class PharmacyAccess {
  const PharmacyAccess({
    required this.pharmacyId,
    required this.name,
    required this.role,
  });
  final String pharmacyId, name, role;
  bool get canProvisionStaff => role == 'owner';
}

/// لا تتضمن السجلات أو الاستثناءات كلمة المرور؛ تُرسل عبر TLS إلى Edge ثم Auth فقط.
abstract interface class AccountRepository {
  Stream<void> get sessionChanges;
  bool get hasSession;
  Future<AccountInfo> load();
  Future<void> signIn(String username, String password);
  Future<void> google({bool link = false});
  Future<void> changePassword(String oldPassword, String newPassword);
  Future<void> signOut();
  Future<void> provision({
    required String requestId,
    required String username,
    required String email,
    required String password,
    required String role,
    String? pharmacyId,
    String? pharmacyName,
  });
}

abstract interface class BiometricSessionVault {
  Future<bool> supported();
  Future<bool> enabled();
  Future<void> enroll();
  Future<void> unlock();
  Future<void> refresh();
  Future<void> clear();
}

/// اعتماد دخول مستقل عن الجلسة: الخروج يلغي الجلسة ويترك مفتاح المرور المسجل.
abstract interface class RememberedBiometricSignIn
    implements BiometricSessionVault {}

/// أقل بيانات لازمة لاختيار زميل في نفس الصيدلية؛ لا تتضمن بريدًا أو رموز دخول.
class StaffIdentity {
  const StaffIdentity({
    required this.userId,
    required this.username,
    required this.role,
  });
  final String userId, username, role;
  factory StaffIdentity.fromJson(Map<String, dynamic> data) => StaffIdentity(
    userId: data['user_id'] as String,
    username: data['username'] as String,
    role: data['role'] as String,
  );
}

/// التبديل ينشئ جلسة Auth حقيقية للموظف المختار بعد إثبات كلمة مروره.
abstract interface class StaffSwitchRepository {
  Future<List<StaffIdentity>> staffDirectory(String pharmacyId);
  Future<void> switchStaff(
    String pharmacyId,
    StaffIdentity target,
    String password,
  );
}
