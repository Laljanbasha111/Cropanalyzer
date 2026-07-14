import 'package:flutter/material.dart';

/// Represents a user profile in the Crop Analyzer app.
/// Includes personal, farm, subscription, and preference details.
class UserModel {
  /// Unique user identifier (Firebase Auth UID).
  final String uid;

  /// User's full name.
  final String name;

  /// User's email address.
  final String email;

  /// Phone number (optional).
  final String? phoneNumber;

  /// Profile photo URL (optional).
  final String? photoUrl;

  /// Farm name (optional).
  final String? farmName;

  /// Farm location/address (optional).
  final String? farmLocation;

  /// Farm size in hectares (optional).
  final double? farmSize;

  /// Farm GPS latitude (optional).
  final double? latitude;

  /// Farm GPS longitude (optional).
  final double? longitude;

  /// Full address (optional).
  final String? address;

  /// City (optional).
  final String? city;

  /// State/Province (optional).
  final String? state;

  /// Country (optional).
  final String? country;

  /// Postal/ZIP code (optional).
  final String? pincode;

  /// User bio/description (optional).
  final String? bio;

  /// Farming experience (optional).
  final String? experience;

  /// Crop specializations (optional).
  final List<String>? specialization;

  /// Preferred language (optional).
  final String? language;

  /// Account creation timestamp.
  final DateTime createdAt;

  /// Last login timestamp (optional).
  final DateTime? lastLogin;

  /// Premium subscription status.
  final bool isPremium;

  /// Subscription type (Free/Basic/Premium/Enterprise).
  final String? subscriptionType;

  /// Subscription expiry date (optional).
  final DateTime? subscriptionExpiryDate;

  /// Notifications enabled.
  final bool notificationsEnabled;

  /// Email notifications enabled (optional).
  final bool? emailNotifications;

  /// Push notifications enabled (optional).
  final bool? pushNotifications;

  /// SMS notifications enabled (optional).
  final bool? smsNotifications;

  /// App theme preference (Light/Dark/System).
  final String? theme;

  /// Account active status.
  final bool isActive;

  /// Email/phone verified status.
  final bool isVerified;

  /// Total crops managed (optional).
  final int? totalCrops;

  /// Total analyses performed (optional).
  final int? totalAnalyses;

  /// Total reports generated (optional).
  final int? totalReports;

  /// User achievements (optional).
  final List<String>? achievements;

  /// User preferences (optional).
  final Map<String, dynamic>? preferences;

  /// FCM device tokens for notifications (optional).
  final List<String>? deviceTokens;

  /// Last data sync date (optional).
  final DateTime? lastSyncDate;

