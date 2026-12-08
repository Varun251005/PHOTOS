import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixora/features/people/domain/entities/person_cluster.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists recent local search queries in [SharedPreferences].
class RecentSearchesController extends AsyncNotifier<List<String>> {
  static const String storageKey = 'pixora_recent_searches_v1';

  @override
  Future<List<String>> build() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(storageKey) ?? const <String>[];
  }

  Future<void> addQuery(String raw) async {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;
    final current = List<String>.from(state.value ?? const <String>[]);
    current.removeWhere((q) => q.toLowerCase() == trimmed.toLowerCase());
    current.insert(0, trimmed);
    if (current.length > 8) {
      current.removeRange(8, current.length);
    }
    state = AsyncData(current);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(storageKey, current);
  }
}

final recentSearchesProvider =
    AsyncNotifierProvider<RecentSearchesController, List<String>>(
  RecentSearchesController.new,
);

@immutable
class SearchFilterParams {
  const SearchFilterParams({
    this.query = '',
    this.personId,
    this.monthYear,
  });

  final String query;
  final String? personId;
  final String? monthYear;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchFilterParams &&
          runtimeType == other.runtimeType &&
          query == other.query &&
          personId == other.personId &&
          monthYear == other.monthYear;

  @override
  int get hashCode => Object.hash(query, personId, monthYear);
}

/// Filters real imported local photos by query, optional person cluster, and month.
final filteredSearchPhotosProvider =
    Provider.family<List<ImportedPhoto>, SearchFilterParams>((ref, params) {
  final allPhotos =
      ref.watch(importedPhotosProvider).value ?? const <ImportedPhoto>[];
  final peopleLib = ref.watch(peopleControllerProvider).value;

  Iterable<ImportedPhoto> pool = allPhotos;

  if (params.personId != null && params.personId!.isNotEmpty) {
    final cluster = peopleLib?.findById(params.personId!);
    if (cluster != null) {
      final allowedIds = cluster.photos.map((p) => p.id).toSet();
      pool = pool.where((p) => allowedIds.contains(p.id));
    } else {
      return const [];
    }
  }

  if (params.monthYear != null && params.monthYear!.isNotEmpty) {
    final target = params.monthYear!.toLowerCase();
    pool = pool.where((p) => _monthYearLabel(p.capturedAt).toLowerCase() == target);
  }

  final q = params.query.trim().toLowerCase();
  if (q.isNotEmpty) {
    final tokens = q.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    final namedPeople = peopleLib?.namedPeople ?? const <PersonCluster>[];

    pool = pool.where((photo) {
      final monthLabel = _monthYearLabel(photo.capturedAt).toLowerCase();
      final sourceLabel = photo.sourceType.name.toLowerCase();
      final nameLabel = photo.displayName.toLowerCase();

      // Include any matching person names linked to this photo
      final matchingPeopleText = namedPeople
          .where((person) => person.photos.any((p) => p.id == photo.id))
          .map((person) => person.label.toLowerCase())
          .join(' ');

      final haystack =
          '$nameLabel $monthLabel $sourceLabel $matchingPeopleText';
      return tokens.every((token) {
        if (token == 'in' || token == 'at' || token == '&') return true;
        return haystack.contains(token);
      });
    });
  }

  final list = pool.toList()
    ..sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
  return list;
});

String _monthYearLabel(DateTime dt) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${months[(dt.month - 1).clamp(0, 11)]} ${dt.year}';
}
