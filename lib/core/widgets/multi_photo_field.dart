import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Up to [max] photos for a post: existing ones (already uploaded) and newly
/// picked ones, each removable, plus an "Add" tile while there is room.
class MultiPhotoField extends StatelessWidget {
  const MultiPhotoField({
    super.key,
    required this.existingUrls,
    required this.pickedPaths,
    required this.onAdd,
    required this.onRemoveExisting,
    required this.onRemovePicked,
    this.max = 4,
  });

  final List<String> existingUrls;
  final List<String> pickedPaths;
  final VoidCallback onAdd;
  final void Function(int index) onRemoveExisting;
  final void Function(int index) onRemovePicked;
  final int max;

  int get _count => existingUrls.length + pickedPaths.length;

  @override
  Widget build(BuildContext context) {
    final tiles = <Widget>[
      for (var i = 0; i < existingUrls.length; i++)
        _Tile(
          cover: i == 0,
          onRemove: () => onRemoveExisting(i),
          child: CachedNetworkImage(
            imageUrl: existingUrls[i],
            fit: BoxFit.cover,
            errorWidget: (context, url, error) => const SizedBox.shrink(),
          ),
        ),
      for (var i = 0; i < pickedPaths.length; i++)
        _Tile(
          cover: existingUrls.isEmpty && i == 0,
          onRemove: () => onRemovePicked(i),
          child: Image.file(File(pickedPaths[i]), fit: BoxFit.cover),
        ),
      if (_count < max) _AddTile(onTap: onAdd, isFirst: _count == 0),
    ];

    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: tiles.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) => tiles[i],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.child,
    required this.onRemove,
    required this.cover,
  });

  final Widget child;
  final VoidCallback onRemove;
  final bool cover;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 104,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (cover)
            Positioned(
              left: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.ink.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Cover',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColors.ink.withValues(alpha: 0.65),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap, required this.isFirst});

  final VoidCallback onTap;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: isFirst ? 220 : 104,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_a_photo_outlined,
              color: AppColors.textSecondary,
              size: 26,
            ),
            const SizedBox(height: 6),
            Text(
              isFirst ? 'Add photos (up to 4, optional)' : 'Add',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
