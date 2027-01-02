import 'package:flutter/widgets.dart';

import 'icon_catalog.dart';

class AppIcons {
  AppIcons._();

  static const fallbackKey = 'circle-help';

  static final Map<String, IconCatalogEntry> _entries = {
    for (final entry in iconCatalog) entry.key: entry,
  };

  static const Map<String, String> _legacyAliases = {
    'food': 'utensils',
    'restaurant': 'utensils',
    'meal': 'utensils',
    'groceries': 'shopping-basket',
    'shoppingbag': 'shopping-bag',
    'transport': 'car',
    'vehicle': 'car',
    'home': 'house',
    'electricity': 'lightbulb',
    'water': 'droplets',
    'gas': 'flame',
    'health': 'heart-pulse',
    'medical': 'heart-pulse',
    'salary': 'wallet',
    'business': 'briefcase-business',
    'freelance': 'laptop',
    'interest': 'chart-line',
    'gift': 'gift',
    'travel': 'plane',
    'education': 'graduation-cap',
    'bills': 'receipt',
    'internet': 'wifi',
    'bank': 'landmark',
    'card': 'credit-card',
    'walletcards': 'wallet',
    'cash': 'banknote',
    'mobile': 'smartphone',
    'upi': 'smartphone',
    'transfer': 'arrow-left-right',
    'category': 'tag',
    'payments': 'credit-card',
    'payment': 'credit-card',
    'other': fallbackKey,
    'none': fallbackKey,
    'others': fallbackKey,
    'badgedollar': 'badge-percent',
    'tools': 'wrench',
    'building': 'building-2',
    'building2': 'building-2',
    'shoppingbasket': 'shopping-basket',
    'shoppingcart': 'shopping-cart',
    'heartpulse': 'heart-pulse',
    'briefcasebusiness': 'briefcase-business',
    'creditcard': 'credit-card',
    'chartline': 'chart-line',
    'chartnoaxescombined': 'chart-no-axes-combined',
    'piggybank': 'piggy-bank',
    'housing': 'house',
    'utilities': 'receipt',
    'houseplug': 'lightbulb',
    'gadgets': 'laptop',
    'television': 'tv',
    'soup': 'cooking-pot',
    'dress': 'shirt',
    'entertainment': 'clapperboard',
    'shopping': 'shopping-bag',
    'rental': 'building-2',
    'savings': 'piggy-bank',
    'investments': 'chart-no-axes-combined',
    'wallet': 'wallet',
    'banknote': 'banknote',
    'parking': 'parking-circle',
    'insurance': 'shield-check',
    'certificate': 'certificate',
  };

  static String canonicalKey(String? value) {
    final normalized = _normalize(value);
    if (_entries.containsKey(normalized)) return normalized;
    return _legacyAliases[normalized] ?? fallbackKey;
  }

  static IconData iconData(String? value) =>
      _entries[canonicalKey(value)]?.icon ?? _entries[fallbackKey]!.icon;

  static String labelFor(String? value) =>
      _entries[canonicalKey(value)]?.name ?? 'Other';

  static List<IconCatalogEntry> search(String query, {String? group}) {
    final normalizedQuery = query.trim().toLowerCase();
    return iconCatalog
        .where((entry) {
          final matchesGroup = group == null || entry.groups.contains(group);
          return matchesGroup &&
              (normalizedQuery.isEmpty ||
                  entry.searchText.contains(normalizedQuery));
        })
        .toList(growable: false);
  }

  static String defaultForCategory(String name, {String? type}) {
    final normalized = name.trim().toLowerCase();
    if (normalized.contains('grocer')) return 'shopping-basket';
    if (normalized.contains('food') || normalized.contains('dining')) {
      return 'utensils';
    }
    if (normalized.contains('transport')) return 'car';
    if (normalized.contains('travel')) return 'plane';
    if (normalized.contains('home') || normalized.contains('rent')) {
      return 'house';
    }
    if (normalized.contains('health') || normalized.contains('medical')) {
      return 'heart-pulse';
    }
    if (normalized.contains('bill') || normalized.contains('utilit')) {
      return 'receipt';
    }
    if (normalized.contains('education')) return 'graduation-cap';
    if (normalized.contains('gift')) return 'gift';
    if (normalized.contains('business')) return 'briefcase-business';
    if (normalized.contains('freelance')) return 'laptop';
    if (normalized.contains('interest') || normalized.contains('investment')) {
      return 'chart-line';
    }
    if (normalized.contains('other')) return fallbackKey;
    if (normalized.contains('salary') ||
        normalized.contains('income') ||
        type == 'income') {
      return 'wallet';
    }
    return 'tag';
  }

  static String defaultForSubcategory(String name) {
    final normalized = name.trim().toLowerCase();
    if (normalized.contains('food') ||
        normalized.contains('restaurant') ||
        normalized.contains('takeout')) {
      if (normalized.contains('takeout')) return 'shopping-bag';
      return 'utensils';
    }
    if (normalized.contains('grocer') || normalized.contains('dairy')) {
      return 'shopping-basket';
    }
    if (normalized.contains('household')) return 'shopping-bag';
    if (normalized.contains('transport') || normalized.contains('fuel')) {
      return 'car';
    }
    if (normalized.contains('transit')) return 'train';
    if (normalized.contains('home') || normalized.contains('rent')) {
      return 'house';
    }
    if (normalized.contains('electric')) return 'lightbulb';
    if (normalized.contains('water')) return 'droplets';
    if (normalized.contains('internet')) return 'wifi';
    if (normalized.contains('pharmacy')) return 'pill';
    if (normalized.contains('hospital')) return 'hospital';
    if (normalized.contains('health') || normalized.contains('medical')) {
      return 'heart-pulse';
    }
    if (normalized.contains('education')) return 'book';
    if (normalized.contains('gift')) return 'gift';
    if (normalized.contains('travel')) return 'plane';
    if (normalized.contains('salary')) return 'wallet';
    if (normalized.contains('bonus')) return 'badge-percent';
    if (normalized.contains('revenue')) return 'briefcase-business';
    if (normalized.contains('client payment')) return 'banknote';
    if (normalized.contains('project')) return 'laptop';
    if (normalized.contains('interest')) return 'chart-line';
    if (normalized.contains('received')) return 'gift';
    if (normalized.contains('family')) return 'house';
    return 'coffee';
  }

  static String defaultForPaymentType(String name) {
    final normalized = name.toLowerCase();
    if (normalized.contains('cash')) return 'banknote';
    if (normalized.contains('upi') || normalized.contains('mobile')) {
      return 'smartphone';
    }
    if (normalized.contains('card')) return 'credit-card';
    if (normalized.contains('bank') || normalized.contains('transfer')) {
      return 'landmark';
    }
    return 'wallet';
  }

  static String defaultForAccountType(String type) =>
      switch (type.toLowerCase()) {
        'cash' => 'banknote',
        'bank' => 'landmark',
        'creditcard' || 'credit_card' || 'card' => 'credit-card',
        'savings' => 'piggy-bank',
        'investment' || 'investments' => 'chart-no-axes-combined',
        _ => 'wallet',
      };

  static String _normalize(String? value) =>
      value?.trim().toLowerCase().replaceAll('_', '-').replaceAll(' ', '-') ??
      '';
}
