import 'package:asset_core/asset_core.dart';

/// Auto-generated icon assets.
///
/// Generated from: assets/icons/finance
enum P24FinanceIcons(
  /// The asset filename.
  final String filename,
) implements P24IconAsset {
  bankNote('bank-note.svg'),
  bank('bank.svg'),
  barChartAlt('bar-chart-alt.svg'),
  barChart('bar-chart.svg'),
  barLineChart('bar-line-chart.svg'),
  candlestickChart('candlestick-chart.svg'),
  cardholderWallet('cardholder-wallet.svg'),
  chartBreakoutCircle('chart-breakout-circle.svg'),
  coinsHand('coins-hand.svg'),
  coinsMinus('coins-minus.svg'),
  coinsPlus('coins-plus.svg'),
  coinsStackedDouble('coins-stacked-double.svg'),
  coinsStacked('coins-stacked.svg'),
  coinsSwap('coins-swap.svg'),
  coins('coins.svg'),
  creditCardCheck('credit-card-check.svg'),
  creditCardDown('credit-card-down.svg'),
  creditCardEdit('credit-card-edit.svg'),
  creditCardLock('credit-card-lock.svg'),
  creditCardMinus('credit-card-minus.svg'),
  creditCardPlus('credit-card-plus.svg'),
  creditCardRefresh('credit-card-refresh.svg'),
  creditCardSearch('credit-card-search.svg'),
  creditCardShield('credit-card-shield.svg'),
  creditCardUp('credit-card-up.svg'),
  creditCardX('credit-card-x.svg'),
  creditCard('credit-card.svg'),
  cryptocurrencyAlt('cryptocurrency-alt.svg'),
  cryptocurrencyCircleAlt('cryptocurrency-circle-alt.svg'),
  cryptocurrencyCircle('cryptocurrency-circle.svg'),
  cryptocurrency('cryptocurrency.svg'),
  currencyBitcoinCircle('currency-bitcoin-circle.svg'),
  currencyBitcoin('currency-bitcoin.svg'),
  currencyDollarCircle('currency-dollar-circle.svg'),
  currencyDollar('currency-dollar.svg'),
  currencyEthereumCircle('currency-ethereum-circle.svg'),
  currencyEthereum('currency-ethereum.svg'),
  currencyRupiahCircle('currency-rupiah-circle.svg'),
  currencyRupiah('currency-rupiah.svg'),
  diamond('diamond.svg'),
  giftBox('gift-box.svg'),
  horizontalBarChart('horizontal-bar-chart.svg'),
  lineChartDown('line-chart-down.svg'),
  lineChartUp('line-chart-up.svg'),
  pieChart('pie-chart.svg'),
  qrCode('qr-code.svg'),
  receiptCheck('receipt-check.svg'),
  receipt('receipt.svg'),
  safe('safe.svg'),
  sale('sale.svg'),
  scales('scales.svg'),
  shoppingBag('shopping-bag.svg'),
  shoppingBuy('shopping-buy.svg'),
  shoppingCart('shopping-cart.svg'),
  shoppingSell('shopping-sell.svg'),
  tagAlt('tag-alt.svg'),
  tag('tag.svg'),
  wallet('wallet.svg');

  static const _basePath = 'assets/icons/finance';

  /// The full asset path.
  String get path => '$_basePath/$filename';

  /// The dark theme variant path, if any.
  String? get darkPath => null;

  @override
  P24AssetData get data => P24AssetData.icon(
    path: path,
    darkPath: darkPath,
    packageName: 'p24_asset',
  );

  @override
  String get defaultSemanticLabel => _toReadableLabel(name);

  /// Converts camelCase enum name to human-readable label.
  static String _toReadableLabel(String name) {
    if (name.isEmpty) return name;
    final words = name.replaceAllMapped(
      RegExp('([A-Z])'),
      (m) => ' ${m.group(1)}',
    );
    return words.trim().replaceRange(0, 1, words.trim()[0].toUpperCase());
  }
}
