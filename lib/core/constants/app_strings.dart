/// Every user-facing string, grouped by screen. Parameterised strings are
/// static functions. Keeping copy here makes it reviewable in one place and
/// ready for localisation.
abstract final class AppStrings {
  static const appName = 'Trade 021';

  // ── Common ──────────────────────────────────────────────────────────────
  static const cancel = 'Cancel';
  static const save = 'Save';
  static const delete = 'Delete';
  static const done = 'Done';
  static const retry = 'Retry';
  static const undo = 'UNDO';
  static const placeholder = '—';
  static const pageNotFound = 'Page not found';

  // ── Navigation ──────────────────────────────────────────────────────────
  static const navWatchlist = 'Watchlist';
  static const navMarkets = 'Markets';
  static const navHoldings = 'Holdings';
  static const navOrders = 'Orders';

  // ── Markets ─────────────────────────────────────────────────────────────
  static const marketsTitle = 'Markets';
  static const feedSettingsTooltip = 'Feed settings';
  static const feedTickRateTitle = 'Feed tick rate';
  static const feedRunning = 'Feed running';
  static const feedPaused = 'PAUSED';
  static String feedLive(int rate) => 'LIVE · $rate/s';
  static String tickRateChip(int rate) => '$rate/s';
  static String tickRateSummary(int perStock, int overall) =>
      '$perStock ticks/sec per stock ≈ $overall ticks/sec overall';

  /// Day change with percentage: `+12.35 (+0.42%)`.
  static String changeWithPercent(String change, String percent) =>
      '$change ($percent)';

  // ── Watchlist ───────────────────────────────────────────────────────────
  static const watchlistTitle = 'Watchlist';
  static const starterWatchlistName = 'My Watchlist';
  static const addStocks = 'Add stocks';
  static const newWatchlist = 'New watchlist';
  static const newChip = 'New';
  static const rename = 'Rename';
  static const renameWatchlist = 'Rename watchlist';
  static const watchlistNameLabel = 'Name';
  static const noWatchlists = 'No watchlists';
  static const noWatchlistsMessage = 'Create a watchlist to track stocks.';
  static const loadWatchlistsFailed = 'Could not load watchlists';
  static const emptyWatchlistMessage =
      'Add stocks to see their live prices here.';
  static const emptyWatchlistOnDelete = 'This watchlist is empty.';
  static String watchlistChip(String name, int count) => '$name ($count)';
  static String emptyWatchlistTitle(String name) => '$name is empty';
  static String deleteWatchlistTitle(String name) => 'Delete "$name"?';
  static String deleteWatchlistMessage(int count) =>
      'Its $count stock(s) will be removed from this list. '
      'Holdings are not affected.';
  static const watchlistEditHint =
      'Hold a row or drag ≡ to reorder · swipe left to remove';
  static String reorderSymbol(String symbol) => 'Reorder $symbol';
  static String symbolRemoved(String symbol, String list) =>
      '$symbol removed from $list';
  static String addTo(String list) => 'Add to $list';
  static String countOf(int part, int total) => '$part/$total';

  // Watchlist validation
  static const nameEmpty = 'Name cannot be empty';
  static const nameInvalidChars =
      "Use letters, numbers, spaces and & - _ . ' ( ) / only";
  static String nameTooLong(int max) => 'Name must be at most $max characters';
  static String nameExists(String name) =>
      'A watchlist named "$name" already exists';
  static String tooManyWatchlists(int max) =>
      'You can have at most $max watchlists';
  static const watchlistNotFound = 'Watchlist not found';
  static String unknownStock(String symbol) => 'Unknown stock $symbol';

