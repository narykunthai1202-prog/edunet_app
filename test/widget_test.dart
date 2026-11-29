import 'package:edunest_app/core/theme/app_theme.dart';
import 'package:edunest_app/features/Reminder/presentation/pages/widgets/day_cell.dart';
import 'package:edunest_app/features/post/presentation/components/my_bubble.dart';
import 'package:edunest_app/features/profile/presentation/components/profile_stats.dart';
import 'package:edunest_app/features/profile/presentation/pages/follow_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('calendar selection uses the active theme color', (tester) async {
    final theme = AppTheme.darkTheme;

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: DayCell(
            day: DateTime(2026, 11, 29),
            isSelected: true,
            onOpenDay: () {},
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
        ),
      ),
    );

    final selectedCircle = tester.widget<Container>(
      find
          .ancestor(of: find.text('29'), matching: find.byType(Container))
          .first,
    );
    expect(
      (selectedCircle.decoration! as BoxDecoration).color,
      theme.colorScheme.primary,
    );
  });

  testWidgets('profile tabs remain readable in dark mode', (tester) async {
    final theme = AppTheme.darkTheme;

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(
          body: Row(
            children: [
              MyBubble(
                key: ValueKey('selected-tab'),
                text: 'About',
                iconData: Icons.info_outline,
                isSelected: true,
              ),
              MyBubble(
                key: ValueKey('unselected-tab'),
                text: 'Posts',
                iconData: Icons.book_outlined,
              ),
            ],
          ),
        ),
      ),
    );

    final selectedTab = find.byKey(const ValueKey('selected-tab'));
    final selectedDecoration =
        tester
                .widget<AnimatedContainer>(
                  find.descendant(
                    of: selectedTab,
                    matching: find.byType(AnimatedContainer),
                  ),
                )
                .decoration!
            as BoxDecoration;
    expect(selectedDecoration.color, theme.colorScheme.primary);
    expect(
      tester
          .widget<Icon>(
            find.descendant(of: selectedTab, matching: find.byType(Icon)),
          )
          .color,
      theme.colorScheme.onPrimary,
    );
    expect(
      tester
          .widget<Text>(
            find.descendant(of: selectedTab, matching: find.text('About')),
          )
          .style!
          .color,
      theme.colorScheme.onPrimary,
    );
  });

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
