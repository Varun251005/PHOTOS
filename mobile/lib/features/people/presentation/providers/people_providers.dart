import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixora/features/people/data/repositories/drift_people_repository.dart';
import 'package:pixora/features/people/domain/entities/person_cluster.dart';
import 'package:pixora/features/people/domain/repositories/people_repository.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';

final peopleRepositoryProvider = Provider<PeopleRepository>((ref) {
  return DriftPeopleRepository(database: ref.watch(appDatabaseProvider));
});

/// Manages local SQLite People & face clusters.
class PeopleController extends AsyncNotifier<PeopleLibraryState> {
  @override
  Future<PeopleLibraryState> build() {
    ref.watch(importedPhotosProvider);
    return ref.watch(peopleRepositoryProvider).loadPeopleLibrary();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(peopleRepositoryProvider).loadPeopleLibrary(),
    );
  }

  Future<void> renamePerson({
    required String personId,
    required String newName,
  }) async {
    await ref.read(peopleRepositoryProvider).renamePerson(
          personId: personId,
          newName: newName,
        );
    await refresh();
  }

  Future<void> mergePeople({
    required String targetPersonId,
    required List<String> sourcePersonIds,
  }) async {
    await ref.read(peopleRepositoryProvider).mergePeople(
          targetPersonId: targetPersonId,
          sourcePersonIds: sourcePersonIds,
        );
    await refresh();
  }

  Future<String> splitPersonPhotos({
    required String sourcePersonId,
    required Set<String> photoIdsToMove,
  }) async {
    final newId = await ref.read(peopleRepositoryProvider).splitPersonPhotos(
          sourcePersonId: sourcePersonId,
          photoIdsToMove: photoIdsToMove,
        );
    await refresh();
    return newId;
  }

  Future<String> assignPersonToPhoto({
    required String photoId,
    String? targetPersonId,
    String? newPersonName,
    String? currentPersonId,
  }) async {
    final id = await ref.read(peopleRepositoryProvider).assignPersonToPhoto(
          photoId: photoId,
          targetPersonId: targetPersonId,
          newPersonName: newPersonName,
          currentPersonId: currentPersonId,
        );
    await refresh();
    return id;
  }

  Future<void> dismissFaceGroup({String? personId, String? photoId}) async {
    await ref.read(peopleRepositoryProvider).dismissFaceGroup(
          personId: personId,
          photoId: photoId,
        );
    await refresh();
  }

  Future<void> resetAllFaceData() async {
    await ref.read(peopleRepositoryProvider).resetAllFaceData();
    await refresh();
  }
}

final peopleControllerProvider =
    AsyncNotifierProvider<PeopleController, PeopleLibraryState>(
  PeopleController.new,
);

/// People assigned to an individual photo (`20 · Photo details`).
final photoPeopleProvider = FutureProvider.family<List<PersonCluster>, String>(
  (ref, photoId) {
    ref.watch(peopleControllerProvider);
    return ref.read(peopleRepositoryProvider).getPeopleForPhoto(photoId);
  },
);
