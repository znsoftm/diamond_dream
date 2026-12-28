import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// GitHub Releases 上的一个可用版本（取 release 里第一个 .apk 附件）。
class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.tagName,
    required this.downloadUrl,
    required this.notes,
    required this.sizeBytes,
    required this.publishedAt,
  });

  /// 去掉前缀 v 的版本号，例如 1.2.0
  final String version;
  final String tagName;
  final String downloadUrl;
  final String notes;
  final int sizeBytes;
  final DateTime? publishedAt;
}

/// 应用内更新：检查 GitHub Releases → 下载 APK → 调起系统安装器。
class AppUpdateService {
  AppUpdateService._();

  static const String repoOwner = 'znsoftm';
  static const String repoName = 'diamond_dream';

  /// 与 android/app/src/main/kotlin/.../MainActivity.kt 中的通道名保持一致。
  static const MethodChannel _installer =
      MethodChannel('com.maclaw.diamond_dream/updater');

  static Uri get latestReleaseUri =>
      Uri.https('api.github.com', '/repos/$repoOwner/$repoName/releases/latest');

  /// 查询最新 release。仓库还没有任何 release 时返回 null。
  static Future<UpdateInfo?> fetchLatest() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(latestReleaseUri);
      req.headers.set('User-Agent', 'DiamondDream-Android');
      req.headers.set('Accept', 'application/vnd.github+json');
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode == 404) return null;
      if (res.statusCode == 403) {
        throw const HttpException('GitHub 接口限流，请稍后再试');
      }
      if (res.statusCode != 200) {
        throw HttpException('GitHub 返回 HTTP ${res.statusCode}');
      }
      final json = (jsonDecode(body) as Map).cast<String, dynamic>();
      final tag = (json['tag_name'] as String? ?? '').trim();
      final assets = (json['assets'] as List? ?? const <dynamic>[]);
      Map<String, dynamic>? apk;
      for (final raw in assets) {
        final asset = (raw as Map).cast<String, dynamic>();
        final name = (asset['name'] as String? ?? '').toLowerCase();
        if (name.endsWith('.apk')) {
          apk = asset;
          break;
        }
      }
      if (apk == null) return null;
      final url = apk['browser_download_url'] as String?;
      if (url == null || url.isEmpty) return null;
      return UpdateInfo(
        version: normalizeVersion(tag),
        tagName: tag,
        downloadUrl: url,
        notes: (json['body'] as String? ?? '').trim(),
        sizeBytes: (apk['size'] as num?)?.toInt() ?? 0,
        publishedAt: DateTime.tryParse(json['published_at'] as String? ?? ''),
      );
    } finally {
      client.close(force: true);
    }
  }

  static String normalizeVersion(String tag) =>
      tag.trim().replaceFirst(RegExp(r'^[vV]'), '');

  /// 按段比较版本号：a 比 b 新返回正数，相同返回 0。
  static int compareVersions(String a, String b) {
    List<int> parts(String s) {
      final core = s.split('+').first.split('-').first.trim();
      return core.split('.').map((e) {
        final digits = e.replaceAll(RegExp(r'[^0-9]'), '');
        return int.tryParse(digits) ?? 0;
      }).toList();
    }

    final pa = parts(a);
    final pb = parts(b);
    final n = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < n; i++) {
      final x = i < pa.length ? pa[i] : 0;
      final y = i < pb.length ? pb[i] : 0;
      if (x != y) return x.compareTo(y);
    }
    return 0;
  }

  static bool isNewer(String latest, String current) =>
      compareVersions(latest, current) > 0;

  /// 下载 APK 到应用缓存目录（与 FileProvider 的 cache-path 对应）。
  static Future<File> downloadApk(
    UpdateInfo info, {
    void Function(int received, int total)? onProgress,
  }) async {
    final temp = await getTemporaryDirectory();
    final dir = Directory('${temp.path}/updates');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final target = File('${dir.path}/diamond_dream_${info.version}.apk');
    final partial = File('${target.path}.part');
    if (await partial.exists()) await partial.delete();

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await client.getUrl(Uri.parse(info.downloadUrl));
      req.headers.set('User-Agent', 'DiamondDream-Android');
      final res = await req.close();
      if (res.statusCode != 200) {
        throw HttpException('下载失败：HTTP ${res.statusCode}');
      }
      final total = res.contentLength > 0 ? res.contentLength : info.sizeBytes;
      final sink = partial.openWrite();
      var received = 0;
      try {
        await for (final chunk in res) {
          sink.add(chunk);
          received += chunk.length;
          onProgress?.call(received, total);
        }
      } finally {
        await sink.close();
      }
      if (await target.exists()) await target.delete();
      return await partial.rename(target.path);
    } catch (_) {
      if (await partial.exists()) {
        try {
          await partial.delete();
        } catch (_) {}
      }
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  /// 调起系统安装器。
  /// 返回 started / need-permission / file-missing / unsupported / error:...
  static Future<String> installApk(String path) async {
    try {
      final result =
          await _installer.invokeMethod<String>('installApk', {'path': path});
      return result ?? 'unknown';
    } on MissingPluginException {
      return 'unsupported';
    } on PlatformException catch (e) {
      return 'error:${e.message}';
    }
  }

  /// 打开「安装未知应用」授权页。
  static Future<void> openInstallPermission() async {
    try {
      await _installer.invokeMethod<void>('openInstallPermission');
    } on MissingPluginException {
      // 桌面/测试环境没有该通道，忽略
    } on PlatformException {
      // 忽略，由界面提示用户手动授权
    }
  }
}
