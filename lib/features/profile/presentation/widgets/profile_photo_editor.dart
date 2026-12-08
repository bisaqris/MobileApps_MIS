import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class ProfilePhotoEditor extends StatelessWidget {
  const ProfilePhotoEditor({
    super.key,
    required this.photo,
    required this.initials,
    required this.onEdit,
    this.size = 144,
    this.busy = false,
  });

  final Uint8List? photo;
  final String initials;
  final VoidCallback onEdit;
  final double size;

  final bool busy;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Semantics(
              label: 'Foto profil',
              image: true,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary50,
                  border: Border.all(color: AppColors.stroke),
                  image: photo == null
                      ? null
                      : DecorationImage(image: MemoryImage(photo!), fit: BoxFit.cover),
                ),
                child: photo == null
                    ? Center(
                        child: Text(
                          initials,
                          style: TextStyle(
                            fontSize: size * 0.3,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      )
                    : null,
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: IconButton.filled(
              tooltip: 'Ubah foto profil',
              onPressed: busy ? null : onEdit,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                disabledBackgroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.white, width: 3),
                fixedSize: const Size(40, 40),
              ),
              icon: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white),
                    )
                  : const Icon(Icons.edit, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}
