import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../models/unit_model.dart';

/// Menampilkan foto asli studio perangkat (anti-crop `BoxFit.contain`) pada latar pure putih.
/// Mendukung URL gambar dari Supabase Storage (`tera-unit-images`) dengan fallback
/// otomatis ke foto studio lokal `assets/images/units/`.
class UnitStudioArtwork extends StatelessWidget {
  final UnitModel unit;
  final double size;

  const UnitStudioArtwork({
    super.key,
    required this.unit,
    this.size = 76,
  });

  @override
  Widget build(BuildContext context) {
    final assetWidget = Image.asset(
      unit.imageAsset,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => Icon(
        _fallbackIcon(unit.category),
        size: size * 0.52,
        color: AppColors.primaryBlue,
      ),
    );

    final remoteUrl = unit.imageUrl;
    final hasRemote = remoteUrl != null &&
        (remoteUrl.startsWith('http://') || remoteUrl.startsWith('https://'));

    return SizedBox(
      width: size * 1.25,
      height: size,
      child: hasRemote
          ? Image.network(
              remoteUrl,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => assetWidget,
            )
          : assetWidget,
    );
  }

  IconData _fallbackIcon(UnitCategory category) {
    switch (category) {
      case UnitCategory.handyTalky:
        return Icons.settings_input_antenna_rounded;
      case UnitCategory.radioRig:
        return Icons.radio_rounded;
      case UnitCategory.repeater:
        return Icons.router_rounded;
      case UnitCategory.antena:
        return Icons.cell_tower_rounded;
    }
  }
}
