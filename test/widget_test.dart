import 'package:edunest_app/features/profile/presentation/components/profile_stats.dart';
import 'package:edunest_app/features/profile/presentation/pages/follow_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('profile stats open only the selected relationship list', (
    tester,
  ) async {
    var followerTaps = 0;
    var followingTaps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ProfileStats(
                postCount: 3,
                followerCount: 5,
                followingCount: 7,
                onFollowersTap: () => followerTaps++,
                onFollowingTap: () => followingTaps++,
              ),
              const Text('Profile page'),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Followers'));
    expect(followerTaps, 1);
    expect(followingTaps, 0);

    await tester.tap(find.text('Following'));
    expect(followerTaps, 1);
    expect(followingTaps, 1);

    await tester.tap(find.text('Posts'));
    expect(followerTaps, 1);
    expect(followingTaps, 1);
    expect(find.text('Profile page'), findsOneWidget);
  });

  testWidgets('following list can open on its tab', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: FollowPage(followers: [], following: [], initialIndex: 1),
      ),
    );

    final tabController = DefaultTabController.of(
      tester.element(find.byType(TabBar)),
    );
    expect(tabController.index, 1);
  });
}
