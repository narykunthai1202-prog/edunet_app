
import 'package:flutter/material.dart';

enum FeatureIntro {
  library,
  reminder,
  chat,
  forYou,
}

class IntroSlide {
  final String title;
  final String description;
  final IconData icon;

  const IntroSlide({
    required this.title,
    required this.description,
    required this.icon,
  });
}

class FeatureIntroConfig {
  final String featureName;
  final String welcomeTitle;
  final String welcomeDescription;
  final List<IntroSlide> slides;

  const FeatureIntroConfig({
    required this.featureName,
    required this.welcomeTitle,
    required this.welcomeDescription,
    required this.slides,
  });

  static FeatureIntroConfig get(FeatureIntro feature) {
    switch (feature) {
      case FeatureIntro.library:
        return const FeatureIntroConfig(
          featureName: 'Library',
          welcomeTitle: 'Welcome to EduNest Library!',
          welcomeDescription:
              'Your learning resources are all in one place.',
          slides: [
            IntroSlide(
              title: 'Explore Learning Materials',
              description:
                  'Discover educational books and resources.',
              icon: Icons.menu_book_rounded,
            ),
            IntroSlide(
              title: 'Find Your Subject',
              description:
                  'Explore Mathematics, Chemistry, Physics, '
                  'Programming, and more.',
              icon: Icons.category_rounded,
            ),
            IntroSlide(
              title: 'Save and Learn',
              description:
                  'Explore lessons and keep useful resources '
                  'for future learning.',
              icon: Icons.bookmark_rounded,
            ),
          ],
        );

      case FeatureIntro.reminder:
        return const FeatureIntroConfig(
          featureName: 'Reminder',
          welcomeTitle: 'Stay Organized!',
          welcomeDescription:
              'Manage your study life with EduNest.',
          slides: [
            IntroSlide(
              title: 'Create Your Tasks',
              description:
                  'Write down assignments and personal tasks.',
              icon: Icons.add_task_rounded,
            ),
            IntroSlide(
              title: 'Set Your Reminders',
              description:
                  'Choose dates and times so you do not '
                  'forget important tasks.',
              icon: Icons.notifications_active_rounded,
            ),
            IntroSlide(
              title: 'Track Your Progress',
              description:
                  'Complete tasks and stay organized.',
              icon: Icons.check_circle_rounded,
            ),
          ],
        );

      case FeatureIntro.chat:
        return const FeatureIntroConfig(
          featureName: 'Chat',
          welcomeTitle: 'Connect and Learn Together!',
          welcomeDescription:
              'Stay connected with your learning community.',
          slides: [
            IntroSlide(
              title: 'Chat with Friends',
              description:
                  'Send messages and share your ideas.',
              icon: Icons.chat_bubble_rounded,
            ),
            IntroSlide(
              title: 'Share Files and Media',
              description:
                  'Send photos, videos, and documents.',
              icon: Icons.attach_file_rounded,
            ),
            IntroSlide(
              title: 'Learn Together',
              description:
                  'Create group conversations and make '
                  'voice or video calls.',
              icon: Icons.groups_rounded,
            ),
          ],
        );

      case FeatureIntro.forYou:
        return const FeatureIntroConfig(
          featureName: 'For You',
          welcomeTitle: 'Discover Your Community!',
          welcomeDescription:
              'Find people and ideas that inspire you.',
          slides: [
            IntroSlide(
              title: 'Discover Students',
              description:
                  'Find students with similar interests.',
              icon: Icons.people_alt_rounded,
            ),
            IntroSlide(
              title: 'Follow and Connect',
              description:
                  'Follow other learners and build friendships.',
              icon: Icons.person_add_alt_1_rounded,
            ),
            IntroSlide(
              title: 'Explore Posts',
              description:
                  'Discover learning ideas and share '
                  'your knowledge.',
              icon: Icons.explore_rounded,
            ),
          ],
        );
    }
  }
}
