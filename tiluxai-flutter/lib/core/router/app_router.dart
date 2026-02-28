import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/projects/presentation/projects_screen.dart';
import '../../features/new_project/presentation/new_project_screen.dart';
import '../../features/processing/presentation/processing_screen.dart';
import '../../features/gallery/presentation/gallery_screen.dart';
import '../../features/combination_detail/presentation/combination_detail_screen.dart';

abstract final class AppRoutes {
  static const String home = '/';
  static const String newProject = '/new-project';
  static String processing(String projectId) => '/processing/$projectId';
  static String gallery(String projectId) => '/projects/$projectId/gallery';
  static String combinationDetail(String projectId, String combinationId) =>
      '/projects/$projectId/combinations/$combinationId';
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  debugLogDiagnostics: false,
  routes: [
    GoRoute(
      path: AppRoutes.home,
      name: 'home',
      builder: (context, state) => const ProjectsScreen(),
    ),
    GoRoute(
      path: AppRoutes.newProject,
      name: 'new-project',
      builder: (context, state) => const NewProjectScreen(),
    ),
    GoRoute(
      path: '/processing/:projectId',
      name: 'processing',
      builder: (context, state) => ProcessingScreen(
        projectId: state.pathParameters['projectId']!,
      ),
    ),
    GoRoute(
      path: '/projects/:projectId/gallery',
      name: 'gallery',
      builder: (context, state) => GalleryScreen(
        projectId: state.pathParameters['projectId']!,
      ),
    ),
    GoRoute(
      path: '/projects/:projectId/combinations/:combinationId',
      name: 'combination-detail',
      builder: (context, state) => CombinationDetailScreen(
        projectId: state.pathParameters['projectId']!,
        combinationId: state.pathParameters['combinationId']!,
        initialIndex: int.tryParse(state.uri.queryParameters['index'] ?? '') ?? 0,
      ),
    ),
  ],
);
