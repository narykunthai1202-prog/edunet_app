import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:edunest_app/features/profile/domain/entities/profile_user.dart';

import '../../data/firebase_security_privacy_repo.dart';

class BlockedUsersSheet extends StatefulWidget {
  final String currentUserId;

  const BlockedUsersSheet({super.key, required this.currentUserId});

  @override
  State<BlockedUsersSheet> createState() => _BlockedUsersSheetState();
}

class _BlockedUsersSheetState extends State<BlockedUsersSheet> {
  final FirebaseSecurityPrivacyRepo _repo = FirebaseSecurityPrivacyRepo();
  List<ProfileUser> _blockedUsers = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadBlocked();
  }

  Future<void> _loadBlocked() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await _repo.fetchBlockedUsers(widget.currentUserId);
      if (!mounted) return;
      setState(() {
        _blockedUsers = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

Future<void> _unblock(ProfileUser user) async {
  try {
    await _repo.unblockUser(widget.currentUserId, user.uid);

    if (!mounted) return;

    setState(() {
      _blockedUsers.removeWhere((u) => u.uid == user.uid);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${user.name} has been unblocked.'),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Failed to unblock: $e'),
        backgroundColor: Colors.red,
      ),
    );
  }
}
@override
Widget build(BuildContext context) {
  final colorScheme = Theme.of(context).colorScheme;

  return Container(
    height: MediaQuery.of(context).size.height * 0.75,
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
    decoration: BoxDecoration(
      color: colorScheme.surface,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(24),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: colorScheme.outline.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),

        const Text(
          'Blocked Users',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        const Text(
          'Manage the people you have blocked.',
        ),

        const SizedBox(height: 20),

       Expanded(
  child: _isLoading
      ? const Center(child: CircularProgressIndicator())
      : _errorMessage != null
          ? Center(child: Text(_errorMessage!))
          : _blockedUsers.isEmpty
              ? const Center(child: Text('No blocked users'))
              : ListView.builder(
                  itemCount: _blockedUsers.length,
                  itemBuilder: (context, index) {
                    final user = _blockedUsers[index];

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundImage: CachedNetworkImageProvider(user.profileImageUrl),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(user.name),
                          ),
                          TextButton(
                            onPressed: () => _unblock(user),
                            child: const Text('Unblock'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
),
      ],
    ),
  );
}
}