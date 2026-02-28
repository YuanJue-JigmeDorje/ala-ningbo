import 'entry.dart';
import 'pronunciation.dart';
import 'definition.dart';

class EntryDetail {
  final Entry entry;
  final List<Pronunciation> pronunciations;
  final List<Definition> definitions;

  const EntryDetail({
    required this.entry,
    required this.pronunciations,
    required this.definitions,
  });

  /// 甬城（主要）發音，若無則取第一個
  Pronunciation? get primaryPronunciation =>
      pronunciations.where((p) => p.region == null).firstOrNull ??
      pronunciations.firstOrNull;

  /// 地區發音（不含甬城）
  List<Pronunciation> get regionalPronunciations =>
      pronunciations.where((p) => p.region != null).toList();

  /// 是否有地區差異（至少一個地區發音與甬城不同）
  bool get hasRegionalVariants {
    final primary = primaryPronunciation?.wupin;
    return regionalPronunciations.any((p) => p.wupin != primary);
  }
}
