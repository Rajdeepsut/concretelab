class Project {
  const Project({
    this.id,
    required this.name,
    this.client = '',
    this.location = '',
    this.engineer = '',
    this.notes = '',
    this.isFavorite = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String name;
  final String client;
  final String location;
  final String engineer;
  final String notes;
  final bool isFavorite;
  final DateTime createdAt;
  final DateTime updatedAt;

  Project copyWith({
    int? id,
    String? name,
    String? client,
    String? location,
    String? engineer,
    String? notes,
    bool? isFavorite,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Project(
      id: id ?? this.id,
      name: name ?? this.name,
      client: client ?? this.client,
      location: location ?? this.location,
      engineer: engineer ?? this.engineer,
      notes: notes ?? this.notes,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'client': client,
        'location': location,
        'engineer': engineer,
        'notes': notes,
        'is_favorite': isFavorite ? 1 : 0,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory Project.fromMap(Map<String, Object?> map) {
    return Project(
      id: map['id'] as int?,
      name: map['name'] as String? ?? 'Untitled project',
      client: map['client'] as String? ?? '',
      location: map['location'] as String? ?? '',
      engineer: map['engineer'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
      isFavorite: (map['is_favorite'] as int? ?? 0) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        map['created_at'] as int? ?? 0,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        map['updated_at'] as int? ?? 0,
      ),
    );
  }
}
