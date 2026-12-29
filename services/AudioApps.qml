pragma Singleton

import Quickshell
import QtQuick

Singleton {
  // zen says it's firefox, so go by the program ("zen-bin" -> "zen"). spotify doesn't
  // give one, use the sound's name
  function findProgram(program) {
    // nixos renames some, like ".kitty-wrapped"
    program = program.replace(/^\.(.+)-wrapped$/, "$1").replace(/-bin$/, "").toLowerCase();
    const apps = DesktopEntries.applications.values;
    // zen can also be "zen-beta"
    return apps.find(app => app.id.toLowerCase() === program) ?? apps.find(app => app.id.toLowerCase() === `${program}-beta`) ?? null;
  }

  function find(node) {
    return findProgram(node.properties["application.process.binary"] || node.name);
  }

  function nameOf(program) {
    return findProgram(program)?.name || program;
  }

  function name(node) {
    return find(node)?.name || node.properties["application.name"] || node.description || node.name;
  }
}
