class Place {
  final int? id;
  final String name, category;
  final int rating;
  final String notes;
  final String? imagePath;
  final double? latitude, longitude;
  const Place({
    this.id,
    required this.name,
    required this.category,
    required this.rating,
    this.notes = '',
    this.imagePath,
    this.latitude,
    this.longitude,
  });
  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'category': category,
    'rating': rating,
    'notes': notes,
    'imagePath': imagePath,
    'latitude': latitude,
    'longitude': longitude,
  };
  factory Place.fromMap(Map<String, dynamic> map) => Place(
    id: map['id'] as int?,
    name: map['name'] as String,
    category: map['category'] as String,
    rating: map['rating'] as int,
    notes: (map['notes'] as String?) ?? '',
    imagePath: map['imagePath'] as String?,
    latitude: (map['latitude'] as num?)?.toDouble(),
    longitude: (map['longitude'] as num?)?.toDouble(),
  );
}
