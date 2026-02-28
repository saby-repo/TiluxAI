import 'dart:typed_data';

enum UploadStatus { idle, uploading, success, error }

class UploadedFile {
  final String name;
  final Uint8List bytes;
  final String? uploadedId;
  final String? uploadedUrl;
  final UploadStatus status;
  final String? error;

  const UploadedFile({
    required this.name,
    required this.bytes,
    this.uploadedId,
    this.uploadedUrl,
    this.status = UploadStatus.idle,
    this.error,
  });

  UploadedFile copyWith({
    String? uploadedId,
    String? uploadedUrl,
    UploadStatus? status,
    String? error,
  }) {
    return UploadedFile(
      name: name,
      bytes: bytes,
      uploadedId: uploadedId ?? this.uploadedId,
      uploadedUrl: uploadedUrl ?? this.uploadedUrl,
      status: status ?? this.status,
      error: error ?? this.error,
    );
  }
}

class NewProjectState {
  final String projectName;
  final UploadedFile? roomPhoto;
  final List<UploadedFile> tiles;
  final String? projectId;
  final bool isCreatingProject;
  final bool isGenerating;
  final String? error;

  const NewProjectState({
    this.projectName = '',
    this.roomPhoto,
    this.tiles = const [],
    this.projectId,
    this.isCreatingProject = false,
    this.isGenerating = false,
    this.error,
  });

  bool get canGenerate =>
      roomPhoto?.status == UploadStatus.success &&
      tiles.any((t) => t.status == UploadStatus.success) &&
      !isGenerating;

  bool get hasRoomPhoto => roomPhoto != null;

  NewProjectState copyWith({
    String? projectName,
    UploadedFile? roomPhoto,
    List<UploadedFile>? tiles,
    String? projectId,
    bool? isCreatingProject,
    bool? isGenerating,
    String? error,
  }) {
    return NewProjectState(
      projectName: projectName ?? this.projectName,
      roomPhoto: roomPhoto ?? this.roomPhoto,
      tiles: tiles ?? this.tiles,
      projectId: projectId ?? this.projectId,
      isCreatingProject: isCreatingProject ?? this.isCreatingProject,
      isGenerating: isGenerating ?? this.isGenerating,
      error: error,
    );
  }
}
