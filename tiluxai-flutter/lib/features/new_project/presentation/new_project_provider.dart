import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../data/upload_repository.dart';
import '../domain/upload_state.dart';
import '../../projects/data/projects_repository.dart';

final uploadRepositoryProvider = Provider<UploadRepository>((ref) => UploadRepository());
final _projectsRepoProvider = Provider<ProjectsRepository>((ref) => ProjectsRepository());

class NewProjectNotifier extends StateNotifier<NewProjectState> {
  final UploadRepository _uploadRepo;
  final ProjectsRepository _projectsRepo;

  NewProjectNotifier(this._uploadRepo, this._projectsRepo)
      : super(NewProjectState(
          projectName: 'Project ${DateFormat('MMM d').format(DateTime.now())}',
        ));

  void setProjectName(String name) => state = state.copyWith(projectName: name);

  Future<void> setRoomPhoto(String filename, Uint8List bytes) async {
    // Ensure project exists
    await _ensureProject();

    state = state.copyWith(
      roomPhoto: UploadedFile(name: filename, bytes: bytes, status: UploadStatus.uploading),
    );

    try {
      final url = await _uploadRepo.uploadRoomPhoto(
        projectId: state.projectId!,
        filename: filename,
        bytes: bytes,
      );
      state = state.copyWith(
        roomPhoto: UploadedFile(
          name: filename,
          bytes: bytes,
          uploadedUrl: url,
          status: UploadStatus.success,
        ),
      );
    } catch (e) {
      state = state.copyWith(
        roomPhoto: UploadedFile(
          name: filename,
          bytes: bytes,
          status: UploadStatus.error,
          error: e.toString(),
        ),
      );
    }
  }

  Future<void> addTiles(List<({String name, Uint8List bytes})> files) async {
    if (files.isEmpty) return;
    await _ensureProject();

    // Add pending placeholders
    final pending = files
        .map((f) => UploadedFile(name: f.name, bytes: f.bytes, status: UploadStatus.uploading))
        .toList();
    state = state.copyWith(tiles: [...state.tiles, ...pending]);

    try {
      final uploaded = await _uploadRepo.uploadTiles(
        projectId: state.projectId!,
        files: files,
      );

      final updatedTiles = List<UploadedFile>.from(state.tiles);
      for (var i = 0; i < uploaded.length && i < files.length; i++) {
        final idx = updatedTiles.length - files.length + i;
        updatedTiles[idx] = UploadedFile(
          name: files[i].name,
          bytes: files[i].bytes,
          uploadedId: uploaded[i].id,
          uploadedUrl: uploaded[i].imageUrl,
          status: UploadStatus.success,
        );
      }
      state = state.copyWith(tiles: updatedTiles);
    } catch (e) {
      final updatedTiles = List<UploadedFile>.from(state.tiles);
      for (var i = state.tiles.length - files.length; i < state.tiles.length; i++) {
        updatedTiles[i] = updatedTiles[i].copyWith(status: UploadStatus.error, error: e.toString());
      }
      state = state.copyWith(tiles: updatedTiles, error: e.toString());
    }
  }

  Future<void> removeTile(int index) async {
    final tile = state.tiles[index];
    if (tile.uploadedId != null && state.projectId != null) {
      try {
        await _uploadRepo.deleteTile(projectId: state.projectId!, tileId: tile.uploadedId!);
      } catch (_) {}
    }
    final updatedTiles = List<UploadedFile>.from(state.tiles)..removeAt(index);
    state = state.copyWith(tiles: updatedTiles);
  }

  Future<String?> startGeneration() async {
    if (!state.canGenerate) return null;
    state = state.copyWith(isGenerating: true, error: null);
    try {
      await _projectsRepo.startGeneration(state.projectId!);
      return state.projectId;
    } catch (e) {
      state = state.copyWith(isGenerating: false, error: e.toString());
      return null;
    }
  }

  Future<void> _ensureProject() async {
    if (state.projectId != null) return;
    state = state.copyWith(isCreatingProject: true);
    final project = await _projectsRepo.createProject(state.projectName);
    state = state.copyWith(projectId: project.id, isCreatingProject: false);
  }
}

final newProjectProvider = StateNotifierProvider.autoDispose<NewProjectNotifier, NewProjectState>((ref) {
  return NewProjectNotifier(
    ref.watch(uploadRepositoryProvider),
    ref.watch(_projectsRepoProvider),
  );
});