  // ── Order ticket ────────────────────────────────────────────────────────
  static const orderTitle = 'Order';
  static const buy = 'BUY';
  static const sell = 'SELL';
  static const max = 'MAX';
  static const quantityLabel = 'Quantity (shares)';
  static const decrease = 'Decrease';
  static const increase = 'Increase';
  static const marketPriceLtp = 'Market price (LTP)';
  static const orderValue = 'Order value';
  static const availableBalance = 'Available balance';
  static const sharesHeld = 'Shares held';
  static const balanceAfterBuy = 'Balance after buy';
  static const balanceAfterSell = 'Balance after sell';
  static const marketOrderNote =
      'Market order · fills at the live price at the moment you submit.';
  static const instrumentUnavailable =
      'This instrument is not available for trading.';
  static const orderFailedGeneric =
      'Order could not be placed. Please try again.';
  static String unknownStockTitle(String symbol) => 'Unknown stock "$symbol"';
  static String maxQuantityHelper(String max) => 'Max $max';
  static String submitLabel(String side, String quantity) =>
      '$side $quantity @ MARKET';

  // Order validation
  static const enterQuantity = 'Enter a quantity';
  static const quantityPositive = 'Quantity must be greater than 0';
  static const quantityWhole = 'Quantity must be a whole number of shares';
  static const quantityInvalid = 'Enter a valid number';
  static const invalidQuantity = 'Invalid quantity';
  static String quantityMax(String max) => 'Maximum $max shares per order';
  static String insufficientFunds(String value, String balance) =>
      'Order value $value exceeds available balance $balance';
  static String noHolding(String symbol) => "You don't hold any $symbol";
  static String holdOnly(String quantity, int held, String symbol) =>
      'You hold only $quantity share${held == 1 ? '' : 's'} of $symbol';
  static String unknownSymbol(String symbol) => 'Unknown symbol $symbol';
  static String noLivePrice(String symbol) => 'No live price for $symbol';
  static const balanceNegative = 'Balance cannot be negative';

  // ── Confirmation ────────────────────────────────────────────────────────
  static const orderExecuted = 'Order executed';
  static const orderNotFound = 'Order not found';
  static const price = 'Price';
  static const quantity = 'Quantity';
  static const realisedPnl = 'Realised P&L';
  static const balanceAfter = 'Balance after';
  static const time = 'Time';
  static const orderId = 'Order ID';
  static String orderHeadline(String side, String quantity, String symbol) =>
      '$side $quantity $symbol';
  static String filledAt(String price) => 'Filled at $price';

  // ── Orders ──────────────────────────────────────────────────────────────
  static const ordersTitle = 'Orders';
  static const noOrders = 'No orders yet';
  static const noOrdersMessage =
      'Orders you place from the ticket appear here.';
  static String orderLine(String qty, String price, String time) =>
      '$qty × $price · $time';
  static String pnlInline(String pnl) => 'P&L $pnl';

  // ── Holdings ────────────────────────────────────────────────────────────
  static const holdingsTitle = 'Holdings';
  static const noHoldings = 'No holdings yet';
  static const noHoldingsMessage =
      'Buy a stock from the Watchlist or Markets '
      'tab and it will show up here with live P&L.';
  static const totalPnl = 'Total P&L';
  static const invested = 'Invested';
  static const currentValue = 'Current value';
  static const sort = 'Sort';
  static const sortPnl = 'P&L';
  static const sortValue = 'Value';
  static const sortSymbol = 'Symbol';
  static String holdingQtyAvg(String qty, String avg) => '$qty sh · Avg $avg';
  static String investedAmount(String amount) => 'Invested $amount';
  static String valueSuffix(String amount) => '· $amount';

  // ── Storage errors ──────────────────────────────────────────────────────
  static String storageError(String action, Object error) =>
      'Could not $action: $error';
  static const actionSaveHolding = 'save holding';
  static const actionRemoveHolding = 'remove holding';
  static const actionSaveOrder = 'save order';
  static const actionSaveBalance = 'save balance';
  static const actionSaveWatchlist = 'save watchlist';
  static const actionDeleteWatchlist = 'delete watchlist';
  static const actionSaveSelection = 'save selection';
  static const recordHolding = 'holding';
  static const recordOrder = 'order';
  static const recordWatchlist = 'watchlist';
  static String skippedRecord(String kind, Object? key) =>
      'Skipping malformed $kind record "$key"';

  // ── Formatting ──────────────────────────────────────────────────────────
  static const rupeeSymbol = '₹';
  static const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
}
