/// Metadata for a tradable stock instrument in the mock market.
class StockInfo {
  const StockInfo({
    required this.symbol,
    required this.companyName,
    required this.sector,
    required this.initialPricePaise,
  });

  final String symbol;
  final String companyName;
  final String sector;
  final int initialPricePaise;
}

/// Fixed catalog of the 10 NSE stocks used throughout the application.
abstract final class StocksCatalog {
  static const List<StockInfo> all = [
    StockInfo(
      symbol: 'RELIANCE',
      companyName: 'Reliance Industries Ltd.',
      sector: 'Energy & Retail',
      initialPricePaise: 294550, // ₹2,945.50
    ),
    StockInfo(
      symbol: 'TCS',
      companyName: 'Tata Consultancy Services',
      sector: 'IT Services',
      initialPricePaise: 412075, // ₹4,120.75
    ),
    StockInfo(
      symbol: 'INFY',
      companyName: 'Infosys Ltd.',
      sector: 'IT Services',
      initialPricePaise: 184230, // ₹1,842.30
    ),
    StockInfo(
      symbol: 'HDFCBANK',
      companyName: 'HDFC Bank Ltd.',
      sector: 'Banking',
      initialPricePaise: 171540, // ₹1,715.40
    ),
    StockInfo(
      symbol: 'ICICIBANK',
      companyName: 'ICICI Bank Ltd.',
      sector: 'Banking',
      initialPricePaise: 128965, // ₹1,289.65
    ),
    StockInfo(
      symbol: 'SBIN',
      companyName: 'State Bank of India',
      sector: 'Banking',
      initialPricePaise: 83420, // ₹834.20
    ),
    StockInfo(
      symbol: 'ITC',
      companyName: 'ITC Ltd.',
      sector: 'FMCG',
      initialPricePaise: 48685, // ₹486.85
    ),
    StockInfo(
      symbol: 'LT',
      companyName: 'Larsen & Toubro Ltd.',
      sector: 'Infrastructure',
      initialPricePaise: 364090, // ₹3,640.90
    ),
    StockInfo(
      symbol: 'BHARTIARTL',
      companyName: 'Bharti Airtel Ltd.',
      sector: 'Telecom',
      initialPricePaise: 162415, // ₹1,624.15
    ),
    StockInfo(
      symbol: 'AXISBANK',
      companyName: 'Axis Bank Ltd.',
      sector: 'Banking',
      initialPricePaise: 117850, // ₹1,178.50
    ),
  ];

  static final Map<String, StockInfo> bySymbol = {
    for (final stock in all) stock.symbol: stock,
  };

  static final List<String> symbols = [
    for (final stock in all) stock.symbol,
  ];

  static StockInfo? find(String symbol) => bySymbol[symbol];
}
