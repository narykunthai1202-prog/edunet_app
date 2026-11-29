import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';

import '../Cubits/faq_cubit.dart';
import '../Cubits/faq_state.dart';
import '../../data/firebase_faq_repos.dart';
import '../../data/faq_data.dart';
import '../../domain/entities/faq_item.dart';
import '../components/contact_support_card.dart';
import '../components/faq_tile.dart';

class FaqPage extends StatelessWidget {
  const FaqPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => FaqCubit(faqRepo: FirebaseFaqRepository())..fetchFaqs(),
      child: const _FaqPageContent(),
    );
  }
}

class _FaqPageContent extends StatefulWidget {
  const _FaqPageContent();

  @override
  State<_FaqPageContent> createState() => _FaqPageContentState();
}

class _FaqPageContentState extends State<_FaqPageContent> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = FaqCategories.all;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<FaqItem> _filterFaqs(List<FaqItem> faqs) {
    return faqs.where((item) {
      final matchesCategory =
          _selectedCategory == FaqCategories.all ||
          item.category == _selectedCategory;

      final query = _searchQuery.trim().toLowerCase();
      if (query.isEmpty) {
        return matchesCategory;
      }

      final matchesQuestion = item.question.toLowerCase().contains(query);
      final matchesAnswer = item.answer.toLowerCase().contains(query);
      final matchesTags = item.tags.any(
        (tag) => tag.toLowerCase().contains(query),
      );

      return matchesCategory &&
          (matchesQuestion || matchesAnswer || matchesTags);
    }).toList();
  }

  List<String> _categoriesFor(List<FaqItem> faqs) {
    final available = faqs
        .map((item) => item.category)
        .where((category) => category.isNotEmpty)
        .toSet();
    final known = FaqCategories.list
        .where((category) => category != FaqCategories.all)
        .where(available.contains)
        .toList();
    final additional = available.difference(known.toSet()).toList()..sort();
    return [FaqCategories.all, ...known, ...additional];
  }

  Future<void> _handleVote(FaqItem item, bool isHelpful) async {
    try {
      final updatedFaq = await context.read<FaqCubit>().voteFaq(
        item,
        isHelpful,
      );
      if (!mounted) return;
      setState(() {
        item.userVote = updatedFaq.userVote;
        item.helpfulCount = updatedFaq.helpfulCount;
        item.unhelpfulCount = updatedFaq.unhelpfulCount;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isHelpful
                ? 'Thank you! Marked as helpful.'
                : 'Thank you for your feedback.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save your feedback: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: colorScheme.inversePrimary,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'FAQ & Help Center',
          style: TextStyle(
            color: colorScheme.inversePrimary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: BlocBuilder<FaqCubit, FaqState>(
        builder: (context, state) {
          final faqs = state is FaqLoaded ? state.faqs : const <FaqItem>[];
          final filtered = _filterFaqs(faqs);
          final categories = _categoriesFor(faqs);

          return CustomScrollView(
            slivers: [
              // Header description
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Frequently Asked Questions',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.inversePrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Find quick answers to common questions about your EduNest account, classes, posts, and security.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Search Bar
                      Container(
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF242227)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : colorScheme.outline.withValues(alpha: 0.15),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: isDark ? 0.2 : 0.03,
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (val) {
                            setState(() {
                              _searchQuery = val;
                            });
                          },
                          style: TextStyle(
                            fontSize: 14,
                            color: colorScheme.inversePrimary,
                          ),
                          decoration: InputDecoration(
                            hintText:
                                'Search questions, keywords, or topics...',
                            hintStyle: TextStyle(
                              fontSize: 13.5,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            prefixIcon: Icon(
                              Iconsax.search_normal_1,
                              color: colorScheme.secondary,
                              size: 20,
                            ),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 18),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {
                                        _searchQuery = '';
                                      });
                                    },
                                  )
                                : null,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Categories Horizontal Chips
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 44,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final cat = categories[index];
                      final isSelected = _selectedCategory == cat;

                      return ChoiceChip(
                        label: Text(cat),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _selectedCategory = cat;
                            });
                          }
                        },
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : colorScheme.inversePrimary,
                        ),
                        selectedColor: colorScheme.primary,
                        backgroundColor: isDark
                            ? const Color(0xFF2B282D)
                            : colorScheme.surface,
                        side: BorderSide(
                          color: isSelected
                              ? Colors.transparent
                              : colorScheme.outline.withValues(alpha: 0.15),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        showCheckmark: false,
                      );
                    },
                  ),
                ),
              ),

              if (state is FaqLoading || state is FaqInitial)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (state is FaqError)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Text(
                          'Could not load FAQs: ${state.message}',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colorScheme.error),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => context.read<FaqCubit>().fetchFaqs(),
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (state is FaqLoaded) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                    child: Row(
                      children: [
                        Text(
                          '${filtered.length} questions found',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (_searchQuery.isNotEmpty ||
                            _selectedCategory != FaqCategories.all) ...[
                          const Spacer(),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _searchController.clear();
                                _searchQuery = '';
                                _selectedCategory = FaqCategories.all;
                              });
                            },
                            child: Text(
                              'Reset filters',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // FAQ List or Empty State
                if (filtered.isEmpty)
                  SliverToBoxAdapter(
                    child: Container(
                      margin: const EdgeInsets.all(20),
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF242227) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : colorScheme.outline.withValues(alpha: 0.15),
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Iconsax.search_status,
                            size: 48,
                            color: colorScheme.secondary.withValues(alpha: 0.6),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            faqs.isEmpty
                                ? 'No FAQs available'
                                : 'No matching questions found',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.inversePrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            faqs.isEmpty
                                ? 'Please check back later for frequently asked questions.'
                                : 'Try searching with different terms or select "All" categories.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              setState(() {
                                _searchController.clear();
                                _searchQuery = '';
                                _selectedCategory = FaqCategories.all;
                              });
                            },
                            child: const Text('Show All Questions'),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final item = filtered[index];
                        return FaqTile(
                          key: ValueKey(item.id),
                          item: item,
                          onVote: (isHelpful) => _handleVote(item, isHelpful),
                        );
                      }, childCount: filtered.length),
                    ),
                  ),
              ],

              // Contact Support Card
              const SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(child: ContactSupportCard()),
              ),
            ],
          );
        },
      ),
    );
  }
}
