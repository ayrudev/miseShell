Osd {
  id: root

  property bool quiet: false

  value: Brightness.value
  icon: "\u{f0599}" // sun
  label: `${Math.round(value * 100)}%`
  onValueChanged: {
    if (!quiet) {
      show();
    }
  }
}
