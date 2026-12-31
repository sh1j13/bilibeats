import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design_system/tokens.dart';
import '../widgets/artwork_image.dart';

/// Loads downscaled raw RGBA pixel bytes (`width * height * 4`) for a normalized
/// cover artwork URL, returning `null` if decoding fails or produces no image.
typedef CoverRgbaLoader = Future<Uint8List?> Function(String normalizedUrl);

/// Shared provider exposing a single bounded-cache [CoverPaletteExtractor].
final coverPaletteExtractorProvider = Provider<CoverPaletteExtractor>((ref) {
  return CoverPaletteExtractor();
});

/// Extracts a legible, dark-ambient 4-color palette from cover artwork for
/// [FluidGlowBackground], with URL normalization, bounded LRU caching,
/// in-flight request deduplication, and deterministic theme-token fallback.
class CoverPaletteExtractor {
  CoverPaletteExtractor({
    this.maxCacheEntries = 64,
    this.sampleSize = 24,
    this._rgbaLoader,
  }) : assert(maxCacheEntries > 0),
       assert(sampleSize > 0);

  final int maxCacheEntries;
  final int sampleSize;
  final CoverRgbaLoader? _rgbaLoader;

  final LinkedHashMap<String, List<Color>> _cache =
      LinkedHashMap<String, List<Color>>();
  final Map<String, Future<List<Color>>> _inFlight =
      <String, Future<List<Color>>>{};

  /// Normalizes a raw cover URL identically to [ArtworkImage].
  static String? normalizeUrl(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    if (trimmed.startsWith('//')) {
      return 'https:$trimmed';
    }
    return trimmed;
  }

  /// Deterministic theme-token fallback palette matching the dark lyrics canvas.
  static List<Color> defaultPalette([
    BiliBeatsTokens themeTokens = BiliBeatsTokens.dark,
  ]) {
    const dark = BiliBeatsTokens.dark;
    return List<Color>.unmodifiable(<Color>[
      Color.alphaBlend(themeTokens.accent.withValues(alpha: 0.45), dark.bgCanvas),
      Color.alphaBlend(
        dark.accent.withValues(alpha: 0.24),
        Color.lerp(dark.bgElevated, dark.toastInfo, 0.50) ?? dark.bgElevated,
      ),
      Color.lerp(dark.bgSidebar, dark.toastInfo, 0.42) ?? dark.bgSidebar,
      dark.bgCanvas,
    ]);
  }

  /// Extracts (or serves from LRU cache) 4 dark ambient colors for [coverUrl].
  ///
  /// Falls back deterministically to [defaultPalette] when the URL is empty,
  /// decoding fails, or the byte buffer is malformed. Failed loads are never
  /// cached so subsequent attempts can recover cleanly.
  Future<List<Color>> extract(
    String? coverUrl, {
    BiliBeatsTokens fallbackTokens = BiliBeatsTokens.dark,
  }) async {
    final normalized = normalizeUrl(coverUrl);
    if (normalized == null) {
      return defaultPalette(fallbackTokens);
    }

    final cached = _touchCache(normalized);
    if (cached != null) {
      return cached;
    }

    final pending = _inFlight[normalized];
    if (pending != null) {
      try {
        return await pending;
      } on Object {
        return defaultPalette(fallbackTokens);
      }
    }

    final completer = Completer<List<Color>>();
    _inFlight[normalized] = completer.future;
    try {
      final loader = _rgbaLoader ?? _defaultRgbaLoader;
      final rgba = await loader(normalized);
      final extracted = rgba == null ? null : extractPaletteFromRgba(rgba);
      if (extracted == null) {
        final fallback = defaultPalette(fallbackTokens);
        completer.complete(fallback);
        return fallback;
      }
      _putCache(normalized, extracted);
      completer.complete(extracted);
      return extracted;
    } on Object {
      final fallback = defaultPalette(fallbackTokens);
      completer.complete(fallback);
      return fallback;
    } finally {
      _inFlight.remove(normalized);
    }
  }

