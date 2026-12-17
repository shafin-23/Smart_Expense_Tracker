class UserProfile {
  final String uid;
  final String name;
  final String? email;
  final String? phone;
  final bool isGuest;

  const UserProfile({
    required this.uid,
    required this.name,
    this.email,
    this.phone,
    this.isGuest = false,
  });

  String get displayContact {
    if (isGuest) return 'Local Guest Account';
    if (email != null && email!.isNotEmpty) return email!;
    if (phone != null && phone!.isNotEmpty) return phone!;
    return 'Signed-in User';
  }

  UserProfile copyWith({
    String? uid,
    String? name,
    String? email,
    String? phone,
    bool? isGuest,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      isGuest: isGuest ?? this.isGuest,
    );
  }
}
