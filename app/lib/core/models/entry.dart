class Entry {
  final int id;
  final String traditional;
  final String? simplified;
  final String entryType; // 'char' | 'word' | 'idiom'
  final int frequency;

  // 搜索結果時附帶的簡要資訊
  final String? wupin;
  final String? definition;

  const Entry({
    required this.id,
    required this.traditional,
    this.simplified,
    required this.entryType,
    this.frequency = 0,
    this.wupin,
    this.definition,
  });

  factory Entry.fromMap(Map<String, dynamic> map) => Entry(
        id: map['id'] as int,
        traditional: map['traditional'] as String,
        simplified: map['simplified'] as String?,
        entryType: map['entry_type'] as String? ?? 'word',
        frequency: map['frequency'] as int? ?? 0,
        wupin: map['wupin'] as String?,
        definition: map['definition'] as String?,
      );

  String get typeLabel => switch (entryType) {
        'char'  => '字',
        'idiom' => '俗語',
        _       => '詞',
      };
}
