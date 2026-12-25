/// فروع مطعم بيت الشواء بريسكت في بنغازي.
enum Branch { hawari, rahba }

extension BranchX on Branch {
  String get labelAr => switch (this) {
        Branch.hawari => 'فرع الهواري',
        Branch.rahba => 'فرع الرحبة',
      };

  /// السجلات المحفوظة قبل دعم الفروع لا تحمل فرعاً، وتُنسب للفرع الرئيسي (الهواري).
  static Branch fromCode(String? code) => Branch.values.firstWhere(
        (b) => b.name == code,
        orElse: () => Branch.hawari,
      );
}
