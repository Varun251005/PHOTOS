import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/gallery/presentation/providers/gallery_providers.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/features/search/presentation/providers/search_providers.dart';
import 'package:pixora/shared/widgets/pixora_bottom_nav_shell.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 25 · Live Search suggestions screen.
class SearchSuggestionsScreen extends ConsumerStatefulWidget {
  const SearchSuggestionsScreen({
    super.key,
    this.initialQuery = '',
  });

  final String initialQuery;

  @override
  ConsumerState<SearchSuggestionsScreen> createState() =>
      _SearchSuggestionsScreenState();
}

class _SearchSuggestionsScreenState
    extends ConsumerState<SearchSuggestionsScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _runSearch(
    String query, {
    String? personId,
    String? monthYear,
  }) {
    ref.read(recentSearchesProvider.notifier).addQuery(query);
    context.push(
      '/search/results',
      extra: <String, String?>{
        'query': query.trim(),
        'personId': personId,
        'monthYear': monthYear,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;

    final people =
        ref.watch(peopleControllerProvider).value?.namedPeople ?? const [];
    final photos = ref.watch(importedPhotosProvider).value ?? const [];
    final recent = ref.watch(recentSearchesProvider).value ?? const [];
    final sections = groupPhotosByMonth(photos);
    final q = _controller.text.trim().toLowerCase();

    final matchingPeople = people
        .where(
          (p) => q.isEmpty || p.label.toLowerCase().contains(q),
        )
        .take(3)
        .toList();

    return PixoraBottomNavScaffold(
      activeTab: PixoraNavTab.search,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PixoraTopBar(title: 'Search'),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              onSubmitted: _runSearch,
              decoration: InputDecoration(
                hintText: 'People, dates, photo names…',
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: palette.textSecondary,
                ),
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() => _controller.clear()),
                      )
                    : null,
                filled: true,
                fillColor: palette.cardSurface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(color: palette.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(color: palette.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(
                    color: palette.primaryYellow,
                    width: 2,
                  ),
                ),
              ),
            ),
            if (matchingPeople.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                'People',
                style: textTheme.titleMedium?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              for (final person in matchingPeople)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PixoraSurfaceCard(
                    onTap: () => _runSearch(
                      person.firstName,
                      personId: person.id,
                    ),
                    child: Row(
                      children: [
                        PixoraAvatar(
                          name: person.label,
                          imagePath: person.representativeThumbnailPath,
                          size: 46,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                person.firstName,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: palette.textPrimary,
                                ),
                              ),
                              Text(
                                '${person.photoCount} photos',
                                style: textTheme.bodySmall?.copyWith(
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 16),
            Text(
              'Suggested searches',
              style: textTheme.titleMedium?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            if (sections.isEmpty && people.isEmpty)
              PixoraSurfaceCard(
                child: Text(
                  'Suggestions appear as you add photos or name people.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              )
            else ...[
              for (final sec in sections.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PixoraSurfaceCard(
                    onTap: () => _runSearch(sec.key, monthYear: sec.key),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                sec.key,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: palette.textPrimary,
                                ),
                              ),
                              Text(
                                '${sec.value.length} memories',
                                style: textTheme.bodySmall?.copyWith(
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: palette.goldAccent,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            if (recent.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Recent',
                style: textTheme.titleMedium?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              for (final item in recent)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PixoraSurfaceCard(
                    onTap: () => _runSearch(item),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            item,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.north_west_rounded,
                          size: 18,
                          color: palette.goldAccent,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
