pragma Singleton

import Quickshell
import QtQuick

Singleton {
  // zen says it's firefox, so go by the program ("zen-bin" -> "zen"). spotify doesn't
  // give one, use the sound's name
  function findProgram(program) {
    program = program.replace(/-bin$/, "").toLowerCase();
    return DesktopEntries.applications.values.find(app => app.id.toLowerCase() === program) ?? null;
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
