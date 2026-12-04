import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:edunest_app/features/profile/domain/entities/profile_user.dart';

import '../domain/security_privacy_repo.dart';

class FirebaseSecurityPrivacyRepo implements SecurityPrivacyRepo {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _firebaseAuth.currentUser;
    if (user == null || user.email == null) {
      throw Exception('User is not logged in.');
    }

    try {
      // 1. Re-authenticate
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(cred);

      // 2. Update password
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw Exception('The current password entered is incorrect.');
      } else if (e.code == 'weak-password') {
        throw Exception('The new password is too weak.');
      } else if (e.code == 'requires-recent-login') {
        throw Exception(
          'Please log out and log in again before changing password.',
        );
      }
      throw Exception('Failed to update password: ${e.message}');
    } catch (e) {
      throw Exception('Error changing password: $e');
    }
  }

  @override
  Future<void> sendOtpCode({
    required String email,
    required String purpose,
  }) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw Exception('User not logged in.');
    }

    try {
      // Generate 6-digit random code
      final random = Random.secure();
      final codeInt = 100000 + random.nextInt(900000);
      final code = codeInt.toString();

      // Generate salt
      final saltBytes = List<int>.generate(16, (_) => random.nextInt(256));
      final salt = base64Encode(saltBytes);

      // Compute SHA-256 hash with salt
      final hash = sha256.convert(utf8.encode('$code$salt')).toString();

      // Expires in 10 minutes, max 5 attempts
      final expiresAt = DateTime.now().add(const Duration(minutes: 10));

      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('security')
          .doc('otp_verification')
          .set({
            'hash': hash,
            'salt': salt,
            'expiresAt': Timestamp.fromDate(expiresAt),
            'attempts': 0,
            'maxAttempts': 5,
            'purpose': purpose,
            'email': email,
            'createdAt': FieldValue.serverTimestamp(),
          });

      // Log the OTP securely for verification/testing
      debugPrint('==================================================');
      debugPrint('[EduNest OTP Code] For $email ($purpose): $code');
      debugPrint('Expires at: $expiresAt');
      debugPrint('==================================================');
    } catch (e) {
      throw Exception('Failed to generate verification code: $e');
    }
  }

  @override
  Future<bool> verifyOtpCode({
    required String enteredCode,
    required String purpose,
  }) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw Exception('User not logged in.');
    }

    try {
      final docRef = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('security')
          .doc('otp_verification');

      final snapshot = await docRef.get();
      if (!snapshot.exists) {
        throw Exception(
          'No active verification code found. Please request a new one.',
        );
      }

      final data = snapshot.data()!;
      final expectedHash = data['hash'] as String? ?? '';
      final salt = data['salt'] as String? ?? '';
      final Timestamp? expiresTimestamp = data['expiresAt'] as Timestamp?;
      final int attempts = data['attempts'] as int? ?? 0;
      final int maxAttempts = data['maxAttempts'] as int? ?? 5;
      final String codePurpose = data['purpose'] as String? ?? '';

      if (codePurpose != purpose) {
        throw Exception('Invalid verification context.');
      }

      if (expiresTimestamp != null &&
          DateTime.now().isAfter(expiresTimestamp.toDate())) {
        await docRef.delete();
        throw Exception(
          'Verification code has expired. Please request a new code.',
        );
      }

      if (attempts >= maxAttempts) {
        await docRef.delete();
        throw Exception(
          'Too many failed attempts. For your security, this code has been invalidated.',
        );
      }

      // Check hash
      final enteredHash = sha256
          .convert(utf8.encode('$enteredCode$salt'))
          .toString();

      if (enteredHash == expectedHash) {
        // Success: remove the OTP doc
        await docRef.delete();
        return true;
      } else {
        // Increment attempts
        await docRef.update({'attempts': attempts + 1});
        final remainingAttempts = maxAttempts - (attempts + 1);
        throw Exception(
          'Invalid verification code. $remainingAttempts ${remainingAttempts == 1 ? "attempt" : "attempts"} remaining.',
        );
      }
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<List<ProfileUser>> fetchBlockedUsers(String currentUserId) async {
    if (currentUserId.isEmpty) {
      throw ArgumentError.value(currentUserId, 'currentUserId');
    }

    try {
      final userRef = _firestore.collection('users').doc(currentUserId);
      final blockedDocsFuture = userRef.collection('blocked').get();
      final userDocFuture = userRef.get();
      final blockedDocs = await blockedDocsFuture;
      final userDoc = await userDocFuture;
      final blockedDataById = {
        for (final doc in blockedDocs.docs) doc.id: doc.data(),
      };
      final legacyBlockedUsers = userDoc.data()?['blockedUsers'];
      final peerIds = <String>{
        ...blockedDataById.keys,
        if (legacyBlockedUsers is Iterable)
          ...legacyBlockedUsers.whereType<String>().where(
            (id) => id.isNotEmpty && id != currentUserId,
          ),
      };

      if (peerIds.isEmpty) return [];

      final blockedUsers = <ProfileUser>[];
      for (final peerId in peerIds) {
        final blockedData =
            blockedDataById[peerId] ?? const <String, dynamic>{};
        final fallbackUser = ProfileUser(
          uid: peerId,
          email: '',
          name: blockedData['name'] as String? ?? 'EduNest User ($peerId)',
          bio: '',
          profileImageUrl: blockedData['profileImageUrl'] as String? ?? '',
          followers: [],
          following: [],
          dateofbirth: '',
          gender: '',
          phoneNumber: '',
          address: '',
          university: '',
          major: blockedData['major'] as String? ?? '',
          years: '',
          semester: '',
          hobbies: '',
          nickname: '',
          relationshipStatus: '',
        );

        var blockedUser = fallbackUser;
        try {
          final userDoc = await _firestore
              .collection('users')
              .doc(peerId)
              .get();
          if (userDoc.exists) {
            final data = userDoc.data()!;
            data['uid'] = peerId;
            blockedUser = ProfileUser.fromJson(data);
          }
        } catch (e) {
          debugPrint('Could not load blocked user profile $peerId: $e');
        }
        blockedUsers.add(blockedUser);
      }

      return blockedUsers;
    } catch (e) {
      throw Exception('Failed to fetch blocked users: $e');
    }
  }

  @override
  Future<void> unblockUser(String currentUserId, String targetUserId) async {
    try {
      final participants = [currentUserId, targetUserId]..sort();
      final chatRef = _firestore
          .collection('chats')
          .doc(participants.join('_'));
      final chatSnapshot = await chatRef.get();
      final userRef = _firestore.collection('users').doc(currentUserId);

      final batch = _firestore.batch();
      batch.delete(userRef.collection('blocked').doc(targetUserId));
      batch.set(userRef, {
        'blockedUsers': FieldValue.arrayRemove([targetUserId]),
      }, SetOptions(merge: true));
      if (chatSnapshot.exists) {
        batch.set(chatRef, {
          'blockedBy_$currentUserId': false,
        }, SetOptions(merge: true));
      }
      await batch.commit();
    } catch (e) {
      throw Exception('Failed to unblock user: $e');
    }
  }

  @override
  Future<void> blockUser(String currentUserId, ProfileUser targetUser) async {
    if (currentUserId == targetUser.uid) {
      throw ArgumentError('You cannot block your own account.');
    }

    final userRef = _firestore.collection('users').doc(currentUserId);
    final blockRef = userRef.collection('blocked').doc(targetUser.uid);
    try {
      final batch = _firestore.batch();
      batch.set(blockRef, {
        'blockedAt': FieldValue.serverTimestamp(),
        'name': targetUser.name,
        'profileImageUrl': targetUser.profileImageUrl,
        'major': targetUser.major,
      });
      batch.set(userRef, {
        'blockedUsers': FieldValue.arrayUnion([targetUser.uid]),
      }, SetOptions(merge: true));
      await batch.commit();
    } catch (e) {
      throw Exception('Failed to block user: $e');
    }

    final participants = [currentUserId, targetUser.uid]..sort();
    try {
      await _firestore.collection('chats').doc(participants.join('_')).set({
        'participants': participants,
        'blockedBy_$currentUserId': true,
      }, SetOptions(merge: true));
    } catch (e) {
      throw Exception(
        'User was blocked, but chat blocking could not be synchronized: $e',
      );
    }
  }

  @override
  Future<bool> isBlockedBy(String blockerId, String targetUserId) async {
    final blockDoc = await _firestore
        .collection('users')
        .doc(blockerId)
        .collection('blocked')
        .doc(targetUserId)
        .get();
    return blockDoc.exists;
  }

  @override
  Future<Map<String, dynamic>> fetchPrivacySettings(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists) {
        return _defaultPrivacySettings;
      }
      final data = doc.data();
      final settings = data?['privacySettings'] as Map<String, dynamic>?;
      if (settings == null) {
        return _defaultPrivacySettings;
      }
      return {..._defaultPrivacySettings, ...settings};
    } catch (e) {
      return _defaultPrivacySettings;
    }
  }

  @override
  Future<void> updatePrivacySettings(
    String uid,
    Map<String, dynamic> settings,
  ) async {
    try {
      await _firestore.collection('users').doc(uid).set({
        'privacySettings': settings,
      }, SetOptions(merge: true));
    } catch (e) {
      throw Exception('Failed to update privacy settings: $e');
    }
  }

  static const Map<String, dynamic> _defaultPrivacySettings = {
    'profileVisibility': 'Public', // 'Public', 'Friends Only', 'Private'
    'defaultPostPrivacy': 'Public', // 'Public', 'Friend', 'private'
    'allowTagging': true,
    'showEmail': false,
  };

  @override
  Future<void> requestEmailChange({
    required String newEmail,
    required String currentPassword,
  }) async {
    final user = _firebaseAuth.currentUser;
    if (user == null || user.email == null) {
      throw Exception('User is not logged in.');
    }
    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.verifyBeforeUpdateEmail(newEmail.trim());
      await _firestore.collection('users').doc(user.uid).update({
        'pendingEmail': newEmail.trim(),
        'emailChangeRequestedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'wrong-password':
          throw Exception('The current password entered is incorrect.');
        case 'invalid-email':
          throw Exception('The new email address is invalid.');
        case 'email-already-in-use':
          throw Exception(
            'The new email address is already in use by another account.',
          );
        case 'requires-recent-login':
          throw Exception(
            'Please log out and log in again before changing email.',
          );
        default:
          throw Exception('Failed to request email change: ${e.message}');
      }
    } catch (e) {
      throw Exception('Error requesting email change: $e');
    }
  }

  @override
  Future<bool> syncVerifiedEmailChange() async {
    final user = _firebaseAuth.currentUser;

    if (user == null) return false;

    try {
      // Refresh Firebase authentication information.
      await user.reload();

      final refreshedUser = _firebaseAuth.currentUser;

      if (refreshedUser == null) return false;

      final userRef = _firestore.collection('users').doc(refreshedUser.uid);

      final userDoc = await userRef.get();

      if (!userDoc.exists) return false;

      final data = userDoc.data()!;
      final pendingEmail = data['pendingNewEmail'] as String?;

      // Only synchronize after Firebase confirms the new email.
      if (pendingEmail != null &&
          refreshedUser.email?.toLowerCase() == pendingEmail.toLowerCase()) {
        await userRef.update({
          'email': refreshedUser.email,
          'pendingNewEmail': FieldValue.delete(),
          'emailChangeRequestedAt': FieldValue.delete(),
        });

        return true;
      }

      return false;
    } catch (e) {
      debugPrint('Email synchronization error: $e');
      return false;
    }
  }

  @override
  Future<void> sendEmailVerificationLink() async {
    final user = _firebaseAuth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    try {
      // Refresh user information.
      await user.reload();

      final currentUser = _firebaseAuth.currentUser;

      if (currentUser == null) {
        throw Exception('User session expired. Please log in again.');
      }

      if (currentUser.emailVerified) {
        throw Exception('Your email address is already verified.');
      }

      // Send Firebase verification link to current email.
      await currentUser.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'too-many-requests':
          throw Exception('Too many requests. Please try again later.');

        case 'network-request-failed':
          throw Exception('Please check your internet connection.');

        default:
          throw Exception(e.message ?? 'Failed to send verification email.');
      }
    }
  }
}
