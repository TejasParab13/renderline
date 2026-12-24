import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TeamMemberTile extends StatelessWidget {
  final Map<String, dynamic> member;

  const TeamMemberTile({super.key, required this.member});

  @override
  Widget build(BuildContext context) {
    final isDistributor = member['role'] == 'distributor';
    final photoUrl = member['photoUrl'];
    final name = member['name'] ?? 'Unknown';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          radius: 24,
          backgroundImage: (photoUrl != null && photoUrl.isNotEmpty)
              ? NetworkImage(photoUrl)
              : null,
          child: (photoUrl == null || photoUrl.isEmpty)
              ? Text(
                  name[0].toUpperCase(),
                  style: GoogleFonts.inter(
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                )
              : null,
        ),
        title: Text(
          name,
          style: GoogleFonts.inter(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          member['email'] ?? '',
          style: GoogleFonts.inter(fontSize: 13),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: isDistributor
                ? Colors.purple.withValues(alpha: 0.1)
                : Colors.blue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            member['role']?.toUpperCase() ?? 'MEMBER',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isDistributor ? Colors.purple : Colors.blue,
            ),
          ),
        ),
      ),
    );
  }
}
