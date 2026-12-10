import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../features/pop-ups/currency_popup.dart';
import '../../../core/constants/assets.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/transaction.dart';
import '../../../data/repositories/repositories.dart';
import '../../../shared/widgets/transfa_modal_header.dart';
import 'transfer_state.dart';
import '../../../data/mock_api/currency.dart';
import '../../../shared/widgets/homeFab.dart';
import '../../bottom_sheets/pay_bottomsheet.dart';

enum TransfaAiView { today, keypad }

class TransfaAiScreen extends ConsumerStatefulWidget {
  final TransfaAiView initialView;
  const TransfaAiScreen({super.key, this.initialView = TransfaAiView.today});
  @override
  ConsumerState<TransfaAiScreen> createState() => _TransfaAiScreenState();
}

class _TransfaAiScreenState extends ConsumerState<TransfaAiScreen> {
  late TransfaAiView _view = widget.initialView;
  String _digits = '0';
  AmountCurrency _currency = AmountCurrency.ngn;
  String _memo = '';
  String? _selectedTxName;

  void _toggle(TransfaAiView v) {
    if (_view != v) setState(() => _view = v);
  }

  void _selectTx(String name) {
    setState(() {
      _selectedTxName = _selectedTxName == name ? null : name;
    });
    context.push('/transactions/$name');
  }

  void _tap(String d) => setState(() {
    if (d == '.') {
      if (!_digits.contains('.')) _digits += '.';
    } else if (_digits == '0') {
      _digits = d;
    } else {
      _digits += d;
    }
  });
  void _back() => setState(() {
    if (_digits.isNotEmpty) {
      _digits = _digits.substring(0, _digits.length - 1);
      if (_digits.isEmpty) _digits = '0';
    }
  });

