class ProductModel {
  final int id;
  final String name;
  final double price;
  final String description;
  final String imageUrl;
  final String category;
  final int stock;

  ProductModel({
    required this.id,
    required this.name,
    required this.price,
    required this.description,
    required this.imageUrl,
    required this.category,
    required this.stock,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'],
      name: json['name'],
      // Handle both int and double safely
      price: (json['price'] as num).toDouble(),
      description: json['description'] ?? "",
      imageUrl: json['imageUrl'] ?? "",
      category: json['category'] ?? "",
      stock: json['stock'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "name": name,
      "price": price,
      "description": description,
      "imageUrl": imageUrl,
      "category": category,
      "stock": stock,
    };
  }
}