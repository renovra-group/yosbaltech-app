import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/legal_document.dart';

/// Renderiza el cuerpo de un documento legal (política de privacidad, EULA, etc.).
class LegalDocumentBody extends StatelessWidget {
  const LegalDocumentBody({super.key, required this.document});

  final LegalDocument document;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final sectionTitleStyle = textTheme.titleMedium?.copyWith(
      color: AppColors.white,
      fontWeight: FontWeight.w700,
      height: 1.35,
    );
    final subsectionTitleStyle = textTheme.titleSmall?.copyWith(
      color: AppColors.white,
      fontWeight: FontWeight.w600,
      height: 1.35,
    );
    final bodyStyle = textTheme.bodyMedium?.copyWith(
      color: AppColors.lightGray.withValues(alpha: 0.92),
      height: 1.55,
    );
    final metaStyle = textTheme.labelLarge?.copyWith(
      color: AppColors.cyan,
      fontWeight: FontWeight.w600,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(document.lastUpdated, style: metaStyle),
        const SizedBox(height: 20),
        ...document.intro.map((block) => _Block(block: block, style: bodyStyle)),
        const SizedBox(height: 8),
        for (final section in document.sections) ...[
          const SizedBox(height: 24),
          Text(section.title, style: sectionTitleStyle),
          const SizedBox(height: 12),
          ...section.blocks.map(
            (block) => _Block(block: block, style: bodyStyle),
          ),
          for (final subsection in section.subsections) ...[
            const SizedBox(height: 16),
            Text(subsection.title, style: subsectionTitleStyle),
            const SizedBox(height: 8),
            ...subsection.blocks.map(
              (block) => _Block(block: block, style: bodyStyle),
            ),
          ],
        ],
        const SizedBox(height: 32),
        Text(document.contactTitle, style: sectionTitleStyle),
        const SizedBox(height: 12),
        for (final line in document.contactLines) ...[
          Text(line, style: bodyStyle),
          const SizedBox(height: 4),
        ],
      ],
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.block, required this.style});

  final LegalBlock block;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return switch (block) {
      LegalParagraph(:final text) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(text, style: style),
      ),
      LegalBulletList(:final items) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('•  ', style: style),
                    Expanded(child: Text(item, style: style)),
                  ],
                ),
              ),
          ],
        ),
      ),
      LegalNumberedList(:final items) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < items.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${i + 1}.  ', style: style),
                    Expanded(child: Text(items[i], style: style)),
                  ],
                ),
              ),
          ],
        ),
      ),
    };
  }
}
