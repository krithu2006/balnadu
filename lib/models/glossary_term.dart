/// One glossary entry, already resolved for a single locale.
class GlossaryTerm {
  /// Canonical id, also the English spelling used for matching in story text.
  final String id;

  /// Display spelling in the current locale.
  final String term;

  /// How to say it, e.g. "uh-HIM-sa".
  final String pronunciation;

  /// One or two short sentences, written for a 7-year-old.
  final String definition;

  const GlossaryTerm({
    required this.id,
    required this.term,
    required this.pronunciation,
    required this.definition,
  });
}
