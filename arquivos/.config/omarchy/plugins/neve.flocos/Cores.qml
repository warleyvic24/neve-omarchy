import QtQuick
import qs.Commons as Commons

// Gelo e flocos nas cores do tema ativo.
QtObject {
  readonly property bool escuro: Commons.Color.background.hslLightness < 0.5
  readonly property color destaque: Commons.Color.accent
  readonly property color floco: escuro ? "#e8f4ff" : destaque
  readonly property color gelo: Qt.rgba(destaque.r, destaque.g, destaque.b, escuro ? 0.24 : 0.13)
  readonly property color bordaGelo: escuro ? Qt.rgba(0.91, 0.96, 1, 0.42)
                                            : Qt.rgba(destaque.r, destaque.g, destaque.b, 0.48)
}