  List<Color>? _touchCache(String key) {
    final existing = _cache.remove(key);
    if (existing != null) {
      _cache[key] = existing;
    }
    return existing;
  }

  void _putCache(String key, List<Color> palette) {
    _cache.remove(key);
    while (_cache.length >= maxCacheEntries) {
      _cache.remove(_cache.keys.first);
    }
    _cache[key] = palette;
  }

  Future<Uint8List?> _defaultRgbaLoader(String normalizedUrl) async {
    final provider = ResizeImage(
      NetworkImage(normalizedUrl, headers: ArtworkImage.headersFor(normalizedUrl)),
      width: sampleSize,
      height: sampleSize,
    );
    final stream = provider.resolve(const ImageConfiguration());
    final completer = Completer<Uint8List?>();
    late final ImageStreamListener listener;
    var removed = false;

    void detach() {
      if (!removed) {
        removed = true;
        stream.removeListener(listener);
      }
    }

    listener = ImageStreamListener(
      (ImageInfo info, bool _) async {
        detach();
        try {
          final byteData = await info.image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          if (!completer.isCompleted) {
            completer.complete(byteData?.buffer.asUint8List());
          }
        } on Object {
          if (!completer.isCompleted) {
            completer.complete(null);
          }
        } finally {
          info.dispose();
        }
      },
      onError: (Object _, StackTrace? _) {
        detach();
        if (!completer.isCompleted) {
          completer.complete(null);
        }
      },
    );

    stream.addListener(listener);
    return completer.future.timeout(
      const Duration(seconds: 8),
      onTimeout: () {
        detach();
        return null;
      },
    );
  }

  /// Pure-Dart quantizer converting raw RGBA pixels into 4 distinct dark
  /// atmospheric colors that maintain legible contrast against `#F5F5F7` text.
  static List<Color>? extractPaletteFromRgba(Uint8List rgba) {
    if (rgba.length < 4 || rgba.length % 4 != 0) {
      return null;
    }

    final buckets = <int, _ColorBucket>{};
    var opaquePixels = 0;

    for (var i = 0; i < rgba.length; i += 4) {
      final a = rgba[i + 3];
      if (a < 64) {
        continue;
      }
      opaquePixels++;
      final r = rgba[i];
      final g = rgba[i + 1];
      final b = rgba[i + 2];

      final hsl = HSLColor.fromColor(Color.fromARGB(255, r, g, b));
      final weight = 1.0 + (hsl.saturation * 2.5);
      final key = ((r >> 4) << 8) | ((g >> 4) << 4) | (b >> 4);
      final bucket = buckets.putIfAbsent(key, _ColorBucket.new);
      bucket.add(r, g, b, weight);
    }

    if (opaquePixels == 0 || buckets.isEmpty) {
      return null;
    }

    final sorted = buckets.values.toList(growable: false)
      ..sort((a, b) => b.weight.compareTo(a.weight));

    final selected = <Color>[];
    for (final bucket in sorted) {
      final candidate = bucket.averageColor();
      if (_isDistinctFrom(candidate, selected)) {
        selected.add(candidate);
        if (selected.length == 4) {
          break;
        }
      }
    }

    if (selected.isEmpty) {
      return null;
    }

    final primaryHsl = HSLColor.fromColor(selected.first);
    final hueShifts = <double>[36.0, -36.0, 180.0];
    var shiftIdx = 0;
    while (selected.length < 4) {
      final shift = hueShifts[shiftIdx % hueShifts.length];
      final derived = primaryHsl.saturation >= 0.08
          ? primaryHsl.withHue((primaryHsl.hue + shift) % 360.0)
          : primaryHsl.withLightness(
              (primaryHsl.lightness - 0.12 * (shiftIdx + 1)).clamp(0.05, 0.90),
            );
      selected.add(derived.toColor());
      shiftIdx++;
    }

    return List<Color>.unmodifiable(<Color>[
      _clampAmbientSlot(
        selected[0],
        minSat: 0.38,
        maxSat: 0.78,
        minLight: 0.24,
        maxLight: 0.42,
        maxLuminance: 0.14,
      ),
      _clampAmbientSlot(
        selected[1],
        minSat: 0.30,
        maxSat: 0.68,
        minLight: 0.18,
        maxLight: 0.34,
        maxLuminance: 0.10,
      ),
      _clampAmbientSlot(
        selected[2],
        minSat: 0.22,
        maxSat: 0.56,
        minLight: 0.12,
        maxLight: 0.25,
        maxLuminance: 0.07,
      ),
      _clampAmbientSlot(
        selected[3],
        minSat: 0.12,
        maxSat: 0.40,
        minLight: 0.06,
        maxLight: 0.13,
        maxLuminance: 0.03,
      ),
    ]);
  }