  String get _formatted {
    if (_digits.isEmpty || _digits == '0') return '0';
    final parts = _digits.split('.');
    final intPart = parts[0];
    final buf = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) buf.write(',');
      buf.write(intPart[i]);
    }
    if (parts.length > 1) {
      buf.write('.');
      buf.write(parts[1]);
    }
    return buf.toString();
  }

  Future<void> _pickCurrency() async {
    final next = await showDialog<AmountCurrency>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      useSafeArea: true,
      builder: (context) => const CurrencyPopup(),
    );
    if (next != null && mounted) setState(() => _currency = next);
  }

  Future<void> _sendNGN() async {
    final value = double.tryParse(_digits) ?? 0;
    if (value <= 0) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PaySheet(
        amount: _formatted,
        currency: AmountCurrency.ngn,
        memo: _memo,
        onMemoChanged: (value) => _memo = value,
      ),
    );
  }

  void _sendUSD() {
    final value = double.tryParse(_digits) ?? 0;
    if (value <= 0) return;
    final currency = _currency == AmountCurrency.cny
        ? TxCurrency.cny
        : TxCurrency.usd;
    ref.read(transferDraftProvider.notifier).state = ref
        .read(transferDraftProvider)
        .copyWith(currency: currency, amount: value, memo: _memo);
    context.push(Routes.transferDetails);
  }

  void _handleSend() {
    if (_currency == AmountCurrency.ngn) {
      _sendNGN();
    } else {
      _sendUSD();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    resizeToAvoidBottomInset: false,
    backgroundColor: AppColors.backgroundAlt,
    body: Stack(
      children: [
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, anim) {
              final offset = child.key == const ValueKey(TransfaAiView.today)
                  ? const Offset(0, -0.04)
                  : const Offset(0, 0.04);
              return FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: offset,
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              );
            },
            child: _view == TransfaAiView.today
                ? _TodayView(
                    key: ValueKey('today_${_currency.code}'),
                    currency: _currency,
                    selectedTxName: _selectedTxName,
                    onSelectTx: _selectTx,
                    transactions: ref.watch(transactionsProvider),
                  )
                : _KeypadView(
                    key: const ValueKey(TransfaAiView.keypad),
                    formatted: _formatted,
                    currency: _currency,
                    onTap: _tap,
                    onBack: _back,
                    onSend: _handleSend,
                    onPickCurrency: _pickCurrency,
                  ),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 24,
          child: SafeArea(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                HomeFab(onTap: () => context.go(Routes.dashboard)),
                const SizedBox(width: 16),
                Expanded(
                  child: TodayKeypadTabs(
                    keypadActive: _view == TransfaAiView.keypad,
                    onTodayTap: () => _toggle(TransfaAiView.today),
                    onKeypadTap: () => _toggle(TransfaAiView.keypad),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

// ============================================================
//  _TodayView — perf-safe scroll-center highlight
// ============================================================

class _TodayView extends StatefulWidget {
  final AmountCurrency currency;
  final String? selectedTxName;
  final Function(String) onSelectTx;
  final AsyncValue<List<AppTransaction>> transactions;

  const _TodayView({
    super.key,
    required this.currency,
    this.selectedTxName,
    required this.onSelectTx,
    required this.transactions,
  });

  @override
  State<_TodayView> createState() => _TodayViewState();
}

class _TodayViewState extends State<_TodayView> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _rowKeys = {};

  /// `ValueNotifier` so only the two rows whose "isCentered" status flips
  /// rebuild — not all transaction rows.
  final ValueNotifier<int?> _centeredIndex = ValueNotifier<int?>(null);
  bool _centeredUpdateScheduled = false;

  bool get _isUsd => widget.currency == AmountCurrency.usd;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _centeredIndex.dispose();
    super.dispose();
  }

  /// Throttled to one call per frame — protects the UI thread from being
  /// flooded with `setState` calls during a fast drag.
  void _onScroll() {
    if (_centeredUpdateScheduled) return;
    _centeredUpdateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _centeredUpdateScheduled = false;
      _updateCenteredIndex();
    });
  }

  void _updateCenteredIndex() {
    if (!mounted || _rowKeys.isEmpty) return;
    final viewportHeight = MediaQuery.of(context).size.height;
    final viewportCenter = viewportHeight / 2;
    int? closestIndex;
    double closestDelta = double.infinity;

    _rowKeys.forEach((index, key) {
      final ctx = key.currentContext;
      if (ctx == null) return;
      final box = ctx.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      final position = box.localToGlobal(Offset.zero);
      final rowCenter = position.dy + box.size.height / 2;
      final delta = (rowCenter - viewportCenter).abs();
      if (delta < closestDelta) {
        closestDelta = delta;
        closestIndex = index;
      }
    });

    // Updating a ValueNotifier doesn't trigger a rebuild of this widget —
    // only the listeners (the two affected rows) rebuild.
    _centeredIndex.value = closestIndex;
  }

  @override
  Widget build(BuildContext context) {
    final items =
        widget.transactions.valueOrNull
            ?.where(
              (item) => _isUsd
                  ? item.currency == TxCurrency.usd
                  : item.currency == TxCurrency.ngn,
            )
            .map(_fromTransaction)
            .toList() ??
        const <_Tx>[];

    // Ensure a GlobalKey exists for each row index (rebuilt when items change).
    for (var i = 0; i < items.length; i++) {
      _rowKeys.putIfAbsent(i, () => GlobalKey());
    }
    _rowKeys.removeWhere((index, _) => index >= items.length);

    return ListView(
      controller: _scrollController,
      padding: EdgeInsets.zero,
      children: [
        _Hero(isUsd: _isUsd),
        const SizedBox(height: 24),
        const _RecentsHeader(),
        const SizedBox(height: 14),
        if (widget.transactions.isLoading)
          const Padding(
            padding: EdgeInsets.all(36),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (widget.transactions.hasError)
          Padding(
            padding: const EdgeInsets.all(28),
            child: Text(
              'Could not load transaction history.',
              textAlign: TextAlign.center,
              style: AppTypography.body,
            ),
          )
        else if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(36),
            child: Text(
              'No transactions yet',
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(color: AppColors.textMuted),
            ),
          )
        else
          _buildTxGroupedCard(items),
        const SizedBox(height: 140),
      ],
    );
  }

  /// The Recents group is rendered via a `ListView.builder` so only the
  /// visible transaction rows are instantiated — the biggest perf win
  /// vs `ListView(children:)`.
  Widget _buildTxGroupedCard(List<_Tx> items) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: ListView.builder(
        // Never scrolls on its own — the parent ListView does.
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: items.length,
        itemBuilder: (context, i) {
          final key = _rowKeys.putIfAbsent(i, () => GlobalKey());
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              KeyedSubtree(
                key: key,
                child: _TxRow(
                  tx: items[i],
                  index: i,
                  centeredIndex: _centeredIndex,
                  isSelected:
                      widget.selectedTxName ==
                      (items[i].transactionId ?? items[i].name),
                  onTap: () => widget.onSelectTx(
                    items[i].transactionId ?? items[i].name,
                  ),
                ),
              ),
              if (i < items.length - 1)
                const Divider(
                  height: 1,
                  indent: 80,
                  endIndent: 16,
                  color: Color(0xFFF0F0F0),
                ),
            ],
          );
        },
      ),
    );
  }

  _Tx _fromTransaction(AppTransaction transaction) {
    final amount = transaction.currency == TxCurrency.usd
        ? AppFormat.usd(transaction.amount)
        : AppFormat.ngn(transaction.amount);
    return _Tx(
      transactionId: transaction.id,
      avatar: _AvatarKind.card,
      name: transaction.counterpartyName,
      meta: transaction.memo ?? transaction.bankName ?? 'Bank transfer',
      direction: transaction.type == TxType.credit ? _Dir.received : _Dir.sent,
      whenText: _relativeTime(transaction.createdAt),
      status: transaction.status == TxStatus.failed
          ? _Status.unableToSend
          : transaction.status == TxStatus.pending
          ? _Status.processing
          : null,
      amount: amount,
      profileImageUrl: transaction.counterpartyProfileImageUrl,
    );
  }

  String _relativeTime(DateTime value) {
    final difference = DateTime.now().difference(value.toLocal());
    if (difference.inMinutes < 1) return 'Right now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    if (difference.inDays == 1) return 'Yesterday';
    return '${difference.inDays}d ago';
  }
}

