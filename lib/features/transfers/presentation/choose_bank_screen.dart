import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/assets.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/error_messages.dart';
import '../../../data/models/bank.dart';
import '../../../data/repositories/repositories.dart';
import '../../../data/services/bank_logo_catalog.dart';
import '../../../shared/widgets/bank_logo.dart';

class ChooseBankArgs {
  const ChooseBankArgs({this.suggestions = const [], this.accountNumber});

  final List<BankSuggestion> suggestions;
  final String? accountNumber;
}

class ChooseBankScreen extends ConsumerStatefulWidget {
  const ChooseBankScreen({super.key, this.args = const ChooseBankArgs()});

  final ChooseBankArgs args;

  @override
  ConsumerState<ChooseBankScreen> createState() => _ChooseBankScreenState();
}

class _ChooseBankScreenState extends ConsumerState<ChooseBankScreen> {
  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _rowKeys = {};

  /// `ValueNotifier` so only the two rows whose "isCentered" status flips
  /// rebuild — not all 52.
  final ValueNotifier<int?> _centeredIndex = ValueNotifier<int?>(null);
  bool _centeredUpdateScheduled = false;

  String _query = '';
  List<_Bank> _all = const [];
  List<BankSuggestion> _rankedSuggestions = const [];
  bool _loading = true;
  bool _suggestionsLoading = false;
  bool _logosPrecached = false;
  String? _error;

  List<_Bank> get _suggestions => _rankedSuggestions
      .map(
        (suggestion) => _Bank(
          suggestion.bankName,
          _logoForName(suggestion.bankName),
          code: suggestion.bankCode,
        ),
      )
      .toList();

  @override
  void initState() {
    super.initState();
    _rankedSuggestions = rankBankSuggestions(widget.args.suggestions);
    _search.addListener(() {
      final q = _search.text.trim();
      if (q != _query) setState(() => _query = q);
    });
    _scrollController.addListener(_onScroll);
    Future.microtask(() async {
      await Future.wait([_loadBanks(), _loadSuggestions()]);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_logosPrecached) return;
    _logosPrecached = true;
    precacheBundledBankLogos(context);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _centeredIndex.dispose();
    _search.dispose();
    _searchFocus.dispose();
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

  Future<void> _loadBanks() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      ref.invalidate(ngnBanksProvider);
      final banks = await ref.read(ngnBanksProvider.future);
      if (!mounted) return;
      setState(() {
        _all =
            banks
                .map(
                  (bank) => _Bank(
                    bank.name,
                    _logoForName(bank.name),
                    code: bank.code,
                  ),
                )
                .toList()
              ..sort(
                (left, right) => compareBanksForDisplay(
                  left.name,
                  left.code,
                  right.name,
                  right.code,
                ),
              );
        _loading = false;
        _error = _all.isEmpty ? 'No banks are currently available.' : null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = userFacingError(error);
      });
    }
  }

