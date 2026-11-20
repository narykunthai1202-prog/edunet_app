import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:edunest_app/features/auth/domain/entities/app_user.dart';

class AccountStatusRepo {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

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
  Future<void> deleteAccount({
    String? currentPassword,
  }) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw Exception('No authenticated user found.');
    }

    // 1. Re-authenticate before sensitive deletion
    final isGoogleUser = user.providerData
        .any((p) => p.providerId == 'google.com');

    if (isGoogleUser) {
      final googleSignIn = GoogleSignIn.instance;
      final googleAccount = await googleSignIn.authenticate();
      final idToken = googleAccount.authentication.idToken;
      if (idToken == null) {
        throw Exception('Google re-authentication did not return an ID token.');
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      await user.reauthenticateWithCredential(credential);
    } else if (currentPassword != null && currentPassword.isNotEmpty) {
      final email = user.email;
      if (email == null || email.isEmpty) {
        throw Exception('No email address is associated with this account.');
      }
      final credential = EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
    } else {
      throw Exception(
        'Password re-authentication is required to delete your account.',
      );
    }

    await user.getIdToken(true);
    final result = await FirebaseFunctions.instanceFor(
      region: 'us-central1',
    ).httpsCallable('deleteAccountData').call();
    if (result.data is! Map || result.data['success'] != true) {
      throw Exception('The account deletion service did not confirm deletion.');
    }
  }
}