// ============================================================
//  Hero + Recents header (unchanged)
// ============================================================

class _Hero extends StatelessWidget {
  final bool isUsd;
  const _Hero({this.isUsd = false});
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 460,
    child: Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            isUsd ? Assets.wallpaperFood : Assets.usdBillHand,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          left: 24,
          bottom: 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isUsd ? 'BEFORE YOU WAKE UP' : 'UNIVERSAL INCOME',
                style: AppTypography.caption.copyWith(
                  color: isUsd ? Colors.white70 : Colors.black54,
                  fontSize: 14,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isUsd ? 'Transfa' : 'Transfa AI',
                style: AppTypography.displayLarge.copyWith(
                  fontSize: isUsd ? 32 : 40,
                  fontWeight: FontWeight.w800,
                  color: isUsd ? Colors.white : Colors.black,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _RecentsHeader extends StatelessWidget {
  const _RecentsHeader();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Row(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              Icons.access_time_filled_rounded,
              color: Color(0xFFFF9F0A),
              size: 32,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Text(
          'Recents',
          style: AppTypography.displayMedium.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 30,
          ),
        ),
      ],
    ),
  );
}

// ============================================================
//  Transaction model enums + class
// ============================================================

enum _AvatarKind { spotify, card, connectic }

enum _Dir { sent, received }

enum _Status { unableToSend, processing }

class _Tx {
  final String? transactionId;
  final _AvatarKind avatar;
  final String name;
  final String meta;
  final _Dir? direction;
  final String? whenText;
  final _Status? status;
  final String amount;
  final String? profileImageUrl;
  const _Tx({
    this.transactionId,
    required this.avatar,
    required this.name,
    required this.meta,
    required this.amount,
    this.profileImageUrl,
    this.direction,
    this.whenText,
    this.status,
  });
}

// ============================================================
//  Transaction row — hover + scroll-centered highlight (perf-safe)
// ============================================================

/// Transaction row with hover + scroll-centered highlight.
///
/// `centeredIndex` is a `ValueNotifier<int?>` — the parent screen updates
/// it from a throttled scroll listener. Each row only rebuilds when the
/// notifier value changes, and `ValueListenableBuilder` limits the rebuild
/// to that row.
///
/// Background priority (highest first):
///   1. `isSelected`   → active tint (tap/selected by user)
///   2. `isCentered`   → active tint (row closest to viewport center)
///   3. `_hovered`     → hover tint (mouse only)
///   4. otherwise      → transparent
class _TxRow extends StatefulWidget {
  final _Tx tx;
  final int? index;
  final ValueNotifier<int?>? centeredIndex;
  final bool isSelected;
  final VoidCallback onTap;

