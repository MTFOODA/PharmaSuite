class DevSession {
  const DevSession({
    required this.role,
    required this.userId,
    required this.pharmacyId,
    required this.accessToken,
  });

  final String role;
  final String userId;
  final String pharmacyId;
  final String accessToken;

  factory DevSession.fromJson(Map<String, Object?> json) => DevSession(
    role: json['role']! as String,
    userId: json['user_id']! as String,
    pharmacyId: json['pharmacy_id']! as String,
    accessToken: json['access_token']! as String,
  );
}
