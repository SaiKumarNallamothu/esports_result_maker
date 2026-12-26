/// The organizer's own name and logo, printed at the foot of their tables.
class Brand {
  final String name;

  /// A handle, a sponsor, or anything else worth a second line.
  final String line;
  final String? logoPath;

  const Brand({this.name = '', this.line = '', this.logoPath});

  bool get isEmpty => name.isEmpty && logoPath == null;
}
