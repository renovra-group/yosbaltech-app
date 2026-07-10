/// Bloque de texto dentro de una sección legal.
sealed class LegalBlock {
  const LegalBlock();
}

/// Párrafo de texto corrido.
final class LegalParagraph extends LegalBlock {
  const LegalParagraph(this.text);

  final String text;
}

/// Lista con viñetas.
final class LegalBulletList extends LegalBlock {
  const LegalBulletList(this.items);

  final List<String> items;
}

/// Lista numerada.
final class LegalNumberedList extends LegalBlock {
  const LegalNumberedList(this.items);

  final List<String> items;
}

/// Subsección dentro de una sección principal (p. ej. 1.1, 1.2).
final class LegalSubsection {
  const LegalSubsection({required this.title, required this.blocks});

  final String title;
  final List<LegalBlock> blocks;
}

/// Sección principal del documento legal (p. ej. "1. Information We Collect").
final class LegalSection {
  const LegalSection({
    required this.title,
    this.blocks = const [],
    this.subsections = const [],
  });

  final String title;
  final List<LegalBlock> blocks;
  final List<LegalSubsection> subsections;
}

/// Documento legal completo con metadatos y secciones.
final class LegalDocument {
  const LegalDocument({
    required this.lastUpdated,
    required this.intro,
    required this.sections,
    required this.contactTitle,
    required this.contactLines,
  });

  final String lastUpdated;
  final List<LegalBlock> intro;
  final List<LegalSection> sections;
  final String contactTitle;
  final List<String> contactLines;
}
