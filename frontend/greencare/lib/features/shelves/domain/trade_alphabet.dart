/// تصنيف الاسم التجاري وحده؛ لا تدخل المكونات الفعالة في ترتيب الأرفف.
abstract final class TradeAlphabet {
  static String normalize(String name) => name
      .trim()
      .toLowerCase()
      .replaceAll(RegExp('[\u064b-\u065f\u0670\u0640]'), '')
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ى', 'ي');
  static String name(String english, String? arabic) =>
      english.trim().isEmpty ? arabic ?? '' : english;
  static String key(String english, String? arabic) {
    final value = normalize(name(english, arabic));
    const alphabet = 'ابتثجحخدذرزسشصضطظعغفقكلمنهوي';
    if (value.isNotEmpty && alphabet.contains(value[0])) {
      return 'b:${value.split('').map((c) {
        final i = alphabet.indexOf(c);
        return i < 0 ? c : i.toString().padLeft(2, '0');
      }).join()}';
    }
    return 'a:$value';
  }

  static String section(String english, String? arabic) {
    final value = normalize(name(english, arabic));
    if (value.isEmpty) return 'Other';
    final first = value[0];
    if (RegExp('[a-z]').hasMatch(first)) {
      const groups = ['A–C', 'D–F', 'G–I', 'J–L', 'M–O', 'P–R', 'S–U', 'V–Z'];
      return groups[((first.codeUnitAt(0) - 97) ~/ 3).clamp(0, 7)];
    }
    for (final group in <(String, String)>[
      ('ابتثج', 'أ–ج'),
      ('حخدذر', 'ح–ر'),
      ('زسشصض', 'ز–ض'),
      ('طظعغفق', 'ط–ق'),
      ('كلمنهوي', 'ك–ي'),
    ]) {
      if (group.$1.contains(first)) return group.$2;
    }
    return '0–9';
  }
}
