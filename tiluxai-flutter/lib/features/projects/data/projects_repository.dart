import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../domain/project_model.dart';

class ProjectsRepository {
  final Dio _dio = ApiClient().dio;

  Future<List<ProjectModel>> listProjects({int page = 1, int pageSize = 20}) async {
    final response = await _dio.get(
      ApiEndpoints.projects,
      queryParameters: {'page': page, 'page_size': pageSize},
    );
    final data = response.data['data'] as Map<String, dynamic>;
    final items = data['items'] as List<dynamic>;
    return items.map((j) => ProjectModel.fromJson(j as Map<String, dynamic>)).toList();
  }

  Future<ProjectModel> getProject(String projectId) async {
    final response = await _dio.get(ApiEndpoints.project(projectId));
    return ProjectModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<ProjectModel> createProject(String name) async {
    final response = await _dio.post(ApiEndpoints.projects, data: {'name': name});
    return ProjectModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<void> deleteProject(String projectId) async {
    await _dio.delete(ApiEndpoints.project(projectId));
  }

  Future<Map<String, dynamic>> getProjectStatus(String projectId) async {
    final response = await _dio.get(ApiEndpoints.projectStatus(projectId));
    return response.data['data'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> startGeneration(String projectId) async {
    final response = await _dio.post(ApiEndpoints.generate(projectId));
    return response.data['data'] as Map<String, dynamic>;
  }
}
