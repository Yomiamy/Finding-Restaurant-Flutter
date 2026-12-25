import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../app/constants/constants_barrel.dart';
import '../../../domain/entities/entities_barrel.dart' show RestaurantEntity;
import '../../../domain/repositories/ai_foodie_repository.dart';
import '../../../features/component/component_barrel.dart';
import '../../../features/foundation/foundation_barrel.dart';
import '../../../features/utils/utils_barrel.dart';
import '../../restaurant/view/restaurant_detail_page.dart';
import '../bloc/bloc_barrel.dart';
import '../models/ai_foodie_model.dart';
import '../../../generated/l10n.dart';
import 'action_chip_group_widget.dart';
import 'comparison_matrix_card.dart';
import 'decision_roulette_dialog.dart';

/// AI 覓食助理底部對話畫布視窗
class AiFoodieSheet extends StatefulWidget {
  const AiFoodieSheet({super.key, this.bloc, this.candidateRestaurants});

  final AiFoodieBloc? bloc;
  final List<RestaurantEntity>? candidateRestaurants;

  static Future<void> show(
    BuildContext context, {
    AiFoodieBloc? bloc,
    List<RestaurantEntity>? candidateRestaurants,
  }) {
    return showAdaptiveSheet<void>(
      context,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          AiFoodieSheet(bloc: bloc, candidateRestaurants: candidateRestaurants),
    );
  }

  @override
  State<AiFoodieSheet> createState() => _AiFoodieSheetState();
}

class _AiFoodieSheetState extends State<AiFoodieSheet> {
  late final AiFoodieBloc _bloc;
  final TextEditingController _textController = TextEditingController();
  final ScrollController _dialogScrollController = ScrollController();
  ScrollController? _sheetScrollController;

  @override
  void initState() {
    super.initState();
    _bloc =
        widget.bloc ??
        AiFoodieBloc(
          repository: GetIt.I<AiFoodieRepository>(),
          candidateRestaurants: widget.candidateRestaurants,
        );
    _bloc.add(const LoadInitialSuggestions());
  }

