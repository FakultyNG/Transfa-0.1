import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';

import '../../../core/constants/assets.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/mock_api/currency.dart';
import '../../../shared/widgets/animated_dotted_loader.dart';
import '../../../shared/widgets/transfa_logo.dart';
import '../../../data/models/bank.dart';
import '../../../data/models/transaction.dart';
import '../../../data/api/api_exception.dart';
import '../../../data/api/device_identity.dart';
import '../../../data/repositories/repositories.dart';
import '../../../core/utils/error_messages.dart';
import '../transfers/presentation/transfer_state.dart';
import '../transfers/presentation/choose_bank_screen.dart';
import '../transfers/presentation/recipient_picker_screen.dart';
import '../pop-ups/transfaDone_popup.dart';
import '../../shared/widgets/bank_logo.dart';
import '../transfers/presentation/receipt_screens.dart';
import 'insufficientMoneySheet.dart';
import 'singleAccountSheet.dart';

class PaySheet extends ConsumerStatefulWidget {
  final String amount;
  final AmountCurrency currency;
  final String memo;
  final Function(String) onMemoChanged;

  const PaySheet({
    super.key,
    required this.amount,
    required this.currency,
    required this.memo,
    required this.onMemoChanged,
  });

  @override
  ConsumerState<PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends ConsumerState<PaySheet> {
  final TextEditingController _memoController = TextEditingController();
  final TextEditingController _accountController = TextEditingController();

  String _selectedAccountNumber = '';
  String _selectedBank = '';
  final String _selectedBankLogo = '';
  final Color? _selectedBankGradient1 = null;
  final Color? _selectedBankGradient2 = null;
  String _selectedRecipientName = '';
  String? _selectedRecipientImage;

  Bank? _selectedBankModel;
  List<BankSuggestion> _suggestions = const [];
  TransferQuote? _quote;

  bool _loading = false;
  bool _isResolvingAccount = false;
  bool _isAuthorizing = false;

  bool _accountSheetOpen = false;
  String? _lastSuggestedAccount;

  bool get _isCashDrop => ref.read(transferDraftProvider).isCashDropTransfer;
  bool get _isBusy => _loading || _isResolvingAccount || _isAuthorizing;

  double get _totalAmount {
    final amount = double.tryParse(widget.amount.replaceAll(',', '')) ?? 0;
    return _quote?.total ?? amount;
  }

  double get _transactionFee => _quote?.fee ?? 0;

  @override
  void initState() {
    super.initState();
    _memoController.text = widget.memo;
    final draft = ref.read(transferDraftProvider);
    if (draft.isCashDropTransfer) {
      _accountController.text = draft.recipientAccount ?? '';
      _selectedAccountNumber = draft.recipientAccount ?? '';
      _selectedRecipientName = draft.recipientName ?? '';
      _selectedBank = 'CashDrop';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadCashDropQuote();
      });
    }
  }

  @override
  void dispose() {
    _memoController.dispose();
    _accountController.dispose();
    super.dispose();
  }

  void _onMemoChanged(String value) {
    widget.onMemoChanged(value);
  }

  Future<void> _accountChanged(String value) async {
    if (_isBusy) return;
    final account = value.replaceAll(RegExp(r'\D'), '');
    setState(() {
      _selectedAccountNumber = account;
      _selectedRecipientName = '';
      _selectedBank = '';
      _selectedBankModel = null;
      _quote = null;
    });
    if (account.length != 10) {
      _lastSuggestedAccount = null;
      if (_suggestions.isNotEmpty) setState(() => _suggestions = const []);
      return;
    }
    if (_lastSuggestedAccount == account) return;
    _lastSuggestedAccount = account;
    await _chooseLiveBank(accountNumber: account);
  }

  Future<void> _chooseLiveBank({String? accountNumber}) async {
    if (_isBusy) return;
    try {
      final result = await context.push<Map<String, dynamic>>(
        Routes.chooseBank,
        extra: ChooseBankArgs(
          suggestions: _suggestions,
          accountNumber: accountNumber ?? _selectedAccountNumber,
        ),
      );
      if (result == null || !mounted) return;
      final code = result['code']?.toString() ?? '';
      final name = result['name']?.toString() ?? '';
      if (code.isEmpty || name.isEmpty) return;
      final bank = Bank(code: code, name: name);
      setState(() {
        _selectedBankModel = bank;
        _selectedBank = bank.name;
        _quote = null;
      });
      if (_selectedAccountNumber.length == 10) await _loadQuote();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(userFacingError(error))));
      }
    }
  }

  Future<void> _chooseRecipient() async {
    if (_isBusy) return;
    final result = await context.push<RecipientPickerResult>(
      Routes.recipientPick,
      extra: RecipientPickerArgs(
        amount: widget.amount,
        currency: widget.currency,
        memo: _memoController.text,
        onMemoChanged: widget.onMemoChanged,
      ),
    );
    if (result == null || !mounted) return;
    _accountController.text = result.accountNumber;
    setState(() {
      _selectedAccountNumber = result.accountNumber;
      _selectedBank = result.bankName;
      _selectedBankModel = Bank(code: result.bankCode, name: result.bankName);
      _selectedRecipientName = result.name;
      _selectedRecipientImage = result.imageUrl;
      _suggestions = const [];
      _quote = null;
    });
    await _loadQuote();
  }

  Future<void> _loadQuote({bool showResolvedSheet = true}) async {
    final bank = _selectedBankModel;
    final amount = double.tryParse(widget.amount.replaceAll(',', '')) ?? 0;
    if (bank == null || _selectedAccountNumber.length != 10 || amount <= 0) {
      return;
    }
    setState(() {
      _loading = true;
      _isResolvingAccount = true;
    });
    try {
      final repository = ref.read(transferRepositoryProvider);
      final resolvedFuture = repository.resolveAccount(
        bankCode: bank.code,
        accountNumber: _selectedAccountNumber,
      );
      final quoteFuture = repository.quoteNgn(
        amount: amount,
        bankCode: bank.code,
        accountNumber: _selectedAccountNumber,
        narration: _memoController.text.trim().isEmpty
            ? 'TF Transfer'
            : _memoController.text.trim(),
      );
      final walletFuture = ref
          .read(walletProvider.future)
          .then<double?>(
            (wallet) => wallet.ngnBalance,
            onError: (_, _) => null,
          );
      final resolved = await resolvedFuture;
      final quote = await quoteFuture;
      final walletBalance = await walletFuture;
      if (!mounted) return;
      setState(() {
        _selectedRecipientName = resolved.accountName;
        _selectedRecipientImage = resolved.transfaUserMatched
            ? resolved.profileImageUrl
            : null;
        _selectedAccountNumber = resolved.accountNumber;
        _selectedBank = resolved.bankName;
        _selectedBankModel = Bank(
          code: resolved.bankCode,
          name: resolved.bankName,
        );
        _quote = quote;
        _isResolvingAccount = false;
        _loading = false;
      });
      if (showResolvedSheet) {
        await _showResolvedAccountSheet(resolved, quote, walletBalance);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(userFacingError(error))));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isResolvingAccount = false;
          _loading = false;
        });
      }
    }
  }

  Future<void> _confirmTransfer() async {
    if (_isBusy) return;
    if (_isCashDrop) {
      if (_quote == null) await _loadCashDropQuote();
      if (!mounted || _quote == null) return;
    } else {
      if (_quote == null) await _loadQuote(showResolvedSheet: false);
      if (!mounted || _quote == null || _selectedBankModel == null) return;
    }
    await _authorizeAndConfirm();
  }

  Future<void> _loadCashDropQuote() async {
    final draft = ref.read(transferDraftProvider);
    final phoneNumber = draft.recipientAccount;
    final amount = double.tryParse(widget.amount.replaceAll(',', '')) ?? 0;
    if (!_isCashDrop ||
        phoneNumber == null ||
        phoneNumber.isEmpty ||
        amount <= 0) {
      return;
    }
    setState(() {
      _loading = true;
      _isResolvingAccount = true;
    });
    try {
      final quote = await ref
          .read(transfaApiProvider)
          .quoteInternalTransfer(
            receiverPhoneNumber: phoneNumber,
            amount: amount,
            narration: _memoController.text.trim().isEmpty
                ? 'CashDrop payment'
                : _memoController.text.trim(),
          );
      if (mounted) setState(() => _quote = quote);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(userFacingError(error))));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isResolvingAccount = false;
          _loading = false;
        });
      }
    }
  }

  Future<void> _showResolvedAccountSheet(
    ResolvedBankAccount resolved,
    TransferQuote quote,
    double? walletBalance,
  ) async {
    if (_accountSheetOpen || !mounted) return;
    _accountSheetOpen = true;
    final confirm = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(45)),
      ),
      builder: (sheetContext) => SingleAccountSheet(
        amount: widget.amount,
        currencySymbol: widget.currency.symbol,
        memo: _memoController.text,
        recipientName: resolved.accountName,
        recipientImageUrl: resolved.transfaUserMatched
            ? resolved.profileImageUrl
            : null,
        accountNumber: resolved.accountNumber,
        bankName: resolved.bankName,
        bankCode: resolved.bankCode,
        userBalance: walletBalance,
        transactionFee: quote.fee,
        totalAmount: quote.total,
        allowBankChange: false,
        onMemoChanged: (value) {
          _memoController.text = value;
          widget.onMemoChanged(value);
        },
        onConfirm: () => Navigator.pop(sheetContext, true),
      ),
    );
    _accountSheetOpen = false;
    if (confirm == true && mounted) await _authorizeAndConfirm();
  }

  TransferDraft? _prepareTransferDraft() {
    if (_quote == null || (!_isCashDrop && _selectedBankModel == null)) {
      return null;
    }
    final amount = double.tryParse(widget.amount.replaceAll(',', '')) ?? 0;
    final draft = TransferDraft(
      currency: TxCurrency.ngn,
      amount: amount,
      recipientName: _selectedRecipientName,
      recipientAccount: _selectedAccountNumber,
      bankName: _selectedBank,
      bankCode: _selectedBankModel?.code,
      memo: _memoController.text.trim(),
      quote: _quote,
      isCashDropTransfer: _isCashDrop,
    );
    ref.read(transferDraftProvider.notifier).state = draft;
    return draft;
  }

  Future<void> _authorizeAndConfirm() async {
    if (_isBusy) return;
    final draft = _prepareTransferDraft();
    if (draft == null) return;

    setState(() {
      _loading = true;
      _isAuthorizing = true;
    });
    String? biometricDeviceId;
    try {
      final deviceId = await DeviceIdentity().getOrCreate();
      final serverStatus = await ref
          .read(deviceFeaturesRepositoryProvider)
          .biometricStatus();
      final localAuth = LocalAuthentication();
      final available = await localAuth.canCheckBiometrics;
      if (serverStatus.enabled && available) {
        final authenticated = await localAuth.authenticate(
          localizedReason: 'Authorize this Transfa payment',
          biometricOnly: true,
        );
        if (authenticated) biometricDeviceId = deviceId;
      }
    } catch (_) {
      // Unavailable or cancelled device authentication uses passcode instead.
    }

    if (!mounted) return;
    if (biometricDeviceId == null) {
      setState(() {
        _loading = false;
        _isAuthorizing = false;
      });
      final passcode = await context.push<String>(Routes.payPasscode);
      if (!mounted || passcode == null) return;
      setState(() {
        _loading = true;
        _isAuthorizing = true;
      });
      await _submitTransfer(draft, passcode: passcode);
    } else {
      await _submitTransfer(draft, biometricDeviceId: biometricDeviceId);
    }
  }

  Future<void> _submitTransfer(
    TransferDraft draft, {
    String? passcode,
    String? biometricDeviceId,
  }) async {
    try {
      final transaction = draft.isCashDropTransfer
          ? await ref
                .read(transfaApiProvider)
                .confirmInternalTransfer(
                  quoteId: draft.quote!.quoteId,
                  passcode: passcode,
                  biometricDeviceId: biometricDeviceId,
                  narration: draft.memo ?? 'CashDrop payment',
                )
          : await ref
                .read(transferRepositoryProvider)
                .confirm(
                  quote: draft.quote!,
                  passcode: passcode,
                  biometricDeviceId: biometricDeviceId,
                  recipientName: draft.recipientName!,
                  recipientAccount: draft.recipientAccount,
                  bankName: draft.bankName,
                  memo: draft.memo,
                );
      ref.invalidate(walletProvider);
      ref.invalidate(transactionsProvider);
      if (mounted) await _openTransferReceipt(transaction, draft);
    } catch (error) {
      if (!mounted) return;

      // ── Insufficient balance → show the dedicated sheet instead of the
      //    "failed" receipt + snackbar.
      if (_isInsufficientBalance(error)) {
        setState(() {
          _loading = false;
          _isAuthorizing = false;
        });
        await _showInsufficientBalanceSheet(draft);
        return;
      }

      // ── Every other error → existing failed receipt + snackbar.
      final quote = draft.quote!;
      final failed = AppTransaction(
        id: quote.quoteId,
        type: TxType.debit,
        status: TxStatus.failed,
        currency: quote.currency,
        amount: quote.amount,
        fee: quote.fee,
        totalDebit: quote.total,
        counterpartyName: draft.recipientName ?? 'Recipient',
        counterpartyAccount: draft.recipientAccount,
        bankName: draft.bankName,
        memo: draft.memo,
        createdAt: DateTime.now(),
      );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(userFacingError(error))));
      await _openTransferReceipt(failed, draft);
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _isAuthorizing = false;
        });
      }
    }
  }

  /// Detects the "insufficient balance" error from the API.
  bool _isInsufficientBalance(Object error) {
    if (error is! ApiException) return false;
    final code = (error.code ?? '').toUpperCase();
    if (code == 'INSUFFICIENT_BALANCE' ||
        code == 'INSUFFICIENT_FUNDS' ||
        code == 'WALLET_INSUFFICIENT_BALANCE') {
      return true;
    }
    final msg = error.message.toLowerCase();
    return msg.contains('insufficient') &&
        (msg.contains('balance') || msg.contains('fund'));
  }

  Future<void> _showInsufficientBalanceSheet(TransferDraft draft) async {
    final quote = draft.quote;
    if (quote == null) return;
    final amount = quote.amount;
    const stampDuty = 0.0;
    const disputeProtection = 0.0;

    final didAddMoney = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (sheetContext) => InsufficientMoneySheet(
        amount: amount.toStringAsFixed(2),
        currency: quote.currency == TxCurrency.usd
            ? AmountCurrency.usd
            : AmountCurrency.ngn,
        memo: draft.memo ?? '',
        recipientName: draft.recipientName ?? 'Recipient',
        accountNumber: draft.recipientAccount ?? '—',
        bankName: draft.bankName ?? '—',
        bankLogoAsset: '',
        transactionFee: quote.fee,
        stampDuty: stampDuty,
        disputeProtection: disputeProtection,
        onMemoChanged: (value) {
          ref.read(transferDraftProvider.notifier).state = draft.copyWith(
            memo: value,
          );
        },
      ),
    );

    if (didAddMoney == true && mounted) {
      // Sheet popped with `true` — the user tapped "Add Money". Close the
      // pay sheet and send them to the amount screen.
      if (mounted) {
        Navigator.of(context).pop();
        context.push(Routes.amount);
      }
    }
  }

  Future<void> _openTransferReceipt(
    AppTransaction transaction,
    TransferDraft draft,
  ) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    if (transaction.status == TxStatus.success) {
      await showDialog<void>(
        context: context,
        useRootNavigator: true,
        barrierDismissible: false,
        barrierColor: Colors.black.withValues(alpha: 0.6),
        builder: (_) => TransfaDonePopup(
          userName: draft.recipientName ?? transaction.counterpartyName,
          userImageUrl: _selectedRecipientImage,
          navigateToReceipt: false,
        ),
      );
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    ref.read(transferDraftProvider.notifier).state = const TransferDraft();
    await navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TransferReceiptScreen(
          transaction: transaction,
          recipientName: draft.recipientName ?? transaction.counterpartyName,
          accountNumber:
              draft.recipientAccount ?? transaction.counterpartyAccount ?? '—',
          bankName: draft.bankName ?? transaction.bankName ?? '—',
          memo: draft.memo ?? transaction.memo ?? '',
        ),
      ),
    );
  }

  // ── Icons ────────────────────────────────────────────────────

  Widget _getAccountIcon() {
    if (_selectedRecipientImage != null &&
        _selectedRecipientImage!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(35),
        child: Image.network(
          _selectedRecipientImage!,
          width: 30,
          height: 30,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) =>
              SvgPicture.asset(Assets.contacts, width: 26, height: 26),
        ),
      );
    } else {
      return SvgPicture.asset(Assets.contacts, width: 26, height: 26);
    }
  }

  String _getBankInitials(String bankName) {
    if (bankName.toLowerCase() == 'access bank') return 'AB';
    if (bankName.toLowerCase() == 'first bank') return 'FB';
    if (bankName.toLowerCase() == 'zenith bank') return 'ZB';
    if (bankName.toLowerCase() == 'union bank') return 'UB';
    if (bankName.toLowerCase() == 'stanbic ibtc') return 'SI';
    final words = bankName.split(' ');
    if (words.length >= 2) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    }
    return bankName.substring(0, 1).toUpperCase();
  }

  (Color?, Color?) _getBankGradientsForName(String bankName) {
    switch (bankName.toLowerCase()) {
      case 'opay':
        return (const Color(0xFFFFFFFF), const Color(0xFFFFFFFF));
      case 'fcmb':
        return (const Color(0xFF5C2684), const Color(0xFF5C2684));
      case 'chase':
        return (const Color(0xFFFFFFFF), const Color(0xFFFFFFFF));
      case 'gtbank':
        return (const Color(0xFFE85A1F), const Color(0xFFE85A1F));
      case 'access bank':
        return (const Color(0xFFEF3E33), const Color(0xFFEF3E33));
      case 'first bank':
        return (const Color(0xFF003B71), const Color(0xFF003B71));
      case 'zenith bank':
        return (const Color(0xFFE60012), const Color(0xFFE60012));
      case 'uba':
        return (const Color(0xFFCC0000), const Color(0xFFCC0000));
      case 'kuda':
        return (const Color(0xFF40196D), const Color(0xFF40196D));
      case 'wema bank':
        return (const Color(0xFF6F2C91), const Color(0xFF6F2C91));
      case 'sterling bank':
        return (const Color(0xFFD8232A), const Color(0xFFD8232A));
      case 'palmpay':
        return (const Color(0xFF6238FB), const Color(0xFF6238FB));
      case 'moneypoint':
        return (const Color(0xFF0357EE), const Color(0xFF0357EE));
      case 'stanbic ibtc':
        return (const Color(0xFF0033A0), const Color(0xFF0033A0));
      case 'union bank':
        return (const Color(0xFF003E7E), const Color(0xFF003E7E));
      default:
        return (null, null);
    }
  }

  Widget _getBankIcon() {
    if (_selectedBank.isNotEmpty) {
      if (_selectedBankLogo.isNotEmpty) {
        if (_selectedBankLogo.contains('.svg')) {
          return SvgPicture.asset(_selectedBankLogo, width: 22, height: 22);
        } else {
          return Image.asset(
            _selectedBankLogo,
            width: 22,
            height: 22,
            fit: BoxFit.contain,
          );
        }
      } else {
        final initials = _getBankInitials(_selectedBank);
        final gradients = _getBankGradientsForName(_selectedBank);
        final color1 = gradients.$1 ?? const Color(0xFF07B826);
        final color2 = gradients.$2 ?? const Color(0xFF4EE659);

        return Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color1, color2],
            ),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            initials,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      }
    }
    return Container(
      width: 22,
      height: 22,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF07B826), Color(0xFF4EE659)],
        ),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: SvgPicture.asset(
        Assets.bank,
        width: 12,
        height: 12,
        colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: (MediaQuery.of(context).size.height * 0.7),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFCFCFB).withValues(alpha: 0.5),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(45),
          topRight: Radius.circular(45),
        ),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(45),
          topRight: Radius.circular(45),
        ),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Material(
            color: Colors.transparent,
            child: Stack(
              children: [
                AbsorbPointer(
                  absorbing: _isBusy,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.black,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: const TransfaMark(size: 16, white: true),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'Transfa',
                                style: TextStyle(
                                  fontFamily: 'Roboto',
                                  fontWeight: FontWeight.w500,
                                  fontSize: 24,
                                  letterSpacing: 0.02,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                            const SizedBox(width: 40, height: 40),
                          ],
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            children: [
                              Container(
                                height: 62,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFCFCFB),
                                  borderRadius: BorderRadius.circular(35),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    const Text(
                                      'To:',
                                      style: TextStyle(
                                        fontFamily: 'Roboto',
                                        fontWeight: FontWeight.w400,
                                        fontSize: 17,
                                        letterSpacing: 0.02,
                                        color: Color(0xFF8A8A8C),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: TextField(
                                        controller: _accountController,
                                        keyboardType: TextInputType.number,
                                        maxLength: _isCashDrop ? 15 : 10,
                                        inputFormatters: [
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                        ],
                                        onChanged: _isCashDrop
                                            ? null
                                            : _accountChanged,
                                        readOnly: _isCashDrop,
                                        style: const TextStyle(
                                          fontFamily: 'Roboto',
                                          fontWeight: FontWeight.w400,
                                          fontSize: 17,
                                          letterSpacing: 0.02,
                                          color: Colors.black,
                                        ),
                                        decoration: InputDecoration(
                                          counterText: '',
                                          hintText: _isCashDrop
                                              ? 'Transfer phone number...'
                                              : 'Account number...',
                                          border: InputBorder.none,
                                          isDense: true,
                                        ),
                                      ),
                                    ),
                                    GestureDetector(
                                      key: const Key(
                                        'pay-sheet-recipient-picker',
                                      ),
                                      onTap: _chooseRecipient,
                                      child: SizedBox(
                                        width: 30,
                                        height: 30,
                                        child: SvgPicture.asset(
                                          Assets.AccountName,
                                          height: 30,
                                          width: 30,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),

                              if (!_isCashDrop)
                                GestureDetector(
                                  onTap: _chooseLiveBank,
                                  child: Opacity(
                                    opacity: _isResolvingAccount ? 0.7 : 1.0,
                                    child: Container(
                                      height: 62,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFCFCFB),
                                        borderRadius: BorderRadius.circular(35),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          if (_selectedBank.isNotEmpty)
                                            BankLogo(
                                              bankName: _selectedBank,
                                              bankCode:
                                                  _selectedBankModel?.code,
                                              size: 30,
                                            )
                                          else
                                            Container(
                                              width: 30,
                                              height: 30,
                                              decoration: BoxDecoration(
                                                gradient:
                                                    _selectedBank.isNotEmpty
                                                    ? LinearGradient(
                                                        begin:
                                                            Alignment.topCenter,
                                                        end: Alignment
                                                            .bottomCenter,
                                                        colors: [
                                                          _selectedBankGradient1 ??
                                                              const Color(
                                                                0xFFFFFFFF,
                                                              ),
                                                          _selectedBankGradient2 ??
                                                              const Color(
                                                                0xFFFFFFFF,
                                                              ),
                                                        ],
                                                      )
                                                    : const LinearGradient(
                                                        begin:
                                                            Alignment.topCenter,
                                                        end: Alignment
                                                            .bottomCenter,
                                                        colors: [
                                                          Color(0xFF07B826),
                                                          Color(0xFF4EE659),
                                                        ],
                                                      ),
                                                borderRadius:
                                                    BorderRadius.circular(35),
                                              ),
                                              alignment: Alignment.center,
                                              child: _getBankIcon(),
                                            ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              _selectedBank.isEmpty
                                                  ? 'Bank Center'
                                                  : _selectedBank,
                                              style: TextStyle(
                                                fontFamily: 'Roboto',
                                                fontWeight: FontWeight.w400,
                                                fontSize: 17,
                                                letterSpacing: 0.02,
                                                color: _selectedBank.isEmpty
                                                    ? const Color(0xFF8A8A8C)
                                                    : Colors.black,
                                              ),
                                            ),
                                          ),
                                          SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: _isResolvingAccount
                                                ? const AnimatedDottedLoader(
                                                    dotCount: 8,
                                                    radius: 10,
                                                    dotSize: 3,
                                                    activeColor: Color(
                                                      0xFF07B826,
                                                    ),
                                                    animationDuration: Duration(
                                                      milliseconds: 900,
                                                    ),
                                                  )
                                                : SvgPicture.asset(
                                                    Assets.context,
                                                    width: 12,
                                                    height: 16,
                                                  ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 20),

                              Container(
                                height: 105,
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFCFCFB),
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Send',
                                      style: TextStyle(
                                        fontFamily: 'Roboto',
                                        fontWeight: FontWeight.w400,
                                        fontSize: 17,
                                        letterSpacing: 0.02,
                                        color: Color(0xFF8A8A8C),
                                      ),
                                    ),
                                    RichText(
                                      text: TextSpan(
                                        children: [
                                          TextSpan(
                                            text:
                                                '${widget.currency.symbol}${widget.amount}',
                                            style: AppTypography.displayLarge
                                                .copyWith(
                                                  color: Colors.black,
                                                  fontSize: 30,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),

                              Container(
                                height: 62,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFCFCFB),
                                  borderRadius: BorderRadius.circular(35),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 30,
                                      height: 30,
                                      child: SvgPicture.asset(Assets.memo),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 16,
                                        ),
                                        child: TextField(
                                          controller: _memoController,
                                          onChanged: _onMemoChanged,
                                          textAlignVertical:
                                              TextAlignVertical.center,
                                          style: const TextStyle(
                                            fontFamily: 'Roboto',
                                            fontWeight: FontWeight.w400,
                                            fontSize: 17,
                                            letterSpacing: 0.02,
                                            color: Colors.black,
                                          ),
                                          decoration: const InputDecoration(
                                            hintText:
                                                "Message: What's the money for?",
                                            hintStyle: TextStyle(
                                              fontFamily: 'Roboto',
                                              fontWeight: FontWeight.w400,
                                              fontSize: 17,
                                              letterSpacing: 0.02,
                                              color: Color(0xFF8A8A8C),
                                            ),
                                            border: InputBorder.none,
                                            isDense: true,
                                            contentPadding: EdgeInsets.zero,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),

                              Container(
                                height: 62,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFCFCFB),
                                  borderRadius: BorderRadius.circular(35),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: Colors.black,
                                        borderRadius: BorderRadius.circular(35),
                                      ),
                                      alignment: Alignment.center,
                                      child: const TransfaMark(
                                        size: 12,
                                        white: true,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: RichText(
                                        text: TextSpan(
                                          children: [
                                            TextSpan(
                                              text:
                                                  '${widget.currency.symbol}${(ref.watch(walletProvider).valueOrNull?.ngnBalance ?? 0).toStringAsFixed(0)}',
                                              style: AppTypography.body
                                                  .copyWith(
                                                    color: Colors.grey,
                                                    fontSize: 17,
                                                    fontWeight: FontWeight.w300,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),

                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFCFCFB),
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Column(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        children: [
                                          const Expanded(
                                            child: Text(
                                              'Transaction Fee',
                                              style: TextStyle(
                                                fontFamily: 'Roboto',
                                                fontWeight: FontWeight.w400,
                                                fontSize: 17,
                                                letterSpacing: 0.02,
                                                color: Color(0xFF8A8A8C),
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '${widget.currency.symbol}${_transactionFee.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                              fontFamily: 'Roboto',
                                              fontWeight: FontWeight.w400,
                                              fontSize: 17,
                                              letterSpacing: 0.02,
                                              color: Colors.black,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Divider(
                                      height: 1,
                                      color: Color(0xFFF0F0F0),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        children: [
                                          const Expanded(
                                            child: Text(
                                              'Total',
                                              style: TextStyle(
                                                fontFamily: 'Roboto',
                                                fontWeight: FontWeight.w500,
                                                fontSize: 17,
                                                letterSpacing: 0.02,
                                                color: Colors.black,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '${widget.currency.symbol}${_totalAmount.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                              fontFamily: 'Roboto',
                                              fontWeight: FontWeight.w500,
                                              fontSize: 17,
                                              letterSpacing: 0.02,
                                              color: Colors.black,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),

                              GestureDetector(
                                onTap: _isBusy ? null : _confirmTransfer,
                                child: Container(
                                  width: double.infinity,
                                  height: 150,
                                  padding: const EdgeInsets.all(30),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (_isBusy)
                                        const SizedBox(
                                          width: 58,
                                          height: 58,
                                          child: Center(
                                            child: AnimatedDottedLoader(
                                              dotCount: 8,
                                              radius: 20,
                                              dotSize: 4,
                                              activeColor: Color(0xFF07B826),
                                              animationDuration: Duration(
                                                milliseconds: 900,
                                              ),
                                            ),
                                          ),
                                        )
                                      else
                                        Container(
                                          width: 58,
                                          height: 58,
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                              color: Colors.black.withValues(
                                                alpha: 0.3,
                                              ),
                                              width: 3,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              58,
                                            ),
                                          ),
                                        ),
                                      const SizedBox(height: 6),
                                      Text(
                                        _isBusy
                                            ? 'Please wait…'
                                            : 'Touch to Confirm',
                                        style: const TextStyle(
                                          fontFamily: 'Roboto',
                                          fontWeight: FontWeight.w400,
                                          fontSize: 17,
                                          letterSpacing: 0.02,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCFCFB).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(35),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
