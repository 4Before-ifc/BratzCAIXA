import 'package:bratzcaixa/core/api_client.dart';
import 'package:bratzcaixa/data/models/stock.dart';

class StockRepository {
  StockRepository(this._api);

  final ApiClient _api;

  Future<List<Stock>> list() async {
    final data = await _api.get('/stocks');
    return (data as List? ?? const [])
        .map((json) => Stock.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<void> add({
    required int stockId,
    required int productId,
    required int quantity,
  }) =>
      _api.post('/stocks/$stockId/products/$productId', {'quantity': quantity});
}
