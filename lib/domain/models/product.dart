class Product {
  const Product({
    required this.name,
    required this.category,
    required this.description,
    required this.price,
    required this.imagePath,
    required this.accent,
  });

  final String name;
  final String category;
  final String description;
  final int price;
  final String imagePath;
  final int accent;
}