  static bool _isDistinctFrom(Color candidate, List<Color> existing) {
    if (existing.isEmpty) {
      return true;
    }
    final candHsl = HSLColor.fromColor(candidate);
    final cr = candidate.r * 255.0;
    final cg = candidate.g * 255.0;
    final cb = candidate.b * 255.0;

    for (final other in existing) {
      final dr = cr - other.r * 255.0;
      final dg = cg - other.g * 255.0;
      final db = cb - other.b * 255.0;
      final rgbDist = math.sqrt(dr * dr + dg * dg + db * db);
      if (rgbDist >= 65.0) {
        continue;
      }
      final otherHsl = HSLColor.fromColor(other);
      final hueDiff = (candHsl.hue - otherHsl.hue).abs();
      final circularHueDiff = math.min(hueDiff, 360.0 - hueDiff);
      if (candHsl.saturation >= 0.15 &&
          otherHsl.saturation >= 0.15 &&
          circularHueDiff >= 28.0) {
        continue;
      }
      return false;
    }
    return true;
  }

  static Color _clampAmbientSlot(
    Color color, {
    required double minSat,
    required double maxSat,
    required double minLight,
    required double maxLight,
    required double maxLuminance,
  }) {
    final hsl = HSLColor.fromColor(color);
    final isChromatic = hsl.saturation >= 0.08;
    final saturation = isChromatic
        ? hsl.saturation.clamp(minSat, maxSat)
        : hsl.saturation.clamp(0.0, 0.12);
    var lightness = hsl.lightness.clamp(minLight, maxLight);

    var adjusted = HSLColor.fromAHSL(1.0, hsl.hue, saturation, lightness)
        .toColor();
    if (adjusted.computeLuminance() <= maxLuminance) {
      return adjusted;
    }

    var lo = 0.02;
    var hi = lightness;
    for (var i = 0; i < 8; i++) {
      final mid = (lo + hi) * 0.5;
      final candidate = HSLColor.fromAHSL(1.0, hsl.hue, saturation, mid)
          .toColor();
      if (candidate.computeLuminance() <= maxLuminance) {
        lo = mid;
        adjusted = candidate;
      } else {
        hi = mid;
      }
    }
    if (adjusted.computeLuminance() > maxLuminance) {
      adjusted = HSLColor.fromAHSL(1.0, hsl.hue, saturation, lo).toColor();
    }
    return adjusted;
  }
}

class _ColorBucket {
  double rSum = 0;
  double gSum = 0;
  double bSum = 0;
  double weight = 0;

  void add(int r, int g, int b, double w) {
    rSum += r * w;
    gSum += g * w;
    bSum += b * w;
    weight += w;
  }

  Color averageColor() {
    final inv = weight > 0 ? 1.0 / weight : 0.0;
    return Color.fromARGB(
      255,
      (rSum * inv).round().clamp(0, 255),
      (gSum * inv).round().clamp(0, 255),
      (bSum * inv).round().clamp(0, 255),
    );
  }
}
