import 'package:flutter/material.dart';

class UserProfileCard extends StatelessWidget {
  final String morphology;
  final String gender;
  final String season;

  const UserProfileCard({
    super.key,
    required this.morphology,
    required this.gender,
    required this.season,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: const Icon(Icons.person_outline, size: 36),
        title: Text('$gender • $morphology'),
        subtitle: Text('Season: $season'),
      ),
    );
  }
}
