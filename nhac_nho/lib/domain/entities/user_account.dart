// Entity UserAccount bất biến và bộ băm mật khẩu cục bộ thuần Dart.

import 'dart:convert';

import 'user_settings.dart';

class UserAccount {
  const UserAccount({
    required this.id,
    required this.displayName,
    required this.identifier,
    required this.passwordHash,
    required this.salt,
    this.personaMode = ExperiencePersona.standard,
    this.jobTitle,
    this.hasCompletedProfileSetup = false,
    required this.createdAt,
  });

  final String id;
  final String displayName;
  final String identifier;
  final String passwordHash;
  final String salt;
  final ExperiencePersona personaMode;
  final String? jobTitle;
  final bool hasCompletedProfileSetup;
  final String createdAt;

  UserAccount copyWith({
    String? id,
    String? displayName,
    String? identifier,
    String? passwordHash,
    String? salt,
    ExperiencePersona? personaMode,
    String? jobTitle,
    bool clearJobTitle = false,
    bool? hasCompletedProfileSetup,
    String? createdAt,
  }) {
    return UserAccount(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      identifier: identifier ?? this.identifier,
      passwordHash: passwordHash ?? this.passwordHash,
      salt: salt ?? this.salt,
      personaMode: personaMode ?? this.personaMode,
      jobTitle: clearJobTitle ? null : (jobTitle ?? this.jobTitle),
      hasCompletedProfileSetup:
          hasCompletedProfileSetup ?? this.hasCompletedProfileSetup,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'displayName': displayName,
      'identifier': identifier,
      'passwordHash': passwordHash,
      'salt': salt,
      'personaMode': personaMode.name,
      'jobTitle': jobTitle,
      'hasCompletedProfileSetup': hasCompletedProfileSetup,
      'createdAt': createdAt,
    };
  }

  factory UserAccount.fromMap(Map<String, Object?> map) {
    return UserAccount(
      id: map['id'] as String? ?? '',
      displayName: map['displayName'] as String? ?? '',
      identifier: map['identifier'] as String? ?? '',
      passwordHash: map['passwordHash'] as String? ?? '',
      salt: map['salt'] as String? ?? '',
      personaMode: ExperiencePersona.fromString(map['personaMode'] as String?),
      jobTitle: map['jobTitle'] as String?,
      hasCompletedProfileSetup:
          map['hasCompletedProfileSetup'] as bool? ?? false,
      createdAt: map['createdAt'] as String? ?? '',
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserAccount &&
        other.id == id &&
        other.displayName == displayName &&
        other.identifier == identifier &&
        other.passwordHash == passwordHash &&
        other.salt == salt &&
        other.personaMode == personaMode &&
        other.jobTitle == jobTitle &&
        other.hasCompletedProfileSetup == hasCompletedProfileSetup &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        displayName,
        identifier,
        passwordHash,
        salt,
        personaMode,
        jobTitle,
        hasCompletedProfileSetup,
        createdAt,
      );
}

/// Bộ băm mật khẩu thuần Dart (không phụ thuộc gói ngoài) cho lưu trữ ngoại tuyến.
///
/// Sử dụng cơ chế trộn nhiều vòng trên trạng thái 256-bit (8 thanh ghi 32-bit)
/// kiểu FNV-1a kết hợp kéo giãn khóa theo vòng lặp (PBKDF-style), hoàn toàn
/// tất định để dễ dàng kiểm thử đơn vị.
class LocalPasswordHasher {
  const LocalPasswordHasher._();

  static const int _mask32 = 0xFFFFFFFF;
  static const int _fnvPrime32 = 0x01000193;

  static const List<int> _initialLanes = <int>[
    0x811C9DC5,
    0x9E3779B9,
    0x7F4A7C15,
    0xB504F333,
    0x517CC1B7,
    0x27D4EB2D,
    0x165667B1,
    0xD3A2646C,
  ];

  static String hash(String password, String salt, {int rounds = 2048}) {
    final effectiveRounds = rounds < 1 ? 1 : rounds;
    final payload = utf8.encode('$salt::$password::$salt');
    final lanes = List<int>.from(_initialLanes);

    _absorbBytes(lanes, payload, 0);

    for (var round = 1; round <= effectiveRounds; round++) {
      _mixLanes(lanes, round);
      if (round % 16 == 0) {
        _absorbBytes(lanes, payload, round);
      }
    }

    final buffer = StringBuffer();
    for (final lane in lanes) {
      buffer.write((lane & _mask32).toRadixString(16).padLeft(8, '0'));
    }
    return buffer.toString();
  }

  static bool verify(String password, String salt, String expectedHash) {
    final computed = hash(password, salt);
    if (computed.length != expectedHash.length) {
      return false;
    }
    var diff = 0;
    for (var i = 0; i < computed.length; i++) {
      diff |= computed.codeUnitAt(i) ^ expectedHash.codeUnitAt(i);
    }
    return diff == 0;
  }

  static String generateSalt(String seed) {
    final digest = hash(seed, 'nhac_nho_local_salt_v1', rounds: 64);
    return digest.substring(0, 32);
  }

  static void _absorbBytes(List<int> lanes, List<int> bytes, int step) {
    for (var i = 0; i < bytes.length; i++) {
      final laneIndex = (i + step) & 7;
      var value = lanes[laneIndex] ^ bytes[i];
      value = (value * _fnvPrime32) & _mask32;
      value = _rotl32(value, ((i * 5 + step) % 29) + 1);
      lanes[laneIndex] = (value ^ lanes[(laneIndex + 3) & 7]) & _mask32;
    }
  }

  static void _mixLanes(List<int> lanes, int round) {
    for (var i = 0; i < 8; i++) {
      final next = lanes[(i + 1) & 7];
      final opposite = lanes[(i + 4) & 7];
      var mixed = (lanes[i] + next + round + (i * 0x9E37)) & _mask32;
      mixed ^= _rotl32(opposite, ((i * 3 + round) % 27) + 3);
      mixed = (mixed * _fnvPrime32) & _mask32;
      lanes[i] = (mixed ^ (mixed >> 16)) & _mask32;
    }
  }

  static int _rotl32(int value, int shift) {
    final v = value & _mask32;
    final s = shift & 31;
    if (s == 0) return v;
    return ((v << s) | (v >>> (32 - s))) & _mask32;
  }
}
