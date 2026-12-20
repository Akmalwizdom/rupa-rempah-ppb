import '../../domain/models/product.dart';

class ProductApiModel {
  const ProductApiModel({
    this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.price,
    required this.imagePath,
    required this.accent,
  });

  final int? id;
  final String name;
  final String category;
  final String description;
  final int price;
  final String imagePath;
  final int accent;

  factory ProductApiModel.fromJson(Map<String, dynamic> json) {
    final rawAccent = json['accent'] ?? 0xFF7A6336;
    final parsedAccent =
        (rawAccent is int ? rawAccent : int.tryParse('$rawAccent') ?? 0xFF7A6336) &
            0xFFFFFFFF;

    final rawPrice = json['price'] ?? 0;
    final parsedPrice = rawPrice is int ? rawPrice : int.tryParse('$rawPrice') ?? 0;

    final rawId = json['id'];
    final parsedId = rawId == null ? null : (rawId is int ? rawId : int.tryParse('$rawId'));

    return ProductApiModel(
      id: parsedId,
      name: (json['name'] ?? '') as String,
      category: (json['category'] ?? '') as String,
      description: (json['description'] ?? '') as String,
      price: parsedPrice,
      imagePath: (json['image_path'] ?? '') as String,
      accent: parsedAccent,
    );
  }

  factory ProductApiModel.fromDomain(Product product) => ProductApiModel(
        id: product.id,
        name: product.name,
        category: product.category,
        description: product.description,
        price: product.price,
        imagePath: product.imagePath,
        accent: product.accent,
      );

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'name': name,
        'category': category,
        'description': description,
        'price': price,
        'image_path': imagePath,
        'accent': accent,
      };

  Product toDomain() => Product(
        id: id,
        name: name,
        category: category,
        description: description,
        price: price,
        imagePath: imagePath,
        accent: accent,
      );
}
