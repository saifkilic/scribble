/// The three capture modes. One shared camera, three jobs.
enum ScanMode {
  study('Study', 'Documents, notes and whiteboards into clean PDFs'),
  create('Create', 'Drawings on paper into transparent stickers'),
  board('Board', 'The same whiteboard over time, replayed');

  const ScanMode(this.label, this.blurb);

  final String label;
  final String blurb;

  static ScanMode fromName(String name) =>
      ScanMode.values.firstWhere((mode) => mode.name == name, orElse: () => ScanMode.study);
}

/// Enhancement presets offered on the result screen.
enum EnhancementMode {
  document('Document', 'High contrast, paper white'),
  whiteboard('Whiteboard', 'Keeps marker colours, whitens the board'),
  handwriting('Handwriting', 'Stroke-preserving threshold'),
  color('Color', 'Local contrast, gentle sharpening');

  const EnhancementMode(this.label, this.blurb);

  final String label;
  final String blurb;

  static EnhancementMode fromName(String name) => EnhancementMode.values
      .firstWhere((mode) => mode.name == name, orElse: () => EnhancementMode.document);
}