  const _TxRow({
    required this.tx,
    this.index,
    this.centeredIndex,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_TxRow> createState() => _TxRowState();
}

class _TxRowState extends State<_TxRow> {
  bool _hovered = false;

  static const _activeTint = Color(0x0F000000); // black @ 6%
  static const _hoverTint = Color(0x14000000); // black @ 8%

  @override
  Widget build(BuildContext context) {
    final body = _buildRowBody(context);

    // Only rows with a `centeredIndex` participate in the scroll highlight.
    if (widget.centeredIndex == null) {
      return _wrapRow(body, isCentered: false);
    }
    return ValueListenableBuilder<int?>(
      valueListenable: widget.centeredIndex!,
      builder: (context, center, _) {
        final isCentered = center == widget.index;
        return _wrapRow(body, isCentered: isCentered);
      },
    );
  }

  Widget _wrapRow(Widget body, {required bool isCentered}) {
    final tinted = widget.isSelected || isCentered
        ? _activeTint
        : (_hovered ? _hoverTint : Colors.transparent);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: tinted,
            borderRadius: BorderRadius.circular(18),
          ),
          child: body,
        ),
      ),
    );
  }

  Widget _buildRowBody(BuildContext context) {
    final tx = widget.tx;
    return Row(
      children: [
        SizedBox(width: 52, height: 52, child: _Avatar(tx: tx)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tx.name,
                style: AppTypography.bodyStrong.copyWith(fontSize: 17),
              ),
              const SizedBox(height: 2),
              Text(
                tx.meta,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              _SubLine(tx: tx),
            ],
          ),
        ),
        Text(
          tx.amount,
          style: AppTypography.bodyStrong.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            decorationColor: Colors.black.withValues(alpha: 0.45),
          ),
        ),
      ],
    );
  }
}

// ============================================================
//  Sub-line (status / time) — unchanged
// ============================================================

