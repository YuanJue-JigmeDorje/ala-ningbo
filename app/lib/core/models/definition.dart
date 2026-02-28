class Definition {
  final String sourceName;
  final String? definition;
  final String? pageNumber;
  final String? category;
  final String? notes;

  const Definition({
    required this.sourceName,
    this.definition,
    this.pageNumber,
    this.category,
    this.notes,
  });

  factory Definition.fromMap(Map<String, dynamic> map) => Definition(
        sourceName: map['source_name'] as String,
        definition: map['definition'] as String?,
        pageNumber: map['page_number'] as String?,
        category: map['category'] as String?,
        notes: map['notes'] as String?,
      );

  bool get hasContent => definition != null || pageNumber != null;
}
