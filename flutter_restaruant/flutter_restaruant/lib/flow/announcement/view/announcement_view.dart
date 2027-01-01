import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logger/logger.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../domain/entities/entities_barrel.dart';
import '../../../features/foundation/extension/extension_barrel.dart';
import '../../../features/foundation/style/style_barrel.dart';
import '../../../features/utils/utils_barrel.dart';
import '../../../generated/l10n.dart';
import '../bloc/announcement_bloc.dart';
import '../bloc/announcement_event.dart';

/// 公告與阻擋共用的對話框版面。
class AnnouncementView extends StatelessWidget {
  const AnnouncementView({
    super.key,
    required this.announcement,
    this.isChecking = false,
    this.onLaunchUri,
  });

  final AnnouncementEntity announcement;

  /// 重新檢查進行中。
  final bool isChecking;

  /// 未提供時以外部 App 開啟。
  final Future<bool> Function(Uri uri)? onLaunchUri;

  @override
  Widget build(BuildContext context) {
    // 公告出現時鍵盤隨即收起：版面不避開鍵盤，否則會先偏上再往下滑。
    return SafeArea(
      maintainBottomViewPadding: true,
      child: MediaQuery.removeViewInsets(
        context: context,
        removeBottom: true,
        child: Dialog(
          constraints: const BoxConstraints(maxWidth: ThemeSize.size480),
          child: Padding(
            padding: const EdgeInsets.all(ThemeSize.space16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(child: _AnnouncementMessage(text: announcement.text)),
                const SizedBox(height: ThemeSize.space16),
                _AnnouncementActions(
                  isBlocking: announcement.isBlocking,
                  isChecking: isChecking,
                  onLaunchUri: onLaunchUri,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnnouncementMessage extends StatelessWidget {
  const _AnnouncementMessage({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            namesRoute: true,
            header: true,
            child: Text(
              S.current.announcement_title,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: ThemeSize.space16),
          Text(text, style: textTheme.bodyLarge),
        ],
      ),
    );
  }
}

class _AnnouncementActions extends StatelessWidget {
  const _AnnouncementActions({
    required this.isBlocking,
    required this.isChecking,
    this.onLaunchUri,
  });

  final bool isBlocking;
  final bool isChecking;
  final Future<bool> Function(Uri uri)? onLaunchUri;

  @override
  Widget build(BuildContext context) {
    final storeUrl = platformCapabilities().storeUrl;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ThemeSize.radius12),
    );
    final secondaryStyle = OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(ThemeSize.size48),
      shape: shape,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (storeUrl != null) ...[
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ThemeColor.colord84a20,
              foregroundColor: ThemeColor.colorffffff,
              minimumSize: const Size.fromHeight(ThemeSize.size48),
              textStyle: const TextStyle(
                fontSize: ThemeFontSize.fontSize18,
                fontWeight: FontWeight.bold,
              ),
              shape: shape,
            ),
            onPressed: () => _openStore(context, Uri.parse(storeUrl)),
            child: Text(S.current.announcement_open_store),
          ),
          const SizedBox(height: ThemeSize.space10),
        ],
        if (isBlocking)
          OutlinedButton(
            style: secondaryStyle,
            onPressed: isChecking
                ? null
                : () => context.read<AnnouncementBloc>().add(
                    const AnnouncementCheckRequested(),
                  ),
            child: Text(S.current.announcement_recheck),
          )
        else
          OutlinedButton(
            style: secondaryStyle,
            onPressed: () => context.read<AnnouncementBloc>().add(
              const AnnouncementDismissed(),
            ),
            child: Text(S.current.announcement_close),
          ),
      ],
    );
  }

  Future<void> _openStore(BuildContext context, Uri uri) async {
    final launch =
        onLaunchUri ??
        (target) => launchUrl(target, mode: LaunchMode.externalApplication);
    try {
      if (await launch(uri)) return;
    } on Exception catch (e, st) {
      Logger().e('Failed to open store: $uri', error: e, stackTrace: st);
    }
    if (!context.mounted) return;
    context.showAppSnackBar(S.current.announcement_open_store_failed);
  }
}
