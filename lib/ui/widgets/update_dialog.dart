import 'dart:io';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../services/update_service.dart';
import '../../theme/gem_style.dart';
import 'common.dart';

/// 「检查更新」弹窗：检查 GitHub Releases → 下载 APK → 调起系统安装器。
class UpdateDialog extends StatefulWidget {
  const UpdateDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const UpdateDialog(),
    );
  }

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

enum _Phase {
  checking,
  error,
  noRelease,
  upToDate,
  available,
  downloading,
  needPermission,
  installStarted,
  manual,
}

class _UpdateDialogState extends State<UpdateDialog> {
  PackageInfo? _pkg;
  UpdateInfo? _latest;
  _Phase _phase = _Phase.checking;
  String _error = '';
  double? _progress;
  int _received = 0;
  int _total = 0;
  String _apkPath = '';

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    setState(() {
      _phase = _Phase.checking;
      _error = '';
    });
    try {
      _pkg ??= await PackageInfo.fromPlatform();
      final latest = await AppUpdateService.fetchLatest();
      if (!mounted) return;
      setState(() {
        _latest = latest;
        if (latest == null) {
          _phase = _Phase.noRelease;
        } else if (AppUpdateService.isNewer(latest.version, _pkg!.version)) {
          _phase = _Phase.available;
        } else {
          _phase = _Phase.upToDate;
        }
      });
    } on HttpException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _phase = _Phase.error;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = '网络异常，检查一下网络后再试';
        _phase = _Phase.error;
      });
    }
  }

  Future<void> _downloadAndInstall() async {
    final latest = _latest;
    if (latest == null) return;
    setState(() {
      _phase = _Phase.downloading;
      _progress = 0;
      _received = 0;
      _total = latest.sizeBytes;
    });
    try {
      final file = await AppUpdateService.downloadApk(
        latest,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _received = received;
            _total = total;
            _progress = total > 0 ? (received / total).clamp(0.0, 1.0) : null;
          });
        },
      );
      _apkPath = file.path;
      await _install();
    } on HttpException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _phase = _Phase.error;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = '下载失败，请检查网络后再试';
        _phase = _Phase.error;
      });
    }
  }

  Future<void> _install() async {
    final path = _apkPath;
    if (path.isEmpty) return;
    final result = await AppUpdateService.installApk(path);
    if (!mounted) return;
    setState(() {
      if (result == 'started') {
        _phase = _Phase.installStarted;
      } else if (result == 'need-permission') {
        _phase = _Phase.needPermission;
      } else if (result == 'file-missing') {
        _error = '安装包已不存在，请重新下载';
        _phase = _Phase.error;
      } else {
        _phase = _Phase.manual;
      }
    });
  }

  String _fmtSize(int bytes) {
    if (bytes <= 0) return '';
    if (bytes >= 1024 * 1024) {
      return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024).toStringAsFixed(0)} KB';
  }

  @override
  Widget build(BuildContext context) {
    final current = _pkg?.version ?? '';
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
          decoration: BoxDecoration(
            color: AppColors.panel,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
            boxShadow: const [
              BoxShadow(color: Colors.black54, blurRadius: 24, offset: Offset(0, 10)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(Icons.system_update_rounded,
                  color: AppColors.gold, size: 40),
              const SizedBox(height: 8),
              const Text(
                '应用更新',
                style: TextStyle(
                  color: AppColors.gold,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
              if (current.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  '当前版本 v$current',
                  style: const TextStyle(color: AppColors.textSoft, fontSize: 12),
                ),
              ],
              const SizedBox(height: 14),
              _buildBody(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_phase) {
      case _Phase.checking:
        return _row(const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.gold),
        ), '正在检查更新…');

      case _Phase.error:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _message(_error),
            const SizedBox(height: 14),
            _actions([
              GoldButton(label: '重试', icon: Icons.refresh_rounded, width: 140, height: 44, onTap: _check),
              _plainButton('关闭', () => Navigator.of(context).pop()),
            ]),
          ],
        );

      case _Phase.noRelease:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _message('还没有可下载的发布版本'),
            const SizedBox(height: 14),
            _actions([
              GoldButton(label: '重试', icon: Icons.refresh_rounded, width: 140, height: 44, onTap: _check),
              _plainButton('关闭', () => Navigator.of(context).pop()),
            ]),
          ],
        );

      case _Phase.upToDate:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _message('已是最新版本'),
            const SizedBox(height: 14),
            _actions([
              GoldButton(label: '重新检查', icon: Icons.refresh_rounded, width: 160, height: 44, onTap: _check),
              _plainButton('关闭', () => Navigator.of(context).pop()),
            ]),
          ],
        );

      case _Phase.available:
        final latest = _latest!;
        final size = _fmtSize(latest.sizeBytes);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '发现新版本 v${latest.version}',
              style: const TextStyle(
                color: AppColors.gold,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (size.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('安装包 $size', style: const TextStyle(color: AppColors.textSoft, fontSize: 12)),
            ],
            if (latest.notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 150),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.panelLight.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    latest.notes,
                    style: const TextStyle(color: AppColors.textSoft, fontSize: 12, height: 1.45),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            _actions([
              GoldButton(
                label: '下载并安装',
                icon: Icons.download_rounded,
                width: 180,
                height: 46,
                onTap: _downloadAndInstall,
              ),
              _plainButton('稍后', () => Navigator.of(context).pop()),
            ]),
          ],
        );

      case _Phase.downloading:
        final pct = _progress == null ? '' : ' ${(_progress! * 100).round()}%';
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _message('正在下载新版本…$pct'),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: _progress,
                minHeight: 8,
                backgroundColor: AppColors.panelLight,
                color: AppColors.gold,
              ),
            ),
            if (_total > 0) ...[
              const SizedBox(height: 6),
              Text(
                '${_fmtSize(_received)} / ${_fmtSize(_total)}',
                style: const TextStyle(color: AppColors.textSoft, fontSize: 12),
              ),
            ],
          ],
        );

      case _Phase.needPermission:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _message('需要允许「本应用」安装未知应用，才能完成更新'),
            const SizedBox(height: 14),
            _actions([
              GoldButton(
                label: '去授权',
                icon: Icons.verified_user_rounded,
                width: 140,
                height: 44,
                onTap: () => AppUpdateService.openInstallPermission(),
              ),
              _plainButton('我已经授权，继续', _install),
            ]),
            const SizedBox(height: 6),
            _plainButton('关闭', () => Navigator.of(context).pop()),
          ],
        );

      case _Phase.installStarted:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _message('已调起系统安装程序，按屏幕提示完成安装'),
            const SizedBox(height: 14),
            _actions([
              GoldButton(label: '知道了', width: 140, height: 44, onTap: () => Navigator.of(context).pop()),
            ]),
          ],
        );

      case _Phase.manual:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _message('新版本已下载，但无法自动调起安装程序'),
            const SizedBox(height: 8),
            Text(
              _apkPath,
              style: const TextStyle(color: AppColors.textSoft, fontSize: 11),
            ),
            const SizedBox(height: 8),
            _message('请在文件管理器中手动打开该 APK 安装'),
            const SizedBox(height: 14),
            _actions([
              GoldButton(label: '再试一次', icon: Icons.refresh_rounded, width: 150, height: 44, onTap: _install),
              _plainButton('关闭', () => Navigator.of(context).pop()),
            ]),
          ],
        );
    }
  }

  Widget _row(Widget leading, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        leading,
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSoft, fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _message(String text) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(color: AppColors.textSoft, fontSize: 13, height: 1.4),
    );
  }

  Widget _actions(List<Widget> children) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 8,
      children: children,
    );
  }

  Widget _plainButton(String label, VoidCallback onTap) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.textSoft,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
      child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
    );
  }
}
