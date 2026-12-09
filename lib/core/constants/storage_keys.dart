/// Hive box names and record keys. Bump a box's version suffix when its
/// record format changes incompatibly.
abstract final class StorageKeys {
  // Boxes
  static const watchlistsBox = 'watchlists_v1';
  static const walletBox = 'wallet_v1';
  static const holdingsBox = 'holdings_v1';
  static const ordersBox = 'orders_v1';
  static const settingsBox = 'settings_v1';

  // Settings box keys
  static const tickRate = 'ticks_per_second_per_stock';
  static const selectedWatchlistId = 'selected_watchlist_id';
  static const watchlistsSeeded = 'watchlists_seeded';

  // Wallet box keys
  static const balancePaise = 'balance_paise';
}
