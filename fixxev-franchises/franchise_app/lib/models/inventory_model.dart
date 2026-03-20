enum StockStatus { inStock, lowStock, outOfStock }

class InventoryItem {
  final String id;
  final String name;
  final String sku;
  final String category;
  final int quantity;
  final int minLevel;
  final double price;
  final StockStatus status;
  final String imageUrl;

  InventoryItem({
    required this.id,
    required this.name,
    required this.sku,
    required this.category,
    required this.quantity,
    required this.minLevel,
    required this.price,
    required this.status,
    this.imageUrl = '',
  });
}
