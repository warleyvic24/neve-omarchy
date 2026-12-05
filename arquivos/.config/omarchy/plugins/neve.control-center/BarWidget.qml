import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "neve.control-center"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  property bool popupOpen: false
  property bool wifi: false
  property bool bluetooth: false
  property bool night: false
  property bool dnd: false
  property bool awake: false
  property string theme: ""

  readonly property var sink: Pipewire.defaultAudioSink
  readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
  readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

  function close() { popupOpen = false }
  function refresh() { if (!reader.running) reader.running = true }

  // Roda um comando fixo e relê os estados quando ele termina.
  function act(command) {
    if (action.running) return
    action.command = ["bash", "-c", command]
    action.running = true
  }

  function toggle() {
    popupOpen = !popupOpen
    if (popupOpen) refresh()
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  ShellIpc {
    target: "neve.control-center"
    function toggle(): void { root.toggle() }
  }
  PwObjectTracker { objects: root.sink ? [root.sink] : [] }

  Process {
    id: reader
    command: ["bash", "-c", "echo wifi=$(nmcli radio wifi); echo bluetooth=$(omarchy bluetooth status --json | jq -r .power); echo night=$(omarchy toggle nightlight --status | jq -r .enabled); echo dnd=$(omarchy-shell notifications isDnd); echo awake=$(omarchy toggle idle status | jq -r .enabled); echo theme=$(cat \"$HOME/.local/state/omarchy/current/theme.name\")"]
    stdout: StdioCollector {
      onStreamFinished: {
        var state = {}
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
          var at = lines[i].indexOf("=")
          if (at > 0) state[lines[i].substring(0, at)] = lines[i].substring(at + 1).trim()
        }
        root.wifi = state.wifi === "enabled"
        root.bluetooth = state.bluetooth === "on"
        root.night = state.night === "true"
        root.dnd = state.dnd === "on"
        root.awake = state.awake === "true"
        root.theme = state.theme || ""
      }
    }
  }

  Process {
    id: action
    onExited: Qt.callLater(root.refresh)
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰔡"
    tooltipText: strings.t("title")
    onPressed: function() { root.toggle() }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(340))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(8)

      readonly property real half: (width - spacing) / 2
      readonly property color ink: Commons.Color.popups.text

      Grid {
        columns: 2
        spacing: column.spacing

        Tile {
          width: column.half
          glyph: "󰖩"; label: strings.t("wifi"); on: root.wifi
          detail: strings.t(root.wifi ? "on" : "off")
          onClicked: root.act(root.wifi ? "omarchy-network-wifi off" : "omarchy-network-wifi on")
        }
        Tile {
          width: column.half
          glyph: "󰂯"; label: strings.t("bluetooth"); on: root.bluetooth
          detail: strings.t(root.bluetooth ? "on" : "off")
          onClicked: root.act(root.bluetooth ? "omarchy bluetooth off" : "omarchy bluetooth on")
        }
        Tile {
          width: column.half
          glyph: "󰖔"; label: strings.t("night"); on: root.night
          detail: strings.t(root.night ? "on" : "off")
          onClicked: root.act("omarchy toggle nightlight")
        }
        Tile {
          width: column.half
          glyph: "󰂛"; label: strings.t("dnd"); on: root.dnd
          detail: strings.t(root.dnd ? "on" : "off")
          onClicked: root.act("omarchy toggle notification silencing")
        }
        Tile {
          width: column.half
          glyph: "󰅶"; label: strings.t("awake"); on: root.awake
          detail: strings.t(root.awake ? "on" : "off")
          onClicked: root.act("omarchy toggle idle")
        }
        Tile {
          width: column.half
          glyph: "󰸉"; label: strings.t("wallpaper")
          onClicked: root.act("omarchy theme bg next")
        }
      }

      // Som em um bloco próprio, como no macOS.
      Rectangle {
        width: parent.width
        height: sound.implicitHeight + Style.space(20)
        radius: Math.max(0, Style.cornerRadius - Style.space(5))
        color: Qt.rgba(column.ink.r, column.ink.g, column.ink.b, 0.055)

        Column {
          id: sound
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          anchors.margins: Style.space(12)
          spacing: Style.space(6)

          Text {
            textFormat: Text.PlainText
            text: strings.t("volume") + "  " + Math.round(root.volume * 100) + "%"
            color: column.ink
            opacity: root.muted ? 0.5 : 0.9
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: Style.font.bodySmall
            font.weight: Font.DemiBold
          }
          PanelSlider {
            width: parent.width
            bar: root.bar
            value: root.volume
            fillColor: Commons.Color.accent
            knobColor: Commons.Color.accent
            trackColor: Qt.rgba(column.ink.r, column.ink.g, column.ink.b, 0.18)
            onMoved: function(v) { if (root.sink && root.sink.audio) root.sink.audio.volume = v }
            onRightClicked: if (root.sink && root.sink.audio) root.sink.audio.muted = !root.muted
          }
        }
      }

      Row {
        spacing: column.spacing
        Tile {
          width: column.half
          glyph: "󰖙"; label: strings.t("light"); on: root.theme === "neve"
          onClicked: { root.close(); root.act("omarchy theme set neve") }
        }
        Tile {
          width: column.half
          glyph: "󰖔"; label: strings.t("dark"); on: root.theme === "neve-noite"
          onClicked: { root.close(); root.act("omarchy theme set neve-noite") }
        }
      }

      Tile {
        width: parent.width
        glyph: "󰌾"; label: strings.t("lock")
        onClicked: { root.close(); root.act("omarchy system lock") }
      }
    }
  }
}
