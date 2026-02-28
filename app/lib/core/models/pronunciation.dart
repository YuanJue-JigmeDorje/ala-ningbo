class Pronunciation {
  final String wupin;
  final String? region; // null = 甬城
  final String? sourceName;
  final String? notes;

  const Pronunciation({
    required this.wupin,
    this.region,
    this.sourceName,
    this.notes,
  });

  factory Pronunciation.fromMap(Map<String, dynamic> map) => Pronunciation(
        wupin: map['wupin'] as String,
        region: map['region'] as String?,
        sourceName: map['source_name'] as String?,
        notes: map['notes'] as String?,
      );

  String get regionLabel => region ?? '甬城';
}
