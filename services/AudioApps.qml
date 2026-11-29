pragma Singleton

import Quickshell
import QtQuick

Singleton {
  // zen says it's firefox, so go by the program ("zen-bin" -> "zen"). spotify doesn't
  // give one, use the sound's name
  function find(node) {
    const program = (node.properties["application.process.binary"] || node.name).replace(/-bin$/, "").toLowerCase();
    return DesktopEntries.applications.values.find(app => app.id.toLowerCase() === program) ?? null;
  }

  function name(node) {
    return find(node)?.name || node.properties["application.name"] || node.description || node.name;
  }
}
