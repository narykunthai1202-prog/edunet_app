import 'package:edunest_app/features/profile/presentation/components/user_detail.dart';
import 'package:flutter/material.dart';
import 'package:edunest_app/features/profile/domain/entities/profile_user.dart';
import 'package:iconsax/iconsax.dart';

class AboutSection extends StatelessWidget {
  final ProfileUser user;

  const AboutSection({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colorScheme.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Personal Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),

                    const SizedBox(height: 2),

                    Text(
                      'Some information about this user',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            // Divider
            Divider(color: colorScheme.outlineVariant, height: 1),
            const SizedBox(height: 12),
            // Details
            UserDetail(user: user.address, icon: Iconsax.location),
            UserDetail(user: user.dateofbirth, icon: Iconsax.cake),
            UserDetail(user: user.relationshipStatus, icon: Iconsax.heart),
             UserDetail(user: user.phoneNumber, icon: Iconsax.call),
             UserDetail(user: user.email, icon: Iconsax.sms),
            const SizedBox(height: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Education',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),

                const SizedBox(height: 2),
                Text(
                  'Educational background at Our University',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            // Divider
            Divider(color: colorScheme.outlineVariant, height: 1),
            const SizedBox(height: 12),
            // Details
            UserDetail(user: user.university, icon: Iconsax.building),
            UserDetail(user: user.major, icon: Iconsax.book),
            UserDetail(user: '${user.years} ${user.semester}', icon: Iconsax.calendar_1),
           
            const SizedBox(height: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hobbies',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),

                const SizedBox(height: 2),
                Text(
                  'What this user likes to do in their free time',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            // Divider
            Divider(color: colorScheme.outlineVariant, height: 1),
            const SizedBox(height: 12),
            // Details
            UserDetail(user: user.hobbies, icon: Iconsax.activity),
           
          
          ],
        ),
      ),
    );
  }
}
