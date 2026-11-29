import qs.services

Osd {
  id: root

  property bool quiet: false

  value: Brightness.value
  icon: "sun"
  label: `${Math.round(value * 100)}%`
  onValueChanged: {
    if (!quiet) {
      show();
    }
  }
}
