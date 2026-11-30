class Product {
  Product({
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

  Product copyWith({
    int? id,
    String? name,
    String? category,
    String? description,
    int? price,
    String? imagePath,
    int? accent,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      price: price ?? this.price,
      imagePath: imagePath ?? this.imagePath,
      accent: accent ?? this.accent,
    );
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'category': category,
        'description': description,
        'price': price,
        'image_path': imagePath,
        'accent': accent,
      };

  factory Product.fromMap(Map<String, dynamic> map) {

    final rawAccent = map['accent'];
    final accent = (rawAccent is int ? rawAccent : int.parse('$rawAccent')) & 0xFFFFFFFF;

    return Product(
      id: map['id'] as int?,
      name: map['name'] as String,
      category: map['category'] as String,
      description: map['description'] as String,
      price: map['price'] as int,
      imagePath: map['image_path'] as String,
      accent: accent,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Product && other.id == id && other.name == name);

  @override
  int get hashCode => Object.hash(id, name);
}
