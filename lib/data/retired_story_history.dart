/// Bounds used only to validate backups saved before the catalogue cleanup.
/// Historical quiz points and earned rewards still belong to their profile.
const retiredStoryPageCounts = <String, ({int story, int comic})>{
  'gajakumara_muni': (story: 10, comic: 8),
  'chilataputra': (story: 8, comic: 9),
  'sukumaraswami': (story: 11, comic: 10),
};

bool isRetiredStory(String id) => retiredStoryPageCounts.containsKey(id);
