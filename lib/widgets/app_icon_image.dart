import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:installed_apps/app_info.dart';

/// In-memory singleton cache for installed app icons and display names.
/// Prevents redundant JNI MethodChannel fetching and decoding.
class AppIconCache {
  AppIconCache._();
  static final AppIconCache instance = AppIconCache._();

  final Map<String, Uint8List> _iconCache = {};
  final Map<String, String> _nameCache = {};

  Uint8List? getIcon(String packageName) => _iconCache[packageName];
  String? getName(String packageName) => _nameCache[packageName];

  void put(String packageName, String name, Uint8List? icon) {
    _nameCache[packageName] = name;
    if (icon != null) {
      _iconCache[packageName] = icon;
    }
  }

  void putAll(List<AppInfo> apps) {
    for (final app in apps) {
      _nameCache[app.packageName] = app.name;
      if (app.icon != null) {
        _iconCache[app.packageName] = app.icon!;
      }
    }
  }
}

/// Performant App Icon Widget wrapped with RepaintBoundary and gaplessPlayback
/// to guarantee smooth 60fps scrolling and eliminate raster-cache flicker.
class AppIconImage extends StatelessWidget {
  final dynamic icon;
  final String? packageName;
  final double size;
  final double borderRadius;

  const AppIconImage({
    super.key,
    this.icon,
    this.packageName,
    this.size = 40,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    final Uint8List? cachedBytes = (icon is Uint8List)
        ? (icon as Uint8List)
        : (packageName != null ? AppIconCache.instance.getIcon(packageName!) : null);

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: cachedBytes != null
            ? Image.memory(
                cachedBytes,
                width: size,
                height: size,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                cacheWidth: (size * 2).round(),
                cacheHeight: (size * 2).round(),
              )
            : Icon(
                Icons.android,
                size: size,
                color: Colors.white54,
              ),
      ),
    );
  }
}
