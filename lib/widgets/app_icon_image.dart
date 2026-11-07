import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:installed_apps/app_info.dart';
import '../services/blocker_service.dart';

/// In-memory singleton cache for installed app icons and human-readable display names.
/// Prevents redundant JNI MethodChannel fetching, eliminates raw package segment fallbacks,
/// and guarantees smooth 60fps scrolling.
class AppIconCache {
  AppIconCache._();
  static final AppIconCache instance = AppIconCache._();

  final Map<String, Uint8List> _iconCache = {};
  final Map<String, String> _nameCache = {};

  static const Map<String, String> _knownAppNames = {
    'com.instagram.android': 'Instagram',
    'com.zhiliaoapp.musically': 'TikTok',
    'com.ss.android.ugc.trill': 'TikTok',
    'com.zhiliaoapp.musically.go': 'TikTok Lite',
    'com.google.android.youtube': 'YouTube',
    'com.whatsapp': 'WhatsApp',
    'com.whatsapp.w4b': 'WhatsApp Business',
    'com.facebook.katana': 'Facebook',
    'com.facebook.lite': 'Facebook Lite',
    'com.facebook.orca': 'Messenger',
    'com.snapchat.android': 'Snapchat',
    'org.telegram.messenger': 'Telegram',
    'com.twitter.android': 'X',
    'com.x.android': 'X',
    'jp.konami.pesam': 'eFootball',
    'com.dts.freefireth': 'Free Fire',
    'com.dts.freefiremax': 'Free Fire MAX',
    'com.tencent.ig': 'PUBG Mobile',
    'com.android.chrome': 'Chrome',
    'com.google.android.apps.messaging': 'Messages',
    'com.google.android.dialer': 'Phone',
    'com.example.casood': 'Xakame',
    'com.android.settings': 'Settings',
  };

  bool hasRealName(String packageName) =>
      _nameCache.containsKey(packageName) &&
      _nameCache[packageName]!.trim().isNotEmpty;

  Uint8List? getIcon(String packageName) => _iconCache[packageName];

  String getName(String packageName) {
    final cached = _nameCache[packageName];
    if (cached != null && cached.trim().isNotEmpty) {
      return cached;
    }
    final known = _knownAppNames[packageName.toLowerCase()];
    if (known != null) {
      return known;
    }
    return cleanPackageDisplayName(packageName);
  }

  static String cleanPackageDisplayName(String packageName) {
    final known = _knownAppNames[packageName.toLowerCase()];
    if (known != null) return known;

    final parts = packageName.split('.');
    if (parts.length >= 2) {
      if (parts[0] == 'com' ||
          parts[0] == 'org' ||
          parts[0] == 'net' ||
          parts[0] == 'jp' ||
          parts[0] == 'io') {
        final main = parts[1].toLowerCase();
        if (main != 'android' && main != 'google' && main.isNotEmpty) {
          return parts[1][0].toUpperCase() + parts[1].substring(1);
        }
        if (parts.length >= 3 && parts[2].isNotEmpty) {
          return parts[2][0].toUpperCase() + parts[2].substring(1);
        }
      }
    }
    final last = parts.last;
    if (last.isEmpty || last.toLowerCase() == 'android') return 'Barnaamij';
    return last[0].toUpperCase() + last.substring(1);
  }

  void put(String packageName, String name, Uint8List? icon) {
    if (name.trim().isNotEmpty) {
      _nameCache[packageName] = name;
    }
    if (icon != null) {
      _iconCache[packageName] = icon;
    }
  }

  void putAll(List<AppInfo> apps) {
    for (final app in apps) {
      if (app.name.trim().isNotEmpty) {
        _nameCache[app.packageName] = app.name;
      }
      if (app.icon != null) {
        _iconCache[app.packageName] = app.icon!;
      }
    }
  }

  void putNames(Map<String, String> names) {
    names.forEach((k, v) {
      if (v.trim().isNotEmpty) {
        _nameCache[k] = v;
      }
    });
  }
}

/// Performant App Icon Widget wrapped with RepaintBoundary and gaplessPlayback
/// to guarantee smooth 60fps scrolling and eliminate raster-cache flicker.
class AppIconImage extends StatefulWidget {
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
  State<AppIconImage> createState() => _AppIconImageState();
}

class _AppIconImageState extends State<AppIconImage> {
  Uint8List? _bytes;
  bool _fetching = false;

  @override
  void initState() {
    super.initState();
    _resolveIcon();
  }

  @override
  void didUpdateWidget(AppIconImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.icon != oldWidget.icon ||
        widget.packageName != oldWidget.packageName) {
      _resolveIcon();
    }
  }

  void _resolveIcon() {
    if (widget.icon is Uint8List) {
      _bytes = widget.icon as Uint8List;
      return;
    }
    final pkg = widget.packageName;
    if (pkg != null) {
      final cached = AppIconCache.instance.getIcon(pkg);
      if (cached != null) {
        _bytes = cached;
        return;
      }
      if (!_fetching) {
        _fetching = true;
        BlockerService.getAppsMetadata([pkg])
            .then((meta) {
              if (mounted) {
                final iconBytes = meta[pkg]?['icon'] as Uint8List?;
                if (iconBytes != null) {
                  AppIconCache.instance.put(
                    pkg,
                    meta[pkg]?['name'] as String? ?? '',
                    iconBytes,
                  );
                  setState(() {
                    _bytes = iconBytes;
                  });
                }
              }
            })
            .catchError((_) {})
            .whenComplete(() {
              _fetching = false;
            });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cachedBytes =
        _bytes ??
        (widget.icon is Uint8List
            ? (widget.icon as Uint8List)
            : (widget.packageName != null
                  ? AppIconCache.instance.getIcon(widget.packageName!)
                  : null));

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: cachedBytes != null
            ? Image.memory(
                cachedBytes,
                width: widget.size,
                height: widget.size,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                cacheWidth: (widget.size * 2).round(),
                cacheHeight: (widget.size * 2).round(),
              )
            : Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                ),
                child: Icon(
                  Icons.apps_rounded,
                  size: widget.size * 0.6,
                  color: Colors.white38,
                ),
              ),
      ),
    );
  }
}
