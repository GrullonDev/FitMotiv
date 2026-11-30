import 'package:fit_motiv/core/network/api_client.dart';

class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    this.fullName = '',
    this.username = '',
    this.fitnessGoal = '',
    this.weight = 0,
    this.height = 0,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: Json.string(json, 'id'),
      email: Json.string(json, 'email'),
      fullName: Json.string(json, 'full_name'),
      username: Json.string(json, 'username'),
      fitnessGoal: Json.string(json, 'fitness_goal'),
      weight: Json.decimal(json, 'weight'),
      height: Json.decimal(json, 'height'),
    );
  }

  final String id;
  final String email;
  final String fullName;
  final String username;
  final String fitnessGoal;
  final double weight;
  final double height;

  String get displayName {
    if (fullName.trim().isNotEmpty) return fullName.trim();
    if (username.trim().isNotEmpty) return username.trim();
    return email;
  }

  String get firstName => displayName.split(' ').first;

  String get initials {
    final parts = displayName
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2);
    final letters = parts.map((p) => p[0].toUpperCase()).join();
    return letters.isEmpty ? '?' : letters;
  }
}
