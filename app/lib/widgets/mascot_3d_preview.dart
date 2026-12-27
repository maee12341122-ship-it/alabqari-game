import 'package:material_ui/material_ui.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

/// Interactive bundled GLB preview for the Ocean Adventure character models.
/// The PNG poster remains visible while the model is decoded by model-viewer.
class Mascot3DPreview extends StatelessWidget {
  const Mascot3DPreview({
    required this.modelAsset,
    required this.alt,
    this.posterAsset,
    this.backgroundColor = const Color(0xFFF3F9F8),
    super.key,
  });

  final String modelAsset;
  final String alt;
  final String? posterAsset;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: ModelViewer(
        src: modelAsset,
        alt: alt,
        poster: posterAsset,
        backgroundColor: backgroundColor,
        ar: false,
        autoRotate: true,
        autoRotateDelay: 700,
        rotationPerSecond: '18deg',
        cameraControls: true,
        disableZoom: false,
        cameraOrbit: '0deg 72deg auto',
        cameraTarget: 'auto auto auto',
        shadowIntensity: 0.8,
        shadowSoftness: 0.9,
        exposure: 1.05,
        debugLogging: false,
      ),
    );
  }
}