  Future<void> _loadSuggestions() async {
    final accountNumber = widget.args.accountNumber?.replaceAll(
      RegExp(r'\D'),
      '',
    );
    if (accountNumber == null || accountNumber.length != 10) return;
    if (mounted) setState(() => _suggestionsLoading = true);
    try {
      final suggestions = await ref
          .read(transferRepositoryProvider)
          .suggestBanks(accountNumber);
      if (!mounted) return;
      setState(() {
        _rankedSuggestions = rankBankSuggestions(suggestions);
        _suggestionsLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _suggestionsLoading = false);
    }
  }

  List<_Bank> get _filtered {
    if (_query.isEmpty) return _all;
    final q = _query.toLowerCase();
    return _all.where((b) => b.name.toLowerCase().contains(q)).toList();
  }

  void _pick(_Bank b) => _handleBankSelection(b);

  void _handleBankSelection(_Bank bank) {
    final gradient = _getBankGradients(bank);
    final result = {
      'code': bank.code,
      'name': bank.name,
      'logo': _getBankLogoAsset(bank),
      'gradientColor1': gradient.$1,
      'gradientColor2': gradient.$2,
      'logoType': _getLogoType(bank),
    };
    context.pop(result);
  }

  String _getBankLogoAsset(_Bank bank) {
    switch (bank.logo) {
      case _Logo.chase:
        return Assets.bankchase;
      case _Logo.opay:
        return Assets.bankOpay;
      case _Logo.fcmb:
        return Assets.bankFcmb;
      case _Logo.gtb:
        return Assets.bankchase;
      case _Logo.access:
      case _Logo.firstBank:
      case _Logo.zenith:
      case _Logo.uba:
      case _Logo.kuda:
      case _Logo.wema:
      case _Logo.sterling:
      case _Logo.palmpay:
      case _Logo.moneypoint:
      case _Logo.stanbic:
      case _Logo.union:
      case _Logo.generic:
        return Assets.bankBlack;
    }
  }

  (Color?, Color?) _getBankGradients(_Bank bank) {
    switch (bank.logo) {
      case _Logo.opay:
      case _Logo.chase:
        return (const Color(0xFFFFFFFF), const Color(0xFFFFFFFF));
      case _Logo.fcmb:
        return (const Color(0xFF5C2684), const Color(0xFF5C2684));
      case _Logo.gtb:
        return (const Color(0xFFE85A1F), const Color(0xFFE85A1F));
      case _Logo.access:
        return (const Color(0xFFEF3E33), const Color(0xFFEF3E33));
      default:
        return (null, null);
    }
  }

  String _getLogoType(_Bank bank) {
    switch (bank.logo) {
      case _Logo.chase:
        return 'custom_paint';
      case _Logo.opay:
      case _Logo.fcmb:
        return 'image';
      default:
        return 'avatar';
    }
  }

  @override
  Widget build(BuildContext context) {
    final searching = _query.isNotEmpty;
    return Scaffold(
      backgroundColor: const Color(0xFFEFEFF1),
      body: SafeArea(
        child: Stack(
          children: [
            ListView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 140),
              children: [
                const _HeroCard(),
                const SizedBox(height: 28),

                if (!searching && _suggestionsLoading) ...[
                  const _SectionHeader(
                    label: 'Suggestions',
                    glyph: _SectionGlyph.suggestions,
                  ),
                  const SizedBox(height: 14),
                  const _GroupedCard(
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                ] else if (!searching && _suggestions.isNotEmpty) ...[
                  const _SectionHeader(
                    label: 'Suggestions',
                    glyph: _SectionGlyph.suggestions,
                  ),
                  const SizedBox(height: 14),
                  _GroupedCard(
                    children: [
                      for (var i = 0; i < _suggestions.length; i++)
                        _BankRow(
                          bank: _suggestions[i],
                          highlighted: i == 0,
                          showDivider: i < _suggestions.length - 1,
                          onTap: () => _pick(_suggestions[i]),
                        ),
                    ],
                  ),
                  const SizedBox(height: 28),
                ],

                const _SectionHeader(
                  label: 'All Banks',
                  glyph: _SectionGlyph.bank,
                ),
                const SizedBox(height: 14),
                _buildAllBanksGroupedCard(),
              ],
            ),

            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: _FloatingSearchBar(
                controller: _search,
                focusNode: _searchFocus,
                hasQuery: searching,
                onClear: () {
                  _search.clear();
                  _searchFocus.unfocus();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The All Banks card now uses a `ListView.builder` so only the visible
  /// bank rows are built — the biggest perf win vs `ListView(children:)`.
  Widget _buildAllBanksGroupedCard() {
    final filtered = _filtered;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: _loading
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          : _error != null
          ? Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
              child: Column(
                children: [
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: AppTypography.body.copyWith(
                      color: Colors.black54,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _loadBanks,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            )
          : filtered.isEmpty
          ? Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
              child: Text(
                'No banks match "$_query"',
                style: AppTypography.body.copyWith(
                  color: Colors.black54,
                  fontSize: 15,
                ),
              ),
            )
          : ListView.builder(
              // Never scrolls on its own — the parent ListView does.
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: filtered.length,
              itemBuilder: (context, i) {
                final key = _rowKeys.putIfAbsent(i, () => GlobalKey());
                return KeyedSubtree(
                  key: key,
                  child: _BankRow(
                    bank: filtered[i],
                    index: i,
                    centeredIndex: _centeredIndex,
                    showDivider: i < filtered.length - 1,
                    onTap: () => _pick(filtered[i]),
                  ),
                );
              },
            ),
    );
  }
}

// ============================================================
//  Hero info card
// ============================================================

class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Color(0xFF07B826), Color(0xFF4EE659)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF07B826).withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: SizedBox(
              width: 30,
              height: 30,
              child: SvgPicture.asset(
                Assets.bank,
                fit: BoxFit.contain,
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Bank Center',
            style: AppTypography.displayMedium.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 26,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Transfa finds accounts instantly. You can also find a bank manually.',
            style: AppTypography.body.copyWith(
              fontSize: 16,
              height: 1.35,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
//  Section header (icon + label)
// ============================================================

enum _SectionGlyph { suggestions, bank }

class _SectionHeader extends StatelessWidget {
  final String label;
  final _SectionGlyph glyph;
  const _SectionHeader({required this.label, required this.glyph});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: glyph == _SectionGlyph.suggestions
                ? const _SuggestionsGlyph()
                : SvgPicture.asset(
                    Assets.bank,
                    fit: BoxFit.contain,
                    colorFilter: const ColorFilter.mode(
                      Colors.black,
                      BlendMode.srcIn,
                    ),
                  ),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: AppTypography.subheading.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionsGlyph extends StatelessWidget {
  const _SuggestionsGlyph();

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned(
          left: 0,
          bottom: 0,
          child: Icon(Icons.person, size: 22, color: Colors.black),
        ),
        Positioned(
          right: -2,
          top: -2,
          child: CustomPaint(
            size: const Size(10, 10),
            painter: _SparklePainter(),
          ),
        ),
      ],
    );
  }
}

class _SparklePainter extends CustomPainter {
  const _SparklePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.black;
    final cx = size.width / 2, cy = size.height / 2;
    final path = Path()
      ..moveTo(cx, 0)
      ..lineTo(cx + 1.5, cy - 1.5)
      ..lineTo(size.width, cy)
      ..lineTo(cx + 1.5, cy + 1.5)
      ..lineTo(cx, size.height)
      ..lineTo(cx - 1.5, cy + 1.5)
      ..lineTo(0, cy)
      ..lineTo(cx - 1.5, cy - 1.5)
      ..close();
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================
//  Grouped white card
// ============================================================

class _GroupedCard extends StatelessWidget {
  final List<Widget> children;
  const _GroupedCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(children: children),
    );
  }
}

// ============================================================
//  Bank row — hover + scroll-centered highlight (perf-safe)
// ============================================================

/// Bank row with hover + scroll-centered highlight.
///
/// `centeredIndex` is a `ValueNotifier<int?>` — the parent screen updates
/// it from a throttled scroll listener. Each row only rebuilds when the
/// notifier value changes, and `ValueListenableBuilder` limits the rebuild
/// to that row.
class _BankRow extends StatefulWidget {
  final _Bank bank;
  final int? index;
  final ValueNotifier<int?>? centeredIndex;
  final bool highlighted;
  final bool showDivider;
  final VoidCallback onTap;
  const _BankRow({
    required this.bank,
    required this.onTap,
    this.index,
    this.centeredIndex,
    this.highlighted = false,
    this.showDivider = false,
  });

  @override
  State<_BankRow> createState() => _BankRowState();
}

class _BankRowState extends State<_BankRow> {
  bool _hovered = false;

  static const _activeTint = Color(0xFFE5E5E7);

  @override
  Widget build(BuildContext context) {
    final bank = widget.bank;
    final body = _buildRowBody(context, bank);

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
    final tinted = widget.highlighted || isCentered || _hovered
        ? _activeTint
        : null;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: MouseRegion(
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            cursor: SystemMouseCursors.click,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(28),
              child: InkWell(
                onTap: widget.onTap,
                borderRadius: BorderRadius.circular(28),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  curve: Curves.easeOut,
                  decoration: BoxDecoration(
                    color: tinted ?? Colors.transparent,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: body,
                ),
              ),
            ),
          ),
        ),
        if (widget.showDivider && !widget.highlighted)
          Padding(
            padding: const EdgeInsets.only(left: 72, right: 18),
            child: Container(
              height: 0.6,
              color: Colors.black.withValues(alpha: 0.06),
            ),
          ),
      ],
    );
  }

  Widget _buildRowBody(BuildContext context, _Bank bank) {
    return Row(
      children: [
        BankLogo(bankName: bank.name, bankCode: bank.code, size: 40),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            bank.name,
            style: AppTypography.subheading.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w500,
              color: Colors.black,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
//  Search pill
// ============================================================

class _FloatingSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onClear;
  final bool hasQuery;
  const _FloatingSearchBar({
    required this.controller,
    required this.focusNode,
    required this.onClear,
    required this.hasQuery,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () {
            if (hasQuery || focusNode.hasFocus) {
              onClear();
            } else {
              Navigator.of(context).maybePop();
            }
          },
          behavior: HitTestBehavior.opaque,
          child: _GlassShell(
            borderRadius: 28,
            height: 56,
            width: 56,
            child: Center(
              child: SvgPicture.asset(
                Assets.paySheet,
                width: 20,
                height: 20,
                fit: BoxFit.contain,
                colorFilter: ColorFilter.mode(Colors.black54, BlendMode.srcIn),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _GlassShell(
            borderRadius: 30,
            height: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    textInputAction: TextInputAction.search,
                    textAlign: TextAlign.center,
                    style: AppTypography.body.copyWith(
                      fontSize: 17,
                      color: Colors.black,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      isCollapsed: true,
                    ),
                  ),
                ),
                if (!hasQuery)
                  IgnorePointer(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: Colors.black.withValues(alpha: 0.55),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Search',
                          style: AppTypography.body.copyWith(
                            fontSize: 17,
                            color: Colors.black.withValues(alpha: 0.45),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _GlassShell extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final double height;
  final double? width;
  const _GlassShell({
    required this.child,
    required this.borderRadius,
    required this.height,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          height: height,
          width: width,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.7),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.6),
                blurRadius: 4,
                offset: const Offset(0, -1),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

// ============================================================
//  Bank ranking helpers
// ============================================================

List<BankSuggestion> rankBankSuggestions(Iterable<BankSuggestion> suggestions) {
  final ranked = suggestions.toList()
    ..sort((left, right) {
      final confidence = right.confidence.compareTo(left.confidence);
      if (confidence != 0) return confidence;
      return compareBankNamesByPopularity(left.bankName, right.bankName);
    });
  final seen = <String>{};
  return ranked
      .where((suggestion) => seen.add(suggestion.bankCode.trim()))
      .take(5)
      .toList(growable: false);
}

int compareBankNamesByPopularity(String left, String right) {
  final leftRank = bankPopularityRank(left);
  final rightRank = bankPopularityRank(right);
  final rank = leftRank.compareTo(rightRank);
  if (rank != 0) return rank;
  return left.toLowerCase().compareTo(right.toLowerCase());
}

int compareBanksForDisplay(
  String leftName,
  String leftCode,
  String rightName,
  String rightCode,
) {
  final leftHasLogo =
      BankLogoCatalog.find(
        bundledBankLogoRecords,
        bankName: leftName,
        bankCode: leftCode,
      )?.assetPath !=
      null;
  final rightHasLogo =
      BankLogoCatalog.find(
        bundledBankLogoRecords,
        bankName: rightName,
        bankCode: rightCode,
      )?.assetPath !=
      null;
  if (leftHasLogo != rightHasLogo) return leftHasLogo ? -1 : 1;
  return compareBankNamesByPopularity(leftName, rightName);
}

int bankPopularityRank(String bankName) {
  const popularBanks = [
    'access',
    'gtbank',
    'zenith',
    'uba',
    'firstbank',
    'opay',
    'moniepoint',
    'kuda',
    'palmpay',
    'fidelity',
    'stanbicibtc',
    'fcmb',
    'sterling',
    'wema',
    'union',
    'ecobank',
    'polaris',
    'providus',
  ];
  final normalized = _canonicalBankName(bankName);
  final index = popularBanks.indexOf(normalized);
  return index < 0 ? popularBanks.length : index;
}

String _canonicalBankName(String bankName) {
  final compact = bankName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  if (compact.contains('guarantytrust') || compact.contains('gtbank')) {
    return 'gtbank';
  }
  if (compact.contains('firstbank')) return 'firstbank';
  if (compact.contains('unitedbankforafrica') || compact == 'uba') return 'uba';
  if (compact.contains('firstcitymonument') || compact == 'fcmb') return 'fcmb';
  if (compact.contains('stanbicibtc')) return 'stanbicibtc';
  if (compact.contains('moniepoint')) return 'moniepoint';
  return compact.replaceAll(
    RegExp(r'(nigeria|plc|limited|ltd|microfinance|mfb|bank|digitalservices)'),
    '',
  );
}

_Logo _logoForName(String bankName) {
  final name = bankName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  if (name.contains('opay')) return _Logo.opay;
  if (name.contains('fcmb') || name.contains('firstcitymonument')) {
    return _Logo.fcmb;
  }
  if (name.contains('chase')) return _Logo.chase;
  if (name.contains('guarantytrust') || name.contains('gtbank')) {
    return _Logo.gtb;
  }
  if (name.contains('access')) return _Logo.access;
  if (name.contains('firstbank')) return _Logo.firstBank;
  if (name.contains('zenith')) return _Logo.zenith;
  if (name == 'uba' || name.contains('unitedbankforafrica')) return _Logo.uba;
  if (name.contains('kuda')) return _Logo.kuda;
  if (name.contains('wema')) return _Logo.wema;
  if (name.contains('sterling')) return _Logo.sterling;
  if (name.contains('palmpay')) return _Logo.palmpay;
  if (name.contains('moniepoint') || name.contains('moneypoint')) {
    return _Logo.moneypoint;
  }
  if (name.contains('stanbic')) return _Logo.stanbic;
  if (name.contains('unionbank')) return _Logo.union;
  return _Logo.generic;
}

enum _Logo {
  chase,
  opay,
  fcmb,
  gtb,
  access,
  firstBank,
  zenith,
  uba,
  kuda,
  wema,
  sterling,
  palmpay,
  moneypoint,
  stanbic,
  union,
  generic,
}

class _Bank {
  final String name;
  final _Logo logo;
  final String code;
  const _Bank(this.name, this.logo, {this.code = ''});
}
