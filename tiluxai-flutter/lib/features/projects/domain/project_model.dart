class ProjectModel {
  final String id;
  final String name;
  final String status;
  final String? roomPhotoUrl;
  final int totalCombinations;
  final int completedCombinations;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<TileModel> tiles;
  final List<CombinationModel> combinations;

  const ProjectModel({
    required this.id,
    required this.name,
    required this.status,
    this.roomPhotoUrl,
    required this.totalCombinations,
    required this.completedCombinations,
    this.errorMessage,
    required this.createdAt,
    required this.updatedAt,
    this.tiles = const [],
    this.combinations = const [],
  });

  factory ProjectModel.fromJson(Map<String, dynamic> json) {
    return ProjectModel(
      id: json['id'] as String,
      name: json['name'] as String,
      status: json['status'] as String,
      roomPhotoUrl: json['room_photo_url'] as String?,
      totalCombinations: (json['total_combinations'] as num?)?.toInt() ?? 0,
      completedCombinations: (json['completed_combinations'] as num?)?.toInt() ?? 0,
      errorMessage: json['error_message'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      tiles: (json['tiles'] as List<dynamic>?)
              ?.map((t) => TileModel.fromJson(t as Map<String, dynamic>))
              .toList() ??
          [],
      combinations: (json['combinations'] as List<dynamic>?)
              ?.map((c) => CombinationModel.fromJson(c as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  bool get isPending => status == 'pending';
  bool get isProcessing => status == 'processing';
  bool get isCompleted => status == 'completed';
  bool get isFailed => status == 'failed';

  double get progress =>
      totalCombinations == 0 ? 0 : completedCombinations / totalCombinations;

  String? get thumbnailUrl =>
      combinations.isNotEmpty ? combinations.first.renderUrl : roomPhotoUrl;
}

class TileModel {
  final String id;
  final String projectId;
  final String? imageUrl;
  final String originalFilename;
  final Map<String, dynamic>? claudeAnalysis;
  final int position;
  final DateTime createdAt;

  const TileModel({
    required this.id,
    required this.projectId,
    this.imageUrl,
    required this.originalFilename,
    this.claudeAnalysis,
    required this.position,
    required this.createdAt,
  });

  factory TileModel.fromJson(Map<String, dynamic> json) {
    return TileModel(
      id: json['id'] as String,
      projectId: json['project_id'] as String,
      imageUrl: json['image_url'] as String?,
      originalFilename: json['original_filename'] as String,
      claudeAnalysis: json['claude_analysis'] as Map<String, dynamic>?,
      position: (json['position'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

class CombinationModel {
  final String id;
  final String projectId;
  final String name;
  final String? description;
  final String? renderUrl;
  final String? floorTileId;
  final List<String>? wallTileIds;
  final int? featureWallTileIndex;
  final Map<String, dynamic>? tilesUsed;
  final String? mood;
  final String? reasoning;
  final bool isFavorite;
  final String status;
  final int position;
  final DateTime createdAt;

  const CombinationModel({
    required this.id,
    required this.projectId,
    required this.name,
    this.description,
    this.renderUrl,
    this.floorTileId,
    this.wallTileIds,
    this.featureWallTileIndex,
    this.tilesUsed,
    this.mood,
    this.reasoning,
    required this.isFavorite,
    required this.status,
    required this.position,
    required this.createdAt,
  });

  factory CombinationModel.fromJson(Map<String, dynamic> json) {
    return CombinationModel(
      id: json['id'] as String,
      projectId: json['project_id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      renderUrl: json['render_url'] as String?,
      floorTileId: json['floor_tile_id'] as String?,
      wallTileIds: (json['wall_tile_ids'] as List<dynamic>?)?.map((e) => e.toString()).toList(),
      featureWallTileIndex: (json['feature_wall_tile_index'] as num?)?.toInt(),
      tilesUsed: json['tiles_used'] as Map<String, dynamic>?,
      mood: json['mood'] as String?,
      reasoning: json['reasoning'] as String?,
      isFavorite: json['is_favorite'] as bool? ?? false,
      status: json['status'] as String,
      position: (json['position'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  bool get isCompleted => status == 'completed';
  bool get isGenerating => status == 'generating';
  bool get isPending => status == 'pending';
  bool get isFailed => status == 'failed';
}
