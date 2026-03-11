class Product {
  final String id;
  final String name;
  final String image;
  final String description;
  final List<String> ingredients;
  final String category;
  final double price;
  final bool isSpecial;
  final int stock;

  Product({
    required this.id,
    required this.name,
    required this.image,
    required this.description,
    required this.ingredients,
    required this.category,
    required this.price,
    required this.isSpecial,
    required this.stock,
  });

  // Convert Product to Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'image': image,
      'description': description,
      'ingredients': ingredients,
      'category': category,
      'price': price,
      'isSpecial': isSpecial,
      'stock': stock,
    };
  }

  // Create Product from Map
  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as String,
      name: map['name'] as String,
      image: map['image'] as String,
      description: map['description'] as String,
      ingredients: List<String>.from(map['ingredients'] as List),
      category: map['category'] as String,
      price: (map['price'] as num).toDouble(),
      isSpecial: map['isSpecial'] as bool? ?? false,
      stock: (map['stock'] as num).toInt(),
    );
  }

  factory Product.fromFirestore(Map<String, dynamic> data, String docId) {
    return Product(
      id: docId,
      name: data['name'] as String,
      image: data['image'] as String,
      description: data['description'] as String,
      ingredients: List<String>.from(data['ingredients'] as List),
      category: data['category'] as String,
      price: (data['price'] as num).toDouble(),
      stock: (data['stock'] as num).toInt(),
      isSpecial: data['isSpecial'] as bool? ?? false,
    );
  }
}