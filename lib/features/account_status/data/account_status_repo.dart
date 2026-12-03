import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:edunest_app/features/auth/domain/entities/app_user.dart';

class AccountStatusRepo {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final Future<void> _googleSignInInitialization = GoogleSignIn.instance
      .initialize(
        serverClientId: '16916775507-1f86dft3upsojobbeiqn8k16psnv4b0g.apps.googleusercontent.com',
      );

  User? get currentFirebaseUser => _firebaseAuth.currentUser;

  /// Fetches the latest user account status from Firestore
  Future<AppUser?> fetchAccountStatus(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists) return null;
      final data = doc.data()!;
      data['uid'] = uid;
      return AppUser.fromJson(data);
    } catch (e) {
      throw Exception('Failed to load account status: $e');
    }
  }

  /// Administrator action: Suspend a user account
  Future<void> suspendAccount({
    required String targetUid,
    required String reason,
    DateTime? suspendedUntil,
  }) async {
    try {
      await _firestore.collection('users').doc(targetUid).update({
        'isSuspended': true,
        'suspensionReason': reason,
        'suspendedAt': FieldValue.serverTimestamp(),
        'suspendedUntil': suspendedUntil != null
            ? Timestamp.fromDate(suspendedUntil)
            : null,
      });
    } catch (e) {
      throw Exception('Failed to suspend account: $e');
    }
  }

  /// Administrator action: Reinstate a suspended user account
  Future<void> reinstateAccount(String targetUid) async {
    try {
      await _firestore.collection('users').doc(targetUid).update({
        'isSuspended': false,
        'suspensionReason': FieldValue.delete(),
        'suspendedAt': FieldValue.delete(),
        'suspendedUntil': FieldValue.delete(),
      });
    } catch (e) {
      throw Exception('Failed to reinstate account: $e');
    }
  }

  /// Permanently deletes the user account and cascading data
  Future<void> deleteAccount({String? currentPassword}) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        throw Exception('No authenticated user found.');
      }

      final isGoogleUser = user.providerData.any(
        (provider) => provider.providerId == 'google.com',
      );

      if (isGoogleUser) {
        await _googleSignInInitialization;

        final googleSignIn = GoogleSignIn.instance;
        if (!googleSignIn.supportsAuthenticate()) {
          throw Exception(
            'Google re-authentication is not supported on this device.',
          );
        }

        final googleAccount = await googleSignIn.authenticate();
        final idToken = googleAccount.authentication.idToken;
        if (idToken == null) {
          throw Exception(
            'Google re-authentication did not return an ID token.',
          );
        }

        final credential = GoogleAuthProvider.credential(idToken: idToken);
        await user.reauthenticateWithCredential(credential);
      } else {
        if (currentPassword == null || currentPassword.isEmpty) {
          throw Exception(
            'Password re-authentication is required to delete your account.',
          );
        }

        final email = user.email;
        if (email == null || email.isEmpty) {
          throw Exception('No email address is associated with this account.');
        }

        final credential = EmailAuthProvider.credential(
          email: email,
          password: currentPassword,
        );
        await user.reauthenticateWithCredential(credential);
      }

      final users = await _firestore.collection('users').get();
      final writes = <DocumentReference<Map<String, dynamic>>>[];
      for (final profile in users.docs) {
        if (profile.id == user.uid) continue;
        writes.add(profile.reference);
      }
      for (var index = 0; index < writes.length; index += 400) {
        final batch = _firestore.batch();
        for (final reference
            in writes.skip(index).take(400).toList(growable: false)) {
          batch.update(reference, {
            'followers': FieldValue.arrayRemove([user.uid]),
            'following': FieldValue.arrayRemove([user.uid]),
          });
        }
        await batch.commit();
      }

      await _firestore.collection('users').doc(user.uid).delete();
      await user.delete();
      await _firebaseAuth.signOut();
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          throw Exception('The password entered is incorrect.');
        case 'requires-recent-login':
          throw Exception(
            'Please log out and log in again before deleting your account.',
          );
        case 'network-request-failed':
          throw Exception(
            'A network error occurred. Check your connection and try again.',
          );
        case 'too-many-requests':
          throw Exception('Too many attempts. Please wait and try again.');
        default:
          throw Exception(
            e.message ?? 'Could not re-authenticate your account.',
          );
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Could not delete your account: $e');
    }
  }
}
