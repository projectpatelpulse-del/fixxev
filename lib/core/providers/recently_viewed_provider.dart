import 'package:flutter/material.dart';

class RecentlyViewedProvider with ChangeNotifier {
  final List<dynamic> _recentProducts = [];
  final int _maxItems = 10;

  List<dynamic> get recentProducts => List.unmodifiable(_recentProducts);

  void addProduct(dynamic product) {
    if (product == null || product['_id'] == null) return;

    // Remove if already exists to move to front
    _recentProducts.removeWhere((item) => item['_id'] == product['_id']);

    // Add to front
    _recentProducts.insert(0, product);

    // Limit size
    if (_recentProducts.length > _maxItems) {
      _recentProducts.removeLast();
    }

    notifyListeners();
  }
}
