pragma Singleton

import Quickshell

Singleton {
  // by what an app calls itself. some have another name in the system, on nixos "zen" is
  // "zen-beta" and "obsidian" is "md.obsidian.Obsidian"
  function find(name) {
    if (!name) {
      return null;
    }

    const id = name.toLowerCase();
    const matches = app => app.id.toLowerCase() === `${id}-beta` || app.id.toLowerCase().endsWith(`.${id}`);
    return DesktopEntries.heuristicLookup(name) ?? DesktopEntries.applications.values.find(matches) ?? null;
  }
}
