import '../domain/library_models.dart';

/// DigiMala's built-in sample library. Deliberately tiny and short: only a
/// handful of well-known, traditional public-domain-style openings, never a
/// full copyrighted text. Replace/extend later from a real content source —
/// this is placeholder data for the local-only phase.
final List<SpiritualContent> sampleLibraryContent = [
  SpiritualContent(
    id: 'sample_ram_naam',
    title: 'Ram Naam',
    category: ContentCategory.mantra,
    language: ContentLanguage.sanskrit,
    deityOrTopic: 'Shri Ram',
    textContent: 'राम',
    shortDescription: 'A simple, timeless name of Ram.',
    isOfficial: true,
    isFeatured: true,
    createdAt: _sampleDate,
    updatedAt: _sampleDate,
  ),
  SpiritualContent(
    id: 'sample_om_namah_shivaya',
    title: 'Om Namah Shivaya',
    category: ContentCategory.mantra,
    language: ContentLanguage.sanskrit,
    deityOrTopic: 'Shiva',
    textContent: 'ॐ नमः शिवाय',
    shortDescription: 'The Panchakshari mantra of Lord Shiva.',
    isOfficial: true,
    isFeatured: true,
    createdAt: _sampleDate,
    updatedAt: _sampleDate,
  ),
  SpiritualContent(
    id: 'sample_gayatri',
    title: 'Gayatri Mantra',
    category: ContentCategory.mantra,
    language: ContentLanguage.sanskrit,
    deityOrTopic: 'Savitr',
    textContent: 'ॐ भूर् भुवः स्वः',
    shortDescription: 'Opening invocation of the Gayatri Mantra.',
    isOfficial: true,
    isFeatured: true,
    createdAt: _sampleDate,
    updatedAt: _sampleDate,
  ),
  SpiritualContent(
    id: 'sample_hanuman_chalisa',
    title: 'Hanuman Chalisa',
    category: ContentCategory.chalisa,
    language: ContentLanguage.hindi,
    deityOrTopic: 'Hanuman',
    textContent:
        'श्री गुरु चरन सरोज रज,\nनिज मनु मुकुरु सुधारि।\n(sample excerpt — opening verse only)',
    shortDescription: 'Opening verse — full text coming later.',
    isOfficial: true,
    createdAt: _sampleDate,
    updatedAt: _sampleDate,
  ),
  SpiritualContent(
    id: 'sample_aarti',
    title: 'Om Jai Jagdish Hare',
    category: ContentCategory.aarti,
    language: ContentLanguage.hindi,
    deityOrTopic: 'Vishnu',
    textContent:
        'ॐ जय जगदीश हरे,\nस्वामी जय जगदीश हरे।\n(sample excerpt — opening line only)',
    shortDescription: 'Opening line of a well-known aarti.',
    isOfficial: true,
    createdAt: _sampleDate,
    updatedAt: _sampleDate,
  ),
  SpiritualContent(
    id: 'sample_quote',
    title: 'On Peace',
    category: ContentCategory.quote,
    language: ContentLanguage.english,
    textContent: 'Peace comes from within. Do not seek it without.',
    shortDescription: 'A short reflection for the day.',
    sourceName: 'Traditional wisdom',
    isOfficial: true,
    createdAt: _sampleDate,
    updatedAt: _sampleDate,
  ),
];

final DateTime _sampleDate = DateTime(2026, 1, 1);
