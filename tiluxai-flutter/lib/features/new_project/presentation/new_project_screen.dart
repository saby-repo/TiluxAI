import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/router/app_router.dart';
import '../../../shared/widgets/premium_button.dart';
import '../../../shared/widgets/tiluxai_app_bar.dart';
import '../../../shared/widgets/error_snackbar.dart';
import '../domain/upload_state.dart';
import 'new_project_provider.dart';
import 'widgets/room_photo_upload_card.dart';
import 'widgets/tile_upload_grid.dart';

class NewProjectScreen extends ConsumerStatefulWidget {
  const NewProjectScreen({super.key});

  @override
  ConsumerState<NewProjectScreen> createState() => _NewProjectScreenState();
}

class _NewProjectScreenState extends ConsumerState<NewProjectScreen> {
  final _nameController = TextEditingController();
  bool _nameEdited = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _nameController.text = ref.read(newProjectProvider).projectName;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _onGenerate() async {
    final notifier = ref.read(newProjectProvider.notifier);
    final projectId = await notifier.startGeneration();
    if (projectId != null && mounted) {
      context.pushReplacement(AppRoutes.processing(projectId));
    } else if (mounted) {
      final error = ref.read(newProjectProvider).error;
      if (error != null) showErrorSnackBar(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(newProjectProvider);
    final notifier = ref.read(newProjectProvider.notifier);

    return PopScope(
      canPop: !state.isGenerating,
      child: Scaffold(
        appBar: TiluxAIAppBar(title: 'New Project'),
        body: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.pagePadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Project name
                  TextField(
                    controller: _nameController,
                    style: AppTypography.bodyLarge,
                    decoration: const InputDecoration(labelText: 'Project Name'),
                    onChanged: (v) {
                      if (!_nameEdited) setState(() => _nameEdited = true);
                      notifier.setProjectName(v);
                    },
                  ),
                  const SizedBox(height: 28),

                  // Room photo
                  Text('Your Space', style: AppTypography.headingSmall),
                  const SizedBox(height: 4),
                  Text('Upload a photo of the bare room', style: AppTypography.bodySmall),
                  const SizedBox(height: 12),
                  RoomPhotoUploadCard(
                    uploadedFile: state.roomPhoto,
                    onImageSelected: (filename, bytes) => notifier.setRoomPhoto(filename, bytes),
                  ),
                  const SizedBox(height: 28),

                  // Tiles
                  TileUploadGrid(
                    tiles: state.tiles,
                    onTilesAdded: (files) => notifier.addTiles(files),
                    onTileRemoved: (i) => notifier.removeTile(i),
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),

            // Sticky bottom bar
            Align(
              alignment: Alignment.bottomCenter,
              child: _BottomBar(state: state, onGenerate: _onGenerate),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final NewProjectState state;
  final VoidCallback onGenerate;

  const _BottomBar({required this.state, required this.onGenerate});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: AppColors.primary,
        border: Border(top: BorderSide(color: AppColors.divider, width: 0.5)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!state.hasRoomPhoto || state.tiles.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  !state.hasRoomPhoto
                      ? 'Add a room photo to continue'
                      : 'Add at least one tile image',
                  style: AppTypography.caption.copyWith(color: AppColors.onSurface),
                  textAlign: TextAlign.center,
                ),
              ),
            PremiumButton(
              label: 'Generate Visualizations',
              icon: Icons.auto_awesome,
              onPressed: state.canGenerate ? onGenerate : null,
              isLoading: state.isGenerating || state.isCreatingProject,
              width: double.infinity,
            ),
          ],
        ),
      ),
    );
  }
}