class _SubLine extends StatelessWidget {
  final _Tx tx;
  const _SubLine({required this.tx});
  @override
  Widget build(BuildContext context) {
    if (tx.status == _Status.unableToSend) {
      return Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: Color(0xFFFF375F),
          ),
          const SizedBox(width: 4),
          Text(
            'Unable to Send',
            style: AppTypography.caption.copyWith(
              color: const Color(0xFFFF375F),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    }
    if (tx.status == _Status.processing) {
      return Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: Color(0xFFFF9F0A),
          ),
          const SizedBox(width: 4),
          Text(
            'Processing',
            style: AppTypography.caption.copyWith(
              color: const Color(0xFFFF9F0A),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    }
    return Row(
      children: [
        SvgPicture.asset(
          tx.direction == _Dir.sent ? Assets.arrowUp : Assets.arrowDown,
          width: 14,
          height: 14,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: 4),
        Text(
          tx.whenText ?? '',
          style: AppTypography.caption.copyWith(
            color: AppColors.textMuted,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}

// ============================================================
//  Avatar — unchanged
// ============================================================

class _Avatar extends StatelessWidget {
  final _Tx tx;
  const _Avatar({required this.tx});
  @override
  Widget build(BuildContext context) {
    if ((tx.profileImageUrl ?? '').isNotEmpty) {
      return ClipOval(
        child: Image.network(
          tx.profileImageUrl!,
          width: 52,
          height: 52,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _InitialsAvatar(tx: tx),
        ),
      );
    }
    switch (tx.avatar) {
      case _AvatarKind.spotify:
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF1ED760),
            shape: BoxShape.circle,
          ),
          padding: const EdgeInsets.all(10),
          child: SvgPicture.asset(Assets.spotifyIcon, fit: BoxFit.contain),
        );
      case _AvatarKind.card:
        return _InitialsAvatar(tx: tx);
      case _AvatarKind.connectic:
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFFFF375F),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            'CCC',
            style: AppTypography.bodyStrong.copyWith(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        );
    }
  }
}

class _InitialsAvatar extends StatelessWidget {
  const _InitialsAvatar({required this.tx});

  final _Tx tx;

  @override
  Widget build(BuildContext context) {
    const colors = [Color(0xFF075E54), Color(0xFFAD1457), Color(0xFF29B6F6)];
    final words = tx.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    final initials = words.isEmpty
        ? 'TF'
        : words.take(2).map((word) => word[0].toUpperCase()).join();
    final color = colors[tx.name.hashCode.abs() % colors.length];
    return Container(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: AppTypography.bodyStrong.copyWith(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

// ============================================================
//  Keypad — unchanged
// ============================================================

class _KeypadView extends StatelessWidget {
  final String formatted;
  final AmountCurrency currency;
  final void Function(String) onTap;
  final VoidCallback onBack;
  final GestureTapCallback onSend;
  final VoidCallback onPickCurrency;
  const _KeypadView({
    super.key,
    required this.formatted,
    required this.currency,
    required this.onTap,
    required this.onBack,
    required this.onSend,
    required this.onPickCurrency,
  });

  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 720;
        final actionSize = compact ? 64.0 : 78.0;

        return Padding(
          padding: EdgeInsets.fromLTRB(20, compact ? 16 : 32, 20, 104),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: onPickCurrency,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: currency == AmountCurrency.usd
                        ? SvgPicture.asset(
                            Assets.spendCurrency,
                            width: 40,
                            height: 40,
                            fit: BoxFit.contain,
                          )
                        : currency == AmountCurrency.ngn
                        ? SvgPicture.asset(
                            Assets.Nigerian_Flag,
                            width: 20,
                            height: 20,
                            fit: BoxFit.contain,
                          )
                        : SvgPicture.asset(
                            Assets.China_Flag,
                            width: 20,
                            height: 20,
                            fit: BoxFit.contain,
                          ),
                  ),
                ),
              ),
              SizedBox(height: compact ? 12 : 24),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: RichText(
                  text: TextSpan(
                    style: AppTypography.displayLarge.copyWith(
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      color: Colors.black,
                      height: 1.0,
                    ),
                    children: [
                      TextSpan(text: currency.symbol),
                      TextSpan(text: formatted),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Enter Amount',
                style: AppTypography.subheading.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 20,
                  fontWeight: FontWeight.w400,
                ),
              ),
              Expanded(
                child: _Keypad(onTap: onTap, onBack: onBack),
              ),
              Semantics(
                button: true,
                label: 'Send money',
                child: GestureDetector(
                  key: const Key('send-money-submit'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onSend,
                  child: SvgPicture.asset(
                    Assets.send,
                    width: actionSize,
                    height: actionSize,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              SizedBox(height: compact ? 4 : 12),
            ],
          ),
        );
      },
    ),
  );
}

class _Keypad extends StatelessWidget {
  final void Function(String) onTap;
  final VoidCallback onBack;
  const _Keypad({required this.onTap, required this.onBack});

  Widget _circle(String d, double size) => GestureDetector(
    onTap: () => onTap(d),
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        d,
        style: TextStyle(
          fontSize: (size * 0.46).clamp(24.0, 36.0),
          fontWeight: FontWeight.w400,
        ),
      ),
    ),
  );
  Widget _dot(double size) => GestureDetector(
    onTap: () => onTap('.'),
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      child: const Icon(Icons.circle, size: 10, color: Colors.black),
    ),
  );
  Widget _delete(double size) => Semantics(
    button: true,
    label: 'Delete amount digit',
    child: GestureDetector(
      key: const Key('send-money-delete'),
      behavior: HitTestBehavior.opaque,
      onTap: onBack,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        child: SvgPicture.asset(
          Assets.delete,
          width: (size * 0.41).clamp(26.0, 32.0),
          height: (size / 3).clamp(21.0, 26.0),
          fit: BoxFit.contain,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = (constraints.maxHeight / 4 - 6).clamp(40.0, 78.0);
        Widget row(List<Widget> cells) => Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: cells,
          ),
        );

        return Column(
          children: [
            row([_circle('1', size), _circle('2', size), _circle('3', size)]),
            row([_circle('4', size), _circle('5', size), _circle('6', size)]),
            row([_circle('7', size), _circle('8', size), _circle('9', size)]),
            row([_dot(size), _circle('0', size), _delete(size)]),
          ],
        );
      },
    );
  }
}
