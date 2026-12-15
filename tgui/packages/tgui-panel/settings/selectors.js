/**
 * @file
 * @copyright 2020 Aleksej Komarov
 * @license MIT
 */

export const selectSettings = (state) => {
  const settings = state.settings;
  // The server light_mode pref is authoritative once received; the local
  // `theme` field is only a fallback (e.g. before the first server update).
  if (settings.lightMode != null) {
    return {
      ...settings,
      theme: settings.lightMode ? 'light' : 'dark',
    };
  }
  return settings;
};
export const selectActiveTab = (state) => state.settings.view.activeTab;
export const selectHighlightSettings = (state) =>
  state.settings.highlightSettings;
export const selectHighlightSettingById = (state) =>
  state.settings.highlightSettingById;
