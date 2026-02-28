abstract final class ApiEndpoints {
  static const String _v1 = '/api/v1';

  // Projects
  static const String projects = '$_v1/projects';
  static String project(String id) => '$_v1/projects/$id';
  static String projectStatus(String id) => '$_v1/projects/$id/status';
  static String roomPhoto(String projectId) => '$_v1/projects/$projectId/room-photo';
  static String tiles(String projectId) => '$_v1/projects/$projectId/tiles';
  static String tile(String projectId, String tileId) => '$_v1/projects/$projectId/tiles/$tileId';
  static String generate(String projectId) => '$_v1/projects/$projectId/generate';
  static String generateMore(String projectId) => '$_v1/projects/$projectId/generate-more';
  static String projectCombinations(String projectId) => '$_v1/projects/$projectId/combinations';

  // Combinations
  static String combination(String id) => '$_v1/combinations/$id';
  static String toggleFavorite(String id) => '$_v1/combinations/$id/favorite';

  // WebSocket
  static String projectProgressWs(String projectId) => '/ws/projects/$projectId/progress';
}
