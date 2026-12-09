import '../../../../core/money/money.dart';
import '../../domain/entities/stock.dart';

/// The fixed universe of tradable instruments with their reference
/// (previous close) prices.
abstract final class StockCatalog {
  static final List<Stock> all = List.unmodifiable([
    Stock(
      symbol: 'RELIANCE',
      name: 'Reliance Industries',
      referencePrice: Money.parse('2945.60'),
    ),
    Stock(
      symbol: 'TCS',
      name: 'Tata Consultancy Services',
      referencePrice: Money.parse('4128.35'),
    ),
    Stock(
      symbol: 'INFY',
      name: 'Infosys',
      referencePrice: Money.parse('1876.90'),
    ),
    Stock(
      symbol: 'HDFCBANK',
      name: 'HDFC Bank',
      referencePrice: Money.parse('1712.45'),
    ),
    Stock(
      symbol: 'ICICIBANK',
      name: 'ICICI Bank',
      referencePrice: Money.parse('1294.10'),
    ),
    Stock(
      symbol: 'SBIN',
      name: 'State Bank of India',
      referencePrice: Money.parse('812.75'),
    ),
    Stock(symbol: 'ITC', name: 'ITC', referencePrice: Money.parse('468.20')),
    Stock(
      symbol: 'LT',
      name: 'Larsen & Toubro',
      referencePrice: Money.parse('3655.00'),
    ),
    Stock(
      symbol: 'BHARTIARTL',
      name: 'Bharti Airtel',
      referencePrice: Money.parse('1598.55'),
    ),
    Stock(
      symbol: 'AXISBANK',
      name: 'Axis Bank',
      referencePrice: Money.parse('1163.30'),
    ),
  ]);
}
