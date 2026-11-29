import 'package:edunest_app/features/chat/views/chat_list_view.dart';
import 'package:edunest_app/features/Library/presentation/pages/library_page.dart';
import 'package:edunest_app/features/Reminder/presentation/pages/reminder_page.dart';
import 'package:edunest_app/features/auth/presentation/cubits/auth_cabit.dart';
import 'package:edunest_app/features/home/presentation/components/bottom_nav.dart';
import 'package:edunest_app/features/notifications/presentation/cubits/notification_cubit.dart';
import 'package:edunest_app/features/post/presentation/cubits/post_cubit.dart';
import 'package:edunest_app/features/post/presentation/pages/post_page.dart';
import 'package:edunest_app/features/profile/presentation/cubits/profile_cubit.dart';
import 'package:edunest_app/features/profile/presentation/pages/view_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  late final postCubit = context.read<PostCubit>();
  bool _showBottomNav = true;
  bool _isNavVisibleOnScroll = true;
  double _lastScrollOffset = 0.0;
  static const double _scrollThreshold = 12.0;

  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  late final NavigatorObserver _navigatorObserver;
  void fetchforyou() {
    final user = context.read<ProfileCubit>().currentUser;
    if (user == null) return;
    postCubit.fetchAllPostsbypublic();
  }

  @override
  void initState() {
    super.initState();

    _navigatorObserver = _HomeNavigatorObserver(
      onNavigationChanged: _updateBottomNav,
    );

    final authUser = context.read<AuthCubit>().currentUser;

    if (authUser != null) {
      context.read<ProfileCubit>().fetchUserProfile(authUser.uid);
      context.read<NotificationCubit>().fetchNotifications(authUser.uid);
    }
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) {
      return false;
    }

    final currentOffset = notification.metrics.pixels;

    // Reaching top of the feed (pixels <= 20) reveals it
    if (currentOffset <= 20) {
      if (!_isNavVisibleOnScroll) {
        setState(() {
          _isNavVisibleOnScroll = true;
        });
      }
      _lastScrollOffset = currentOffset;
      return false;
    }

    // Ignore overscroll bounce beyond extents
    if (currentOffset > notification.metrics.maxScrollExtent || currentOffset < 0) {
      return false;
    }

    final delta = currentOffset - _lastScrollOffset;
    if (delta.abs() > _scrollThreshold) {
      if (delta > 0 && _isNavVisibleOnScroll) {
        // Scrolling DOWN hides smoothly
        setState(() {
          _isNavVisibleOnScroll = false;
        });
      } else if (delta < 0 && !_isNavVisibleOnScroll) {
        // Scrolling UP shows smoothly
        setState(() {
          _isNavVisibleOnScroll = true;
        });
      }
      _lastScrollOffset = currentOffset;
    }

    return false;
  }

  void _updateBottomNav() {
    final navigator = _navigatorKey.currentState;

    if (navigator == null) return;

    final shouldShow = navigator.canPop() == false;

    if (_showBottomNav != shouldShow) {
      setState(() {
        _showBottomNav = shouldShow;
        if (shouldShow) {
          _isNavVisibleOnScroll = true;
        }
      });
    }
  }

  void _onTap(int index) {
    setState(() {
      _selectedIndex = index;
      _showBottomNav = true;
      _isNavVisibleOnScroll = true;
    });

    _navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (context) {
          switch (index) {
            case 0:
              return const PostPage();
            case 1:
              return LibraryPage();
            case 2:
              return ReminderPage();
            case 3:
              final userId = context.read<AuthCubit>().currentUser?.uid;
              if (userId == null) {
                return const Scaffold(
                  body: Center(child: Text('Please sign in to view chats.')),
                );
              }
              return ChatListView(currentUserId: userId);
            case 4:
              final uid = context.read<AuthCubit>().currentUser?.uid ?? '';
              return ViewProfile(
                uid: uid,
                // Drawer opened → hide bottom navigation
                onDrawerOpened: () {
                  setState(() {
                    _showBottomNav = false;
                  });
                },
                // Drawer closed → show bottom navigation
                onDrawerClosed: () {
                  setState(() {
                    _showBottomNav = true;
                    _isNavVisibleOnScroll = true;
                  });
                },
              );

            default:
              return const PostPage();
          }
        },
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<ProfileCubit>().currentUser;
    final shouldShow = _showBottomNav && _isNavVisibleOnScroll;

    return Scaffold(
      body: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _handleScrollNotification,
            child: Navigator(
              key: _navigatorKey,
              observers: [_navigatorObserver],
              onGenerateRoute: (settings) {
                return MaterialPageRoute(builder: (context) => const PostPage());
              },
            ),
          ),

          // Bottom Navigation with Auto-Hide AnimatedSlide
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedSlide(
              offset: Offset(0, shouldShow ? 0 : 1.3),
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeInOutCubic,
              child: AnimatedOpacity(
                opacity: shouldShow ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: IgnorePointer(
                  ignoring: !shouldShow,
                  child: MyBottomNavBar(
                    currentIndex: _selectedIndex,
                    onTap: _onTap,
                    profileImageUrl: user?.profileImageUrl ?? '',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Detects when a secondary page is pushed or popped.
class _HomeNavigatorObserver extends NavigatorObserver {
  final VoidCallback onNavigationChanged;

  _HomeNavigatorObserver({required this.onNavigationChanged});

  @override
  void didPush(Route route, Route? previousRoute) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      onNavigationChanged();
    });
  }

  @override
  void didPop(Route route, Route? previousRoute) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      onNavigationChanged();
    });
  }

  @override
  void didRemove(Route route, Route? previousRoute) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      onNavigationChanged();
    });
  }

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      onNavigationChanged();
    });
  }
}
