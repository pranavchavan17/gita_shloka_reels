import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';
import '../data/models/shloka_model.dart';

class CatalogSyncResult {
  final bool updated;
  final String version;
  final String message;

  const CatalogSyncResult({
    required this.updated,
    required this.version,
    required this.message,
  });
}

class CatalogService {
  static const String _boxName = 'catalog_box';
  static const String _rawJsonKey = 'catalog_raw_json';
  static const String _versionKey = 'catalog_version';

  late final Box<dynamic> _box;

  final ValueNotifier<List<ShlokaModel>> shlokasNotifier =
      ValueNotifier<List<ShlokaModel>>(const []);
  final ValueNotifier<String> versionNotifier = ValueNotifier<String>('1.0.0');

  String _r2BaseUrl = '';

  List<ShlokaModel> get shlokas => shlokasNotifier.value;
  String get currentVersion => versionNotifier.value;

  String get effectiveR2BaseUrl {
    final override = AppConfig.r2AudioBaseUrlOverride.trim();
    if (override.isNotEmpty) {
      return override.endsWith('/')
          ? override.substring(0, override.length - 1)
          : override;
    }
    final base = _r2BaseUrl.trim();
    return base.endsWith('/') ? base.substring(0, base.length - 1) : base;
  }

  Future<void> init() async {
    _box = await Hive.openBox<dynamic>(_boxName);

    String? rawJson = _box.get(_rawJsonKey) as String?;
    if (rawJson == null || rawJson.isEmpty) {
      rawJson = await rootBundle.loadString('assets/data/shlokas.json');
      await _persistAndLoad(rawJson);
    } else {
      try {
        _parseAndApply(rawJson);
      } catch (_) {
        // Recover from corrupted cache by reloading bundled asset.
        final bundled = await rootBundle.loadString('assets/data/shlokas.json');
        await _persistAndLoad(bundled);
      }
    }

    // Fire-and-forget background sync if Stage 2 remote URL is configured.
    if (AppConfig.remoteCatalogUrl.trim().isNotEmpty) {
      syncRemoteCatalog();
    }
  }

  Future<void> _persistAndLoad(String rawJson) async {
    final catalog = _parseAndApply(rawJson);
    await _box.put(_rawJsonKey, rawJson);
    await _box.put(_versionKey, catalog.version);
  }

  ShlokaCatalog _parseAndApply(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic> || decoded['shlokas'] is! List) {
      throw const FormatException('Invalid shlokas.json format');
    }
    final catalog = ShlokaCatalog.fromJson(decoded);
    if (catalog.shlokas.isEmpty) {
      throw const FormatException('Catalog contains no shlokas');
    }
    final sorted = List<ShlokaModel>.from(catalog.shlokas)
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    _r2BaseUrl = catalog.r2BaseUrl;
    versionNotifier.value = catalog.version;
    shlokasNotifier.value = sorted;
    return catalog;
  }

  /// Fetches remote shlokas.json from GitHub Pages with a 5-second timeout.
  Future<CatalogSyncResult> syncRemoteCatalog() async {
    final url = AppConfig.remoteCatalogUrl.trim();
    if (url.isEmpty) {
      return CatalogSyncResult(
        updated: false,
        version: currentVersion,
        message: 'Using bundled offline catalog (v$currentVersion).',
      );
    }

    try {
      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) {
        return CatalogSyncResult(
          updated: false,
          version: currentVersion,
          message: 'Remote server returned HTTP ${response.statusCode}.',
        );
      }

      final remoteJson = utf8.decode(response.bodyBytes);
      final decoded = jsonDecode(remoteJson);
      if (decoded is! Map<String, dynamic> || decoded['shlokas'] is! List) {
        return CatalogSyncResult(
          updated: false,
          version: currentVersion,
          message: 'Remote catalog JSON validation failed.',
        );
      }

      final remoteCatalog = ShlokaCatalog.fromJson(decoded);
      if (_isNewerVersion(remoteCatalog.version, currentVersion)) {
        await _persistAndLoad(remoteJson);
        return CatalogSyncResult(
          updated: true,
          version: remoteCatalog.version,
          message:
              'Updated to v${remoteCatalog.version} (${remoteCatalog.shlokas.length} shlokas).',
        );
      }

      return CatalogSyncResult(
        updated: false,
        version: currentVersion,
        message: 'You are up to date (v$currentVersion).',
      );
    } catch (e) {
      debugPrint('CatalogService sync skipped: $e');
      return CatalogSyncResult(
        updated: false,
        version: currentVersion,
        message: 'Offline or sync timed out. Keeping v$currentVersion.',
      );
    }
  }

  bool _isNewerVersion(String remote, String local) {
    final rParts = remote.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final lParts = local.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final maxLen = rParts.length > lParts.length ? rParts.length : lParts.length;
    for (var i = 0; i < maxLen; i++) {
      final r = i < rParts.length ? rParts[i] : 0;
      final l = i < lParts.length ? lParts[i] : 0;
      if (r != l) return r > l;
    }
    return false;
  }

  ShlokaModel? findByOrderIndex(int orderIndex) {
    for (final s in shlokas) {
      if (s.orderIndex == orderIndex) return s;
    }
    return null;
  }

  int indexOfOrderIndex(int orderIndex) {
    return shlokas.indexWhere((s) => s.orderIndex == orderIndex);
  }

  List<ShlokaModel> shlokasForChapter(int chapter) {
    return shlokas.where((s) => s.chapter == chapter).toList();
  }

  void dispose() {
    shlokasNotifier.dispose();
    versionNotifier.dispose();
  }
}
