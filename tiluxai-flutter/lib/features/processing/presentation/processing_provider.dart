import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../core/constants/app_constants.dart';
import '../../projects/domain/project_model.dart';
import '../../projects/data/projects_repository.dart';

enum ProcessingStage {
  analyzingGeometry,
  segmentingSurfaces,
  analyzingTiles,
  generatingCombinations,
  completed,
  failed,
}

class ProcessingState {
  final ProcessingStage stage;
  final String stageMessage;
  final int currentCombination;
  final int totalCombinations;
  final List<CombinationModel> readyCombinations;
  final String? error;
  final bool isConnected;

  const ProcessingState({
    this.stage = ProcessingStage.analyzingGeometry,
    this.stageMessage = 'Starting...',
    this.currentCombination = 0,
    this.totalCombinations = 8,
    this.readyCombinations = const [],
    this.error,
    this.isConnected = false,
  });

  ProcessingState copyWith({
    ProcessingStage? stage,
    String? stageMessage,
    int? currentCombination,
    int? totalCombinations,
    List<CombinationModel>? readyCombinations,
    String? error,
    bool? isConnected,
  }) {
    return ProcessingState(
      stage: stage ?? this.stage,
      stageMessage: stageMessage ?? this.stageMessage,
      currentCombination: currentCombination ?? this.currentCombination,
      totalCombinations: totalCombinations ?? this.totalCombinations,
      readyCombinations: readyCombinations ?? this.readyCombinations,
      error: error,
      isConnected: isConnected ?? this.isConnected,
    );
  }

  double get progress =>
      totalCombinations == 0 ? 0 : currentCombination / totalCombinations;
}

class ProcessingNotifier extends StateNotifier<ProcessingState> {
  final String projectId;
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  int _retryCount = 0;
  Timer? _pingTimer;

  ProcessingNotifier(this.projectId) : super(const ProcessingState()) {
    _connect();
  }

  void _connect() {
    final wsUrl = '${AppConstants.wsBaseUrl}${AppConstants.apiBaseUrl.replaceFirst(RegExp(r'^https?://'), '')}'
        .replaceFirst(RegExp(r'^http'), 'ws');
    final uri = Uri.parse('${AppConstants.wsBaseUrl}/ws/projects/$projectId/progress');

    try {
      _channel = WebSocketChannel.connect(uri);
      state = state.copyWith(isConnected: true);

      _subscription = _channel!.stream.listen(
        _onMessage,
        onError: _onError,
        onDone: _onDone,
      );

      _pingTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        _channel?.sink.add('ping');
      });
    } catch (e) {
      _onError(e);
    }
  }

  void _onMessage(dynamic data) {
    if (data is! String) return;
    final event = jsonDecode(data) as Map<String, dynamic>;
    final type = event['type'] as String?;

    switch (type) {
      case 'stage':
        final message = event['message'] as String? ?? '';
        ProcessingStage stage = ProcessingStage.analyzingGeometry;
        if (message.contains('Segmenting')) stage = ProcessingStage.segmentingSurfaces;
        if (message.contains('analyzing')) stage = ProcessingStage.analyzingTiles;
        if (message.contains('Generating') || message.contains('combination')) {
          stage = ProcessingStage.generatingCombinations;
        }
        state = state.copyWith(stage: stage, stageMessage: message);

      case 'combination_progress':
        state = state.copyWith(
          stage: ProcessingStage.generatingCombinations,
          currentCombination: (event['current'] as num?)?.toInt() ?? state.currentCombination,
          totalCombinations: (event['total'] as num?)?.toInt() ?? state.totalCombinations,
          stageMessage: 'Generating ${event['combination_name'] as String? ?? ''}...',
        );

      case 'combination_ready':
        final combination = CombinationModel(
          id: event['combination_id'] as String,
          projectId: projectId,
          name: '',
          isFavorite: false,
          status: 'completed',
          position: state.readyCombinations.length,
          renderUrl: event['render_url'] as String?,
          createdAt: DateTime.now(),
        );
        state = state.copyWith(
          readyCombinations: [...state.readyCombinations, combination],
        );

      case 'completed':
        state = state.copyWith(
          stage: ProcessingStage.completed,
          stageMessage: 'All renders complete!',
          currentCombination: state.totalCombinations,
        );

      case 'error':
        state = state.copyWith(
          stage: ProcessingStage.failed,
          error: event['message'] as String?,
        );
    }
  }

  void _onError(Object error) {
    if (_retryCount < AppConstants.wsMaxRetries) {
      _retryCount++;
      Future.delayed(Duration(milliseconds: AppConstants.wsReconnectDelayMs * _retryCount), _connect);
    } else {
      state = state.copyWith(isConnected: false);
    }
  }

  void _onDone() {
    if (state.stage != ProcessingStage.completed && state.stage != ProcessingStage.failed) {
      _onError(Exception('WebSocket closed unexpectedly'));
    }
  }

  @override
  void dispose() {
    _pingTimer?.cancel();
    _subscription?.cancel();
    _channel?.sink.close();
    super.dispose();
  }
}

final processingProvider = StateNotifierProvider.autoDispose
    .family<ProcessingNotifier, ProcessingState, String>((ref, projectId) {
  return ProcessingNotifier(projectId);
});
