import 'package:flutter/material.dart';

/// Which reward type this popup represents.
enum CashDropRewardType { data, cash, grocery, freeFees }

/// The bottom section variant.
enum CashDropReceiverStyle {
  /// Blue avatar + name pill (Data, Cash, Free Fees)
  avatarPill,

  /// White "Where do you live?" / "Add Home" button (Grocery)
  addHomeButton,
}

@immutable
class CashDropRewardConfig {
  final CashDropRewardType type;

  /// Big gradient headline, e.g. "2GB", "$2.3", "Rice", "5 Fees"
  final String rewardTitle;

  /// Bold subtitle, e.g. "To create new memories."
  final String rewardSubtitle;

  /// Roboto body text, e.g. "Magic could be next 😎 Keep using CashDrop every day."
  final String rewardMessage;

  /// Label rendered inside the avatar pill, e.g. "Data sent to", "Phone", "Pay as".
  /// Ignored when [receiverStyle] is [CashDropReceiverStyle.addHomeButton].
  final String receiverLabel;

  /// Name shown in the avatar pill, e.g. "Magic"
  final String receiverName;

  /// Optional avatar image URL for the pill
  final String? receiverImageUrl;

  /// Which bottom section to render
  final CashDropReceiverStyle receiverStyle;

  /// Optional label for the "Add Home" button (Grocery only)
  final String addHomeLabel;

  const CashDropRewardConfig({
    required this.type,
    required this.rewardTitle,
    required this.rewardSubtitle,
    required this.rewardMessage,
    this.receiverLabel = 'Data sent to',
    this.receiverName = 'Magic',
    this.receiverImageUrl,
    this.receiverStyle = CashDropReceiverStyle.avatarPill,
    this.addHomeLabel = 'Where do you live?',
  });

  // ─────────────────────────────────────────────────────────────
  // Factory presets — one per design file (5 templates total)
  // ─────────────────────────────────────────────────────────────

  /// CashDrop Data
  factory CashDropRewardConfig.data({String? avatarUrl}) =>
      CashDropRewardConfig(
        type: CashDropRewardType.data,
        rewardTitle: '2GB',
        rewardSubtitle: 'To create new memories.',
        rewardMessage: 'Magic could be next 😎\nKeep using CashDrop every day.',
        receiverLabel: 'Data sent to',
        receiverName: 'Magic',
        receiverImageUrl: avatarUrl,
        receiverStyle: CashDropReceiverStyle.avatarPill,
      );

  /// CashDrop Cash
  factory CashDropRewardConfig.cash({String? avatarUrl}) =>
      CashDropRewardConfig(
        type: CashDropRewardType.cash,
        rewardTitle: '\$2.3',
        rewardSubtitle: 'Saved to Daily Bread.',
        rewardMessage: 'Available when you\'re broke,\nstuck, or running 🤗',
        receiverLabel: 'Phone',
        receiverName: 'Magic',
        receiverImageUrl: avatarUrl,
        receiverStyle: CashDropReceiverStyle.avatarPill,
      );

  /// CashDrop Grocery — covers both "Rice" and "Nkwobi" variants.
  factory CashDropRewardConfig.grocery({
    required String rewardTitle, // 'Rice' or 'Nkwobi'
    required String
    rewardSubtitle, // 'For another day…' or 'For the Odogwu in you.'
  }) => CashDropRewardConfig(
    type: CashDropRewardType.grocery,
    rewardTitle: rewardTitle,
    rewardSubtitle: rewardSubtitle,
    rewardMessage:
        'We\'ll deliver to your home 🏡\nKeep using CashDrop every day.',
    receiverStyle: CashDropReceiverStyle.addHomeButton,
    addHomeLabel: 'Where do you live?',
  );

  /// CashDrop Free Fees
  factory CashDropRewardConfig.freeFees({String? avatarUrl}) =>
      CashDropRewardConfig(
        type: CashDropRewardType.freeFees,
        rewardTitle: '5 Fees',
        rewardSubtitle: '5 Free Payments. Anywhere.',
        rewardMessage: 'What is 250,000,000—2?\nKeep using CashDrop every day.',
        receiverLabel: 'Pay as',
        receiverName: 'Magic',
        receiverImageUrl: avatarUrl,
        receiverStyle: CashDropReceiverStyle.avatarPill,
      );
}
