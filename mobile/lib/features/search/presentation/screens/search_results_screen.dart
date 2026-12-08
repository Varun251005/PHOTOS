import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/core/utils/date_formatter.dart';
import 'package:pixora/features/gallery/presentation/providers/gallery_providers.dart';
import 'package:pixora/features/gallery/presentation/screens/album_photo_viewer_screen.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/features/search/presentation/providers/search_providers.dart';
import 'package:pixora/shared/widgets/pixora_bottom_nav_shell.dart';
import 'package:pixora/shared/widgets/pixora_local_image.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 26 · Search results grid ("Found your memories").
class SearchResultsScreen extends ConsumerStatefulWidget {
  const SearchResultsScreen({
    super.key,
    this.initialQuery = '',
    this.personId,
    this.monthYear,
  });

  final String initialQuery;
  final String? personId;
  final String? monthYear;

  @override
  ConsumerState<SearchResultsScreen> createState() =>
      _SearchResultsScreenState();
}

class _SearchResultsScreenState extends ConsumerState<SearchResultsScreen> {
  late String _query;
  String? _personId;
  String? _monthYear;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
    _personId = widget.personId;
    _monthYear = widget.monthYear;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final library = ref.watch(peopleControllerProvider).value;
    final personName =
        _personId != null ? library?.findById(_personId!)?.firstName : null;

    final results = ref.watch(
      filteredSearchPhotosProvider(
        SearchFilterParams(
          query: _query,
          personId: _personId,
          monthYear: _monthYear,
        ),
      ),
    );
    final favoriteIds = ref.watch(favoritePhotoIdsProvider).value ?? const {};

    final dateSummary = results.isNotEmpty
        ? ' · ${DateFormatter.formatReadableDate(results.first.capturedAt)}'
        : '';

    return PixoraBottomNavScaffold(
      activeTab: PixoraNavTab.search,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PixoraTopBar(title: 'Found your memories'),
            const SizedBox(height: 14),
            InkWell(
              onTap: () => context.push(
                '/search/suggestions',
                extra: _query,
              ),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: palette.cardSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: palette.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.search_rounded,
                      color: palette.textSecondary,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _query.isEmpty ? 'All local photos' : _query,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyLarge?.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (personName != null)
                  PixoraPill(
                    label: '$personName ×',
                    selected: true,
                    onTap: () => setState(() => _personId = null),
                  ),
                if (_monthYear != null && _monthYear!.isNotEmpty)
                  PixoraPill(
                    label: '$_monthYear ×',
                    selected: false,
                    onTap: () => setState(() => _monthYear = null),
                  ),
                if (_query.isNotEmpty)
                  PixoraPill(
                    label: '"$_query" ×',
                    selected: personName == null,
                    onTap: () => setState(() => _query = ''),
                  ),
                PixoraPill(
                  label: '+ Filter',
                  selected: false,
                  onTap: () => context.push('/search/suggestions'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${results.length} ${results.length == 1 ? 'photo' : 'photos'}$dateSummary',
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            if (results.isEmpty)
              PixoraCalloutBanner(
                title: 'No matching memories yet',
                subtitle:
                    'Try clearing a filter or searching by photo title or month.',
                child: TextButton(
                  onPressed: () => setState(() {
                    _query = '';
                    _personId = null;
                    _monthYear = null;
                  }),
                  child: Text(
                    'Show all photos',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: palette.goldAccent,
                    ),
                  ),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: results.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemBuilder: (context, index) {
                  final photo = results[index];
                  return InkWell(
                    onTap: () => context.push(
                      '/viewer',
                      extra: AlbumPhotoViewerArgs(
                        photos: results,
                        initialIndex: index,
                        source: PhotoViewerSource.search,
                        albumTitle: _query.trim().isNotEmpty
                            ? _query.trim()
                            : 'Search results',
                        searchParams: SearchFilterParams(
                          query: _query,
                          personId: _personId,
                          monthYear: _monthYear,
                        ),
                      ),
                    ),
                    borderRadius: BorderRadius.circular(14),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        PixoraPhotoThumbnail(
                          path: photo.thumbnailPath,
                          label: photo.displayName,
                          borderRadius: 14,
                        ),
                        if (favoriteIds.contains(photo.id))
                          const Positioned(
                            top: 6,
                            right: 6,
                            child: Icon(
                              Icons.favorite_rounded,
                              size: 16,
                              color: AppColors.primaryYellow,
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
