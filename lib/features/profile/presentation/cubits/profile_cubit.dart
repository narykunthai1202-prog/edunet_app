import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:edunest_app/features/notifications/domain/entities/notification.dart';
import 'package:edunest_app/features/notifications/domain/repositories/notification_repo.dart';
import 'package:edunest_app/features/post/domain/repos/post_repos.dart';
import 'package:edunest_app/features/profile/domain/entities/profile_user.dart';
import 'package:edunest_app/features/profile/domain/repos/profile_repo.dart';
import 'package:edunest_app/features/profile/presentation/cubits/profile_states.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfileCubit extends Cubit<ProfileStates> {
  final ProfileRepo profileRepo;
  final NotificationRepo notificationRepo;
  final PostRepo postRepo;
  ProfileCubit({
    required this.profileRepo,
    required this.notificationRepo,
    required this.postRepo,
  }) : super(ProfileInitial());

  ProfileUser? get currentUser {
    final currentState = state;
    if (currentState is ProfileLoaded) {
      return currentState.profileUser;
    }
    return null;
  }

  void clearProfile() {
    emit(ProfileInitial());
  }

  //fetch user profile using repo
  Future<void> fetchUserProfile(String uid) async {
    if (uid.isEmpty) {
      emit(ProfileError("No user ID provided"));
      return;
    }
    try {
      emit(ProfileLoading());
      final user = await profileRepo.fetchUserProfile(uid);
      if (user != null) {
        emit(ProfileLoaded(user));
      } else {
        emit(ProfileError("User not Found"));
      }
    } catch (e) {
      emit(ProfileError(e.toString()));
    }
  }

  //return user profile givern uid
  Future<ProfileUser?> getUserProfile(String uid) async {
    final user = await profileRepo.fetchUserProfile(uid);
    return user;
  }

  //update bio
  
Future<void> updateProfile({
  required String uid,
  String? newBio,
  String? newName,
  String? newEmail,
  File? image,
  String? newDateofbirth,
  String? newGender,
  String? newPhoneNumber,
  String? newAddress,
  String? newUniversity,
  String? newMajor,
  String? newYears,
  String? newSemester,
  String? newHobbies,
  String? newNickname,
  String? newRelationshipStatus,
}) async {
  emit(ProfileLoading());

  try {
    // 1. Fetch existing profile
    final existingUser = await profileRepo.fetchUserProfile(uid);

    if (existingUser == null) {
      emit(ProfileError('Failed to fetch user'));
      return;
    }

    // 2. Keep existing image unless a new image is selected
    String imageUrl = existingUser.profileImageUrl;

    if (image != null) {
      imageUrl = await profileRepo.uploadProfileImage(image);
    }

    // 3. Create updated profile
    final updatedProfile = existingUser.copyWith(
      newName: newName ?? existingUser.name,
      newEmail: newEmail ?? existingUser.email,
      newBio: newBio ?? existingUser.bio,
      newProfileImageUrl: imageUrl,
      newDateofbirth: newDateofbirth ?? existingUser.dateofbirth,
      newGender: newGender ?? existingUser.gender,
      newPhoneNumber: newPhoneNumber ?? existingUser.phoneNumber,
      newAddress: newAddress ?? existingUser.address,
      newUniversity: newUniversity ?? existingUser.university,
      newMajor: newMajor ?? existingUser.major,
      newYears: newYears ?? existingUser.years,
      newSemester: newSemester ?? existingUser.semester,
      newHobbies: newHobbies ?? existingUser.hobbies,
      newNickname: newNickname ?? existingUser.nickname,
      newRelationshipStatus:
          newRelationshipStatus ?? existingUser.relationshipStatus,
    );

    // 4. Save to Firestore
    await profileRepo.updateProfile(updatedProfile);

    // 5. Emit updated profile directly
    // No second fetch and no second ProfileLoading state.
    emit(ProfileLoaded(updatedProfile));

  } catch (e) {
    emit(ProfileError('Failed to update profile: $e'));
  }
}

  Future<void> toggleFollow(String currentUserid, String targetUserId) async {
    try {
      // Follow or unfollow first
      await profileRepo.toggleFollow(currentUserid, targetUserId);

      // Don't notify yourself
      if (currentUserid == targetUserId) {
        return;
      }

      // Check the new follow status
      final isFollowing = await profileRepo.isFollowing(
        currentUserid,
        targetUserId,
      );

      if (isFollowing) {
        // User just FOLLOWED
        final senderProfile = await profileRepo.fetchUserProfile(currentUserid);

        final notification = Notification(
          id: FirebaseFirestore.instance.collection('notifications').doc().id,
          receiverId: targetUserId,
          senderId: currentUserid,
          type: 'follow',
          title: 'New Follower 👤',
          message: '${senderProfile?.name ?? 'Someone'} followed you',
          postId: null,
          isRead: false,
          senderProfileImageurl: senderProfile?.profileImageUrl ?? '',
          createdAt: Timestamp.now(),
        );

        await notificationRepo.createNotification(notification);
      } else {
        // User just UNFOLLOWED
        final existingNotification = await notificationRepo
            .getfollowNotification(currentUserid, targetUserId);

        if (existingNotification != null) {
          await notificationRepo.deleteNotification(existingNotification.id);
        }
      }
    } catch (e) {
      emit(ProfileError('Error toggling follow: $e'));
    }
  }

  Future<int> getPostCount(String uid) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('posts')
        .where('userId', isEqualTo: uid)
        .get();

    return snapshot.docs.length;
  }

  Future<List<ProfileUser>> fetchPeopleYouDontFollowBack(
    String currentUserId,
  ) async {
    return await profileRepo.fetchPeopleYouDontFollowBack(currentUserId);
  }

  Future<List<ProfileUser>> fetchSuggestedUsers(String currentUserId) async {
    return await profileRepo.fetchSuggestedUsers(currentUserId);
  }
}
