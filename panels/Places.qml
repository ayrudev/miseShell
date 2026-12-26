pragma Singleton

import Quickshell
import qs.services

Singleton {
  property var panel: null // the open one, without the ones that ask for something
  property var last: ({}) // the last panel opened in each place, the next one there takes over its shape

  // the one that asks for a password or a touch. nothing else opens until it's done, or
  // you'd type your password into the launcher
  property var asker: null
  readonly property bool asking: asker !== null || YubiKey.waiting // also between the pin and the touch
}
