class DailyBreadGift {
  const DailyBreadGift({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.status,
    required this.amount,
    this.currency,
    this.unit,
    this.opened = false,
    this.thumbnailUrl,
    this.createdAt,
    this.metadata,
    this.residenceSnapshot,
    this.addressConfirmedAt,
    this.openedAt,
  });

  factory DailyBreadGift.fromJson(Map<String, dynamic> json) => DailyBreadGift(
    id: (json['id'] ?? '').toString(),
    type: (json['type'] ?? 'cash').toString(),
    title: (json['title'] ?? '').toString(),
    subtitle: (json['subtitle'] ?? '').toString(),
    description: (json['description'] ?? '').toString(),
    status: (json['status'] ?? 'available').toString(),
    amount: (json['amount'] as num?)?.toDouble() ?? 0,
    currency: json['currency']?.toString(),
    unit: json['unit']?.toString(),
    opened: json['openedAt'] != null,
    thumbnailUrl: json['thumbnailUrl']?.toString(),
    createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
    metadata: json['metadata'] is Map
        ? Map<String, dynamic>.from(json['metadata'] as Map)
        : null,
    residenceSnapshot: json['residenceSnapshot'] is Map
        ? Map<String, dynamic>.from(json['residenceSnapshot'] as Map)
        : null,
    addressConfirmedAt: DateTime.tryParse(
      (json['addressConfirmedAt'] ?? '').toString(),
    ),
    openedAt: DateTime.tryParse((json['openedAt'] ?? '').toString()),
  );

  final String id;
  final String type;
  final String title;
  final String subtitle;
  final String description;
  final String status;
  final double amount;
  final String? currency;
  final String? unit;
  final bool opened;
  final String? thumbnailUrl;
  final DateTime? createdAt;
  final Map<String, dynamic>? metadata;
  final Map<String, dynamic>? residenceSnapshot;
  final DateTime? addressConfirmedAt;
  final DateTime? openedAt;
}

class DailyBreadSection {
  const DailyBreadSection({
    required this.count,
    required this.items,
    this.balance = 0,
    this.remaining = 0,
  });

  factory DailyBreadSection.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map((e) => DailyBreadGift.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : <DailyBreadGift>[];
    return DailyBreadSection(
      count: (json['count'] as num?)?.toInt() ?? items.length,
      items: items,
      balance: (json['balance'] as num?)?.toDouble() ?? 0,
      remaining: (json['remaining'] as num?)?.toInt() ?? 0,
    );
  }

  final int count;
  final List<DailyBreadGift> items;
  final double balance;
  final int remaining;
}

class DailyBreadCashBread {
  const DailyBreadCashBread({
    required this.walletId,
    required this.balance,
    required this.currency,
    required this.status,
    required this.threshold,
  });

  factory DailyBreadCashBread.fromJson(Map<String, dynamic> json) =>
      DailyBreadCashBread(
        walletId: (json['walletId'] ?? '').toString(),
        balance: (json['balance'] as num?)?.toDouble() ?? 0,
        currency: (json['currency'] ?? 'NGN').toString(),
        status: (json['status'] ?? 'active').toString(),
        threshold: (json['threshold'] as num?)?.toDouble() ?? 5000,
      );

  final String walletId;
  final double balance;
  final String currency;
  final String status;
  final double threshold;

  bool get isActive => status == 'active';
}

class DailyBreadResidence {
  const DailyBreadResidence({required this.exists, this.id});

  factory DailyBreadResidence.fromJson(Map<String, dynamic> json) =>
      DailyBreadResidence(
        exists: json['exists'] == true,
        id: json['id']?.toString(),
      );

  final bool exists;
  final String? id;
}

class DailyBread {
  const DailyBread({
    required this.residence,
    required this.cashBread,
    required this.items,
    required this.grocery,
    required this.cash,
    required this.data,
    required this.fees,
  });

  factory DailyBread.fromJson(Map<String, dynamic> json) {
    final sections = (json['sections'] is Map)
        ? Map<String, dynamic>.from(json['sections'] as Map)
        : <String, dynamic>{};
    DailyBreadSection section(String key) {
      final raw = sections[key];
      if (raw is Map) {
        return DailyBreadSection.fromJson(Map<String, dynamic>.from(raw));
      }
      return const DailyBreadSection(count: 0, items: []);
    }

    final rawItems = json['items'];
    return DailyBread(
      residence: json['residence'] is Map
          ? DailyBreadResidence.fromJson(
              Map<String, dynamic>.from(json['residence'] as Map),
            )
          : const DailyBreadResidence(exists: false),
      cashBread: json['cashBread'] is Map
          ? DailyBreadCashBread.fromJson(
              Map<String, dynamic>.from(json['cashBread'] as Map),
            )
          : const DailyBreadCashBread(
              walletId: '',
              balance: 0,
              currency: 'NGN',
              status: 'inactive',
              threshold: 5000,
            ),
      items: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (e) => DailyBreadGift.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const <DailyBreadGift>[],
      grocery: section('grocery'),
      cash: section('cash'),
      data: section('data'),
      fees: section('fees'),
    );
  }

  final DailyBreadResidence residence;
  final DailyBreadCashBread cashBread;
  final List<DailyBreadGift> items;
  final DailyBreadSection grocery;
  final DailyBreadSection cash;
  final DailyBreadSection data;
  final DailyBreadSection fees;
}

class DataPlan {
  const DataPlan({
    required this.id,
    required this.code,
    required this.name,
    required this.sizeMb,
    required this.validityDays,
    required this.network,
    required this.provider,
    required this.isActive,
  });

  factory DataPlan.fromJson(Map<String, dynamic> json) => DataPlan(
    id: (json['id'] ?? '').toString(),
    code: (json['code'] ?? '').toString(),
    name: (json['name'] ?? '').toString(),
    sizeMb: (json['sizeMb'] as num?)?.toInt() ?? 0,
    validityDays: (json['validityDays'] as num?)?.toInt() ?? 0,
    network: (json['network'] ?? 'all').toString(),
    provider: (json['provider'] ?? '').toString(),
    isActive: json['isActive'] == true,
  );

  final String id;
  final String code;
  final String name;
  final int sizeMb;
  final int validityDays;
  final String network;
  final String provider;
  final bool isActive;
}
