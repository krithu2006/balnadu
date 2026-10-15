/// Event-based compatibility for the former 15-page prose / 11-page comic.
/// Values are zero-based. Old unsupported incidents resume at the nearest
/// source-supported event, without clearing the child's completed work.
const chanakyaContentVersion = 2;
const _storyResumeMap = [
  0,
  15,
  19,
  29,
  33,
  33,
  33,
  35,
  36,
  37,
  38,
  39,
  39,
  40,
  41,
];
const _comicResumeMap = [0, 15, 29, 33, 33, 35, 36, 37, 38, 39, 40];

int chanakyaResumeIndex(int oldIndex, {required bool comic}) {
  final mapping = comic ? _comicResumeMap : _storyResumeMap;
  if (oldIndex < 0) return 0;
  if (oldIndex < mapping.length) return mapping[oldIndex];
  // A position already outside the legacy sequence is kept and bounded.
  return oldIndex.clamp(0, comic ? 40 : 41);
}
