import 'package:flutter/material.dart';

enum CashDropRewardType { data, cash, grocery, freeFees }

enum CashDropReceiverStyle { avatarPill, addHomeButton }

@immutable
class CashDropRewardConfig {
  final CashDropRewardType type;
  final String rewardTitle;
  final String rewardSubtitle;
  final String rewardMessage;
  final String receiverLabel;
  final String receiverName;
  final String? receiverImageUrl;
  final CashDropReceiverStyle receiverStyle;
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

  factory CashDropRewardConfig.data({
    String? avatarUrl,
    String? rewardTitle,
    String? rewardSubtitle,
    String? rewardMessage,
  }) => CashDropRewardConfig(
    type: CashDropRewardType.data,
    rewardTitle: rewardTitle ?? '2GB',
    rewardSubtitle: rewardSubtitle ?? 'To create new memories.',
    rewardMessage:
        rewardMessage ??
        'Magic could be next 😎\nKeep using CashDrop every day.',
    receiverLabel: 'Data sent to',
    receiverName: 'Magic',
    receiverImageUrl: avatarUrl,
    receiverStyle: CashDropReceiverStyle.avatarPill,
  );

  factory CashDropRewardConfig.cash({
    String? avatarUrl,
    String? rewardTitle,
    String? rewardSubtitle,
    String? rewardMessage,
  }) => CashDropRewardConfig(
    type: CashDropRewardType.cash,
    rewardTitle: rewardTitle ?? '\$2.3',
    rewardSubtitle: rewardSubtitle ?? 'Saved to Daily Bread.',
    rewardMessage:
        rewardMessage ?? 'Available when you\'re broke,\nstuck, or running 🤗',
    receiverLabel: 'Phone',
    receiverName: 'Magic',
    receiverImageUrl: avatarUrl,
    receiverStyle: CashDropReceiverStyle.avatarPill,
  );

  factory CashDropRewardConfig.grocery({
    required String rewardTitle,
    required String rewardSubtitle,
    String? rewardMessage,
  }) => CashDropRewardConfig(
    type: CashDropRewardType.grocery,
    rewardTitle: rewardTitle,
    rewardSubtitle: rewardSubtitle,
    rewardMessage:
        rewardMessage ??
        'We\'ll deliver to your home 🏡\nKeep using CashDrop every day.',
    receiverStyle: CashDropReceiverStyle.addHomeButton,
    addHomeLabel: 'Where do you live?',
  );

  factory CashDropRewardConfig.freeFees({
    String? avatarUrl,
    String? rewardTitle,
    String? rewardSubtitle,
    String? rewardMessage,
  }) => CashDropRewardConfig(
    type: CashDropRewardType.freeFees,
    rewardTitle: rewardTitle ?? '5 Fees',
    rewardSubtitle: rewardSubtitle ?? '5 Free Payments. Anywhere.',
    rewardMessage:
        rewardMessage ??
        'What is 250,000,000—2?\nKeep using CashDrop every day.',
    receiverLabel: 'Pay as',
    receiverName: 'Magic',
    receiverImageUrl: avatarUrl,
    receiverStyle: CashDropReceiverStyle.avatarPill,
  );
}
