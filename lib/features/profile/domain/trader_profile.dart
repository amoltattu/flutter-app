/// Persisted user profile metadata for the simulated trading account.
class TraderProfile {
  const TraderProfile({
    required this.name,
    required this.clientId,
    required this.email,
    this.phone = '',
    this.isRegistered = false,
  });

  static const TraderProfile defaultProfile = TraderProfile(
    name: 'Demo Trader',
    clientId: 'PT-NSE-1042',
    email: 'trader@pulsetrade.demo',
    phone: '',
    isRegistered: false,
  );

  final String name;
  final String clientId;
  final String email;
  final String phone;
  final bool isRegistered;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'PT';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  TraderProfile copyWith({
    String? name,
    String? clientId,
    String? email,
    String? phone,
    bool? isRegistered,
  }) {
    return TraderProfile(
      name: name ?? this.name,
      clientId: clientId ?? this.clientId,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      isRegistered: isRegistered ?? this.isRegistered,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'clientId': clientId,
        'email': email,
        'phone': phone,
        'isRegistered': isRegistered,
      };

  factory TraderProfile.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] as String?)?.trim();
    final clientId = (json['clientId'] as String?)?.trim();
    final email = (json['email'] as String?)?.trim();
    final phone = (json['phone'] as String?)?.trim() ?? '';
    final isRegistered = (json['isRegistered'] as bool?) ?? false;
    return TraderProfile(
      name: (name == null || name.isEmpty) ? defaultProfile.name : name,
      clientId: (clientId == null || clientId.isEmpty)
          ? defaultProfile.clientId
          : clientId,
      email: (email == null || email.isEmpty) ? defaultProfile.email : email,
      phone: phone,
      isRegistered: isRegistered,
    );
  }
}