  /// Last profile update timestamp (optional).
  final DateTime? updatedAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.phoneNumber,
    this.photoUrl,
    this.farmName,
    this.farmLocation,
    this.farmSize,
    this.latitude,
    this.longitude,
    this.address,
    this.city,
    this.state,
    this.country,
    this.pincode,
    this.bio,
    this.experience,
    this.specialization,
    this.language,
    required this.createdAt,
    this.lastLogin,
    required this.isPremium,
    this.subscriptionType,
    this.subscriptionExpiryDate,
    required this.notificationsEnabled,
    this.emailNotifications,
    this.pushNotifications,
    this.smsNotifications,
    this.theme,
    required this.isActive,
    required this.isVerified,
    this.totalCrops,
    this.totalAnalyses,
    this.totalReports,
    this.achievements,
    this.preferences,
    this.deviceTokens,
    this.lastSyncDate,
    this.updatedAt,
  });

  /// Factory constructor for creating a [UserModel] from JSON data.
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      uid: json['uid'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phoneNumber: json['phoneNumber'],
      photoUrl: json['photoUrl'],
      farmName: json['farmName'],
      farmLocation: json['farmLocation'],
      farmSize: json['farmSize'] != null ? (json['farmSize'] as num).toDouble() : null,
      latitude: json['latitude'] != null ? (json['latitude'] as num).toDouble() : null,
      longitude: json['longitude'] != null ? (json['longitude'] as num).toDouble() : null,
      address: json['address'],
      city: json['city'],
      state: json['state'],
      country: json['country'],
      pincode: json['pincode'],
      bio: json['bio'],
      experience: json['experience'],
      specialization: json['specialization'] != null
          ? List<String>.from(json['specialization'])
          : null,
      language: json['language'],
      createdAt: DateTime.parse(json['createdAt']),
      lastLogin: json['lastLogin'] != null ? DateTime.parse(json['lastLogin']) : null,
      isPremium: json['isPremium'] ?? false,
      subscriptionType: json['subscriptionType'],
      subscriptionExpiryDate: json['subscriptionExpiryDate'] != null
          ? DateTime.parse(json['subscriptionExpiryDate'])
          : null,
      notificationsEnabled: json['notificationsEnabled'] ?? true,
      emailNotifications: json['emailNotifications'],
      pushNotifications: json['pushNotifications'],
      smsNotifications: json['smsNotifications'],
      theme: json['theme'],
      isActive: json['isActive'] ?? true,
      isVerified: json['isVerified'] ?? false,
      totalCrops: json['totalCrops'],
      totalAnalyses: json['totalAnalyses'],
      totalReports: json['totalReports'],
      achievements: json['achievements'] != null
          ? List<String>.from(json['achievements'])
          : null,
      preferences: json['preferences'] != null
          ? Map<String, dynamic>.from(json['preferences'])
          : null,
      deviceTokens: json['deviceTokens'] != null
          ? List<String>.from(json['deviceTokens'])
          : null,
      lastSyncDate: json['lastSyncDate'] != null
          ? DateTime.parse(json['lastSyncDate'])
          : null,
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
    );
  }

  /// Converts the [UserModel] instance to a JSON map.
  Map<String, dynamic> toJson() => {
    'uid': uid,
    'name': name,
    'email': email,
    'phoneNumber': phoneNumber,
    'photoUrl': photoUrl,
    'farmName': farmName,
    'farmLocation': farmLocation,
    'farmSize': farmSize,
    'latitude': latitude,
    'longitude': longitude,
    'address': address,
    'city': city,
    'state': state,
    'country': country,
    'pincode': pincode,
    'bio': bio,
    'experience': experience,
    'specialization': specialization,
    'language': language,
    'createdAt': createdAt.toIso8601String(),
    'lastLogin': lastLogin?.toIso8601String(),
    'isPremium': isPremium,
    'subscriptionType': subscriptionType,
    'subscriptionExpiryDate': subscriptionExpiryDate?.toIso8601String(),
    'notificationsEnabled': notificationsEnabled,
    'emailNotifications': emailNotifications,
    'pushNotifications': pushNotifications,
    'smsNotifications': smsNotifications,
    'theme': theme,
    'isActive': isActive,
    'isVerified': isVerified,
    'totalCrops': totalCrops,
    'totalAnalyses': totalAnalyses,
    'totalReports': totalReports,
    'achievements': achievements,
    'preferences': preferences,
    'deviceTokens': deviceTokens,
    'lastSyncDate': lastSyncDate?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
  };

  /// Creates a copy of this [UserModel] with updated fields.
  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? phoneNumber,
    String? photoUrl,
    String? farmName,
    String? farmLocation,
    double? farmSize,
    double? latitude,
    double? longitude,
    String? address,
    String? city,
    String? state,
    String? country,
    String? pincode,
    String? bio,
    String? experience,
    List<String>? specialization,
    String? language,
    DateTime? createdAt,
    DateTime? lastLogin,
    bool? isPremium,
    String? subscriptionType,
    DateTime? subscriptionExpiryDate,
    bool? notificationsEnabled,
    bool? emailNotifications,
    bool? pushNotifications,
    bool? smsNotifications,
    String? theme,
    bool? isActive,
    bool? isVerified,
    int? totalCrops,
    int? totalAnalyses,
    int? totalReports,
    List<String>? achievements,
    Map<String, dynamic>? preferences,
    List<String>? deviceTokens,
    DateTime? lastSyncDate,
    DateTime? updatedAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      photoUrl: photoUrl ?? this.photoUrl,
      farmName: farmName ?? this.farmName,
      farmLocation: farmLocation ?? this.farmLocation,
      farmSize: farmSize ?? this.farmSize,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      country: country ?? this.country,
      pincode: pincode ?? this.pincode,
      bio: bio ?? this.bio,
      experience: experience ?? this.experience,
      specialization: specialization ?? this.specialization,
      language: language ?? this.language,
      createdAt: createdAt ?? this.createdAt,
      lastLogin: lastLogin ?? this.lastLogin,
      isPremium: isPremium ?? this.isPremium,
      subscriptionType: subscriptionType ?? this.subscriptionType,
      subscriptionExpiryDate: subscriptionExpiryDate ?? this.subscriptionExpiryDate,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      emailNotifications: emailNotifications ?? this.emailNotifications,
      pushNotifications: pushNotifications ?? this.pushNotifications,
      smsNotifications: smsNotifications ?? this.smsNotifications,
      theme: theme ?? this.theme,
      isActive: isActive ?? this.isActive,
      isVerified: isVerified ?? this.isVerified,
      totalCrops: totalCrops ?? this.totalCrops,
      totalAnalyses: totalAnalyses ?? this.totalAnalyses,
      totalReports: totalReports ?? this.totalReports,
      achievements: achievements ?? this.achievements,
      preferences: preferences ?? this.preferences,
      deviceTokens: deviceTokens ?? this.deviceTokens,
      lastSyncDate: lastSyncDate ?? this.lastSyncDate,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Returns display name (name or email).
  String getDisplayName() => name.isNotEmpty ? name : email;

  /// Returns user initials.
  String getInitials() {
    if (name.isEmpty) return email.isNotEmpty ? email[0].toUpperCase() : '?';
    final parts = name.trim().split(' ');
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  /// Checks if profile is complete.
  bool hasCompletedProfile() {
    return name.isNotEmpty &&
        email.isNotEmpty &&
        farmName != null &&
        farmLocation != null &&
        farmSize != null &&
        latitude != null &&
        longitude != null &&
        isVerified;
  }

  /// Checks if subscription is active.
  bool isSubscriptionActive() {
    if (!isPremium || subscriptionExpiryDate == null) return false;
    return DateTime.now().isBefore(subscriptionExpiryDate!);
  }

  /// Returns days until subscription expires.
  int? getDaysUntilExpiry() {
    if (subscriptionExpiryDate == null) return null;
    return subscriptionExpiryDate!.difference(DateTime.now()).inDays;
  }

  /// Returns color representing subscription status.
  Color getSubscriptionStatusColor() {
    if (!isPremium) return Colors.grey;
    if (isSubscriptionActive()) return Colors.green;
    return Colors.red;
  }

  /// Returns experience level (Beginner/Intermediate/Expert).
  String getExperienceLevel() {
    final exp = (experience ?? '').toLowerCase();
    if (exp.contains('beginner')) return 'Beginner';
    if (exp.contains('intermediate')) return 'Intermediate';
    if (exp.contains('expert')) return 'Expert';
    return 'Unknown';
  }

  /// Checks if location data exists.
  bool hasLocation() => latitude != null && longitude != null;

  /// Returns formatted full address.
  String getFullAddress() {
    final parts = [address, city, state, country, pincode]
        .where((e) => e != null && e!.isNotEmpty)
        .map((e) => e!)
        .toList();
    return parts.join(', ');
  }

  /// Returns short summary of the user.
  String getSummary() {
    return '$name (${email}) - ${farmName ?? "No Farm"} | ${subscriptionType ?? "Free"}';
  }

  @override
  String toString() =>
      'UserModel(uid: $uid, name: $name, email: $email, premium: $isPremium, active: $isActive)';

  // -----------------------------
  // Constants
  // -----------------------------

  static const List<String> subscriptionTypes = [
    'Free',
    'Basic',
    'Premium',
    'Enterprise',
  ];

  static const List<String> themeModes = [
    'Light',
    'Dark',
    'System',
  ];

  static const List<String> experienceLevels = [
    'Beginner',
    'Intermediate',
    'Expert',
  ];
}