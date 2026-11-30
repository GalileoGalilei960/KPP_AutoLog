import 'dart:io';

import 'package:flutter/material.dart';

/// Універсальний віджет для відображення зображень із мережі (HTTPS),
/// локальної файлової системи або вбудованих assets.
class UniversalImage extends StatelessWidget {
  final String? source;
  final BoxFit fit;
  final Widget Function(BuildContext context)? fallbackBuilder;

  const UniversalImage({
    super.key,
    required this.source,
    this.fit = BoxFit.cover,
    this.fallbackBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final src = source?.trim();
    if (src == null || src.isEmpty) {
      return _buildFallback(context);
    }

    if (src.startsWith('http://') || src.startsWith('https://')) {
      return Image.network(
        src,
        fit: fit,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => _buildFallback(context),
      );
    }

    if (src.startsWith('/') || src.startsWith('file://')) {
      final path = src.startsWith('file://') ? src.substring(7) : src;
      final file = File(path);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: fit,
          errorBuilder: (context, error, stackTrace) => _buildFallback(context),
        );
      }
      return _buildFallback(context);
    }

    return Image.asset(
      src,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => _buildFallback(context),
    );
  }

  Widget _buildFallback(BuildContext context) {
    if (fallbackBuilder != null) {
      return fallbackBuilder!(context);
    }
    return const Center(
      child: Icon(Icons.directions_car, size: 54, color: Colors.black26),
    );
  }
}