  @override
  void dispose() {
    _textController.dispose();
    _dialogScrollController.dispose();
    if (widget.bloc == null) {
      _bloc.close();
    }
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = _sheetScrollController;
      if (controller != null && controller.hasClients) {
        controller.animateTo(
          controller.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _navigateToRestaurantDetail(ComparisonItemModel item) {
    final entity = _bloc.state.candidateById[item.id.trim()];
    if (entity == null) return;
    final arguments = Tuple2<RestaurantEntity, dynamic>(entity, null);
    Navigator.of(
      context,
    ).pushNamed(RestaurantDetailPage.routeName, arguments: arguments);
  }

  void _sendMessage() {
    if (_bloc.state.isLoading || _textController.value.isComposingRangeValid) {
      return;
    }
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    _textController.clear();
    _bloc.add(SendUserPrompt(text));
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return BlocProvider.value(
      value: _bloc,
      child: BlocConsumer<AiFoodieBloc, AiFoodieState>(
        listenWhen: (prev, curr) =>
            !prev.isRouletteVisible && curr.isRouletteVisible,
        listener: (context, state) {
          if (state.isRouletteVisible && state.rouletteOptions.isNotEmpty) {
            DecisionRouletteDialog.show(
              context,
              title:
                  state.rouletteTitle ??
                  S.of(context).ai_foodie_roulette_default_title,
              options: state.rouletteOptions,
              onWinnerSelected: (winner) {
                _bloc.add(SpinRouletteWinnerSelected(winner));
                _scrollToBottom();
              },
            );
          }
        },
        builder: (context, state) {
          final messageModels = state.messageModels;
          return _AdaptiveScrollFrame(
            dialogController: _dialogScrollController,
            builder: (context, scrollController) {
              _sheetScrollController = scrollController;
              return Container(
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(ThemeSize.radiusTag),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Handle bar
                    if (!context.isInDialog)
                      Container(
                        margin: const EdgeInsets.only(top: ThemeSize.space8),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    // Header
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: ThemeSize.space16,
                        vertical: ThemeSize.space8,
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(ThemeSize.space8),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.auto_awesome,
                              size: 20,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(width: ThemeSize.space12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  // 附版本號，讓政策審查等外部截圖能對應到版本
                                  '${S.of(context).ai_foodie_sheet_title} (v.${Constants.version})',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  S.of(context).ai_foodie_sheet_subtitle,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.refresh_rounded),
                            tooltip: S.of(context).ai_foodie_reset_tooltip,
                            onPressed: () => _bloc.add(const ResetAiFoodie()),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            tooltip: S.of(context).ai_foodie_close_tooltip,
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    // Message List
                    Expanded(
                      child: ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: ThemeSize.space16,
                          vertical: ThemeSize.space12,
                        ),
                        itemCount:
                            messageModels.length + (state.isLoading ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == messageModels.length) {
                            return const _LoadingMessageBubble();
                          }
                          final msg = messageModels[index];
                          return _MessageItem(
                            message: msg,
                            onChipTap: (chip) {
                              _bloc.add(TriggerActionChip(chip));
                              _scrollToBottom();
                            },
                            onRestaurantTap: _navigateToRestaurantDetail,
                            isRestaurantNavigable: (item) =>
                                state.candidateById.containsKey(item.id.trim()),
                          );
                        },
                      ),
                    ),
                    // Input Bar
                    Container(
                      padding: EdgeInsets.only(
                        left: ThemeSize.space16,
                        right: ThemeSize.space8,
                        top: ThemeSize.space8,
                        bottom:
                            MediaQuery.of(context).viewInsets.bottom +
                            ThemeSize.space12,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        border: Border(
                          top: BorderSide(
                            color: colorScheme.outlineVariant.withValues(
                              alpha: 0.5,
                            ),
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: ValueListenableBuilder<TextEditingValue>(
                              valueListenable: _textController,
                              builder: (context, value, child) {
                                return CallbackShortcuts(
                                  bindings: value.isComposingRangeValid
                                      ? const {}
                                      : {
                                          const SingleActivator(
                                            LogicalKeyboardKey.enter,
                                          ): _sendMessage,
                                          const SingleActivator(
                                            LogicalKeyboardKey.numpadEnter,
                                          ): _sendMessage,
                                        },
                                  child: child!,
                                );
                              },
                              child: TextField(
                                controller: _textController,
                                minLines: 1,
                                maxLines: 4,
                                keyboardType: TextInputType.multiline,
                                textInputAction:
                                    defaultTargetPlatform ==
                                        TargetPlatform.windows
                                    ? TextInputAction.newline
                                    : TextInputAction.send,
                                onSubmitted: (_) => _sendMessage(),
                                decoration: InputDecoration(
                                  hintText: S.of(context).ai_foodie_input_hint,
                                  hintStyle: theme.textTheme.bodyMedium
                                      ?.copyWith(color: colorScheme.outline),
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: ThemeSize.space16,
                                    vertical: ThemeSize.space12,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(
                                      ThemeSize.radiusTag,
                                    ),
                                    borderSide: BorderSide(
                                      color: colorScheme.outlineVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: ThemeSize.space8),
                          IconButton.filled(
                            onPressed: state.isLoading ? null : _sendMessage,
                            icon: const Icon(Icons.arrow_upward_rounded),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// 頁首與分隔線 65 + 四行輸入列 141 + 訊息列至少約 74。
/// Dialog 可用高度低於此值時，面板以此高度排版並可捲動。
const double _kDialogMinHeight = 280;

/// sheet 模式沿用 [DraggableScrollableSheet]；Dialog 內改固定高度並使用自有 controller，
/// 讓「捲到底」與 sheet 拖曳脫鉤。
class _AdaptiveScrollFrame extends StatelessWidget {
  const _AdaptiveScrollFrame({
    required this.dialogController,
    required this.builder,
  });

  final ScrollController dialogController;
  final ScrollableWidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    if (!context.isInDialog) {
      return DraggableScrollableSheet(
        initialChildSize: 0.88,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: builder,
      );
    }
    final height = MediaQuery.sizeOf(context).height * 0.88;
    // 根型別固定為 SingleChildScrollView，不依高度切換：鍵盤彈出跨過 280 時若換根，
    // 整個 frame（含沒有 focusNode 的 TextField）會重建、失焦、鍵盤收回，來回振盪。
    // 高度足夠時 SizedBox 等於可用高度，maxScrollExtent 為 0，行為與不捲動相同；
    // 矮視窗加鍵盤（R-14）時以 280 排版，輸入時 EditableText 會把游標捲進可視範圍。
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        primary: false,
        child: SizedBox(
          height: math.max(
            _kDialogMinHeight,
            math.min(height, constraints.maxHeight),
          ),
          child: builder(context, dialogController),
        ),
      ),
    );
  }
}

class _MessageItem extends StatelessWidget {
  const _MessageItem({
    required this.message,
    required this.onChipTap,
    required this.onRestaurantTap,
    required this.isRestaurantNavigable,
  });

  final AiFoodieMessageModel message;
  final void Function(ActionChipModel chip) onChipTap;
  final void Function(ComparisonItemModel item) onRestaurantTap;
  final bool Function(ComparisonItemModel item) isRestaurantNavigable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isUser = message.isUser;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ThemeSize.space8),
      child: Column(
        crossAxisAlignment: isUser
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: isUser
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isUser) ...[
                CircleAvatar(
                  radius: 14,
                  backgroundColor: colorScheme.primaryContainer,
                  child: Icon(
                    Icons.auto_awesome,
                    size: 14,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(width: ThemeSize.space8),
              ],
              Flexible(
                child: Container(
                  padding: const EdgeInsets.all(ThemeSize.space12),
                  decoration: BoxDecoration(
                    color: isUser
                        ? colorScheme.primary
                        : colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(ThemeSize.radius12),
                  ),
                  child: Text(
                    message.text,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isUser
                          ? colorScheme.onPrimary
                          : colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
          // GenUI 動態元件宣告式渲染
          if (!isUser && message.components.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: message.components
                    .map((comp) {
                      return switch (comp) {
                        ComparisonMatrixModel() => ComparisonMatrixCard(
                          component: comp,
                          onRestaurantTap: onRestaurantTap,
                          isNavigable: isRestaurantNavigable,
                        ),
                        ActionChipGroupModel() => ActionChipGroupWidget(
                          component: comp,
                          onChipTap: onChipTap,
                        ),
                        DecisionRouletteModel() => Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: ThemeSize.space8,
                          ),
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.casino_rounded),
                            label: Text(comp.title),
                            onPressed: () {
                              onChipTap(
                                ActionChipModel(
                                  label: comp.title,
                                  action: 'open_roulette',
                                  payload: {
                                    'title': comp.title,
                                    'options': comp.options,
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                        FallbackTextModel(:final text) => Padding(
                          padding: const EdgeInsets.all(ThemeSize.space8),
                          child: Text(
                            text,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.error,
                            ),
                          ),
                        ),
                      };
                    })
                    .toList(growable: false),
              ),
            ),
        ],
      ),
    );
  }
}

class _LoadingMessageBubble extends StatelessWidget {
  const _LoadingMessageBubble();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ThemeSize.space8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: colorScheme.primaryContainer,
            child: Icon(
              Icons.auto_awesome,
              size: 14,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(width: ThemeSize.space8),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: ThemeSize.space16,
              vertical: ThemeSize.space12,
            ),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(ThemeSize.radius12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(width: ThemeSize.space12),
                Text(
                  S.of(context).ai_foodie_loading_hint,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
