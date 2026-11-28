// First-run cat speech bubble and subtle hover hint pills.
//
// Drawn on a transparent overlay layer with a dynamic click-through Region mask:
// - During the one-time first-run speech bubble, only the bubble itself accepts
//   pointer input (clicking opens the pet menu; clicking × dismisses forever).
// - During subtle hover tooltips over a settled pet or the Food Dot, the mask
//   stays empty so the layer is 100% click-through and never steals hover.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons

PanelWindow {
  id: overlay

  property var cat: null
  property var targetScreen: null

  property bool introActive: false
  property real introAnchorPos: 200

  property bool hoverActive: false
  property real hoverAnchorPos: 200
  property string hoverText: ""

  readonly property bool showIntro: introActive && cat !== null && !cat.barHidden
  readonly property bool showHover: !showIntro && hoverActive && hoverText !== "" && cat !== null && !cat.barHidden
  readonly property bool bubbleHovered: introMouse.containsMouse || closeMouse.containsMouse

  signal openMenuRequested(real anchorPos)
  signal introDismissed()

  visible: (introActive || (hoverActive && hoverText !== "")) && cat !== null && !cat.barHidden
  screen: targetScreen ? targetScreen : (cat ? cat.catScreen : null)
  color: "transparent"

  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.namespace: "io.github.pradeepjung45.navbar-pets-hint"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  anchors { top: true; bottom: true; left: true; right: true }

  mask: Region {
    item: overlay.showIntro ? introBubbleContainer : null
  }

  readonly property string barPosition: cat ? cat.barPosition : "top"
  readonly property bool vertical: cat ? cat.vertical : false
  readonly property int barSize: cat ? cat.barSize : 26
  readonly property color bgColor: Color.popups.background
  readonly property color borderColor: Color.popups.border
  readonly property color textColor: Color.popups.text

  component PlainText: Text {
    textFormat: Text.PlainText
    color: overlay.textColor
    font.family: Style.fontFamily
    font.pixelSize: Math.max(10, (Style.font.size ? Style.font.size : 12) - 1)
  }

  // ------------------------------------------------ first-run speech bubble

  Item {
    id: introBubbleContainer

    readonly property int tailDepth: 7
    readonly property int tailSpan: 14
    readonly property int edgeMargin: Style.space(10)
    readonly property int gap: 2

    visible: overlay.showIntro
    width: overlay.vertical ? (introCard.width + tailDepth) : introCard.width
    height: overlay.vertical ? introCard.height : (introCard.height + tailDepth)

    readonly property real desiredX: overlay.vertical
      ? (overlay.barPosition === "left"
          ? overlay.barSize + gap
          : overlay.width - overlay.barSize - width - gap)
      : Math.max(edgeMargin, Math.min(overlay.width - width - edgeMargin, overlay.introAnchorPos - width / 2))

    readonly property real desiredY: overlay.vertical
      ? Math.max(edgeMargin, Math.min(overlay.height - height - edgeMargin, overlay.introAnchorPos - height / 2))
      : (overlay.barPosition === "bottom"
          ? overlay.height - overlay.barSize - height - gap
          : overlay.barSize + gap)

    x: Math.round(desiredX)
    y: Math.round(desiredY)

    opacity: 1
    onVisibleChanged: {
      if (visible) {
        introFadeIn.restart()
        Qt.callLater(tailCanvas.requestPaint)
      }
    }

    NumberAnimation {
      id: introFadeIn
      target: introBubbleContainer
      property: "opacity"
      from: 0.25
      to: 1
      duration: 180
      easing.type: Easing.OutCubic
    }

    Rectangle {
      id: introCard
      x: (overlay.vertical && overlay.barPosition === "left") ? introBubbleContainer.tailDepth : 0
      y: (!overlay.vertical && overlay.barPosition !== "bottom") ? introBubbleContainer.tailDepth : 0
      width: introRow.implicitWidth + Style.space(18)
      height: Math.max(introRow.implicitHeight + Style.space(12), Style.space(28))
      radius: Style.cornerRadius
      color: introMouse.containsMouse ? Qt.lighter(overlay.bgColor, 1.06) : overlay.bgColor
      border.color: overlay.borderColor
      border.width: 1

      MouseArea {
        id: introMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: overlay.openMenuRequested(overlay.introAnchorPos)
      }

      Row {
        id: introRow
        anchors.centerIn: parent
        spacing: Style.space(7)

        // Crisp 4-bean pixel paw accent (no emoji font dependency).
        Item {
          width: 13
          height: 12
          anchors.verticalCenter: parent.verticalCenter

          Rectangle { x: 1; y: 2; width: 3; height: 3; radius: 1.5; color: "#F49238" }
          Rectangle { x: 5; y: 0; width: 3; height: 3; radius: 1.5; color: "#F49238" }
          Rectangle { x: 9; y: 2; width: 3; height: 3; radius: 1.5; color: "#F49238" }
          Rectangle { x: 3; y: 5; width: 7; height: 6; radius: 3; color: "#F49238" }
        }

        PlainText {
          anchors.verticalCenter: parent.verticalCenter
          text: "Right-click me to explore more!"
          font.bold: true
        }

        Rectangle {
          id: closeBtn
          width: 18
          height: 18
          radius: 9
          anchors.verticalCenter: parent.verticalCenter
          color: closeMouse.containsMouse ? Qt.rgba(0.5, 0.5, 0.5, 0.22) : "transparent"

          PlainText {
            anchors.centerIn: parent
            text: "×"
            font.bold: true
            opacity: closeMouse.containsMouse ? 1.0 : 0.62
          }

          MouseArea {
            id: closeMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: overlay.introDismissed()
          }
        }
      }
    }

    // Speech-bubble pointer triangle aimed directly at the cat.
    Canvas {
      id: tailCanvas
      z: 2
      readonly property real tailCenterAlong: overlay.vertical
        ? Math.max(14, Math.min(introCard.height - 14, overlay.introAnchorPos - introBubbleContainer.y))
        : Math.max(14, Math.min(introCard.width - 14, overlay.introAnchorPos - introBubbleContainer.x))

      width: overlay.vertical ? (introBubbleContainer.tailDepth + 1) : introBubbleContainer.tailSpan
      height: overlay.vertical ? introBubbleContainer.tailSpan : (introBubbleContainer.tailDepth + 1)

      x: overlay.vertical
        ? (overlay.barPosition === "left" ? 0 : introCard.width - 1)
        : Math.round(tailCenterAlong - width / 2)
      y: overlay.vertical
        ? Math.round(tailCenterAlong - height / 2)
        : (overlay.barPosition === "bottom" ? introCard.height - 1 : 0)

      property color fillCol: introCard.color
      property color strokeCol: overlay.borderColor
      property string barPos: overlay.barPosition
      onFillColChanged: requestPaint()
      onStrokeColChanged: requestPaint()
      onBarPosChanged: requestPaint()
      onWidthChanged: requestPaint()
      onHeightChanged: requestPaint()
      onVisibleChanged: if (visible) Qt.callLater(requestPaint)
      Component.onCompleted: Qt.callLater(requestPaint)

      onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        ctx.clearRect(0, 0, width, height)
        ctx.fillStyle = fillCol
        ctx.strokeStyle = strokeCol
        ctx.lineWidth = 1

        ctx.beginPath()
        if (!overlay.vertical && overlay.barPosition !== "bottom") {
          // Pointing up toward a top bar
          ctx.moveTo(0.5, height)
          ctx.lineTo(width / 2, 0.5)
          ctx.lineTo(width - 0.5, height)
        } else if (!overlay.vertical) {
          // Pointing down toward a bottom bar
          ctx.moveTo(0.5, 0)
          ctx.lineTo(width / 2, height - 0.5)
          ctx.lineTo(width - 0.5, 0)
        } else if (overlay.barPosition === "left") {
          // Pointing left toward a left bar
          ctx.moveTo(width, 0.5)
          ctx.lineTo(0.5, height / 2)
          ctx.lineTo(width, height - 0.5)
        } else {
          // Pointing right toward a right bar
          ctx.moveTo(0, 0.5)
          ctx.lineTo(width - 0.5, height / 2)
          ctx.lineTo(0, height - 0.5)
        }
        ctx.closePath()
        ctx.fill()

        // Stroke only the two angled edges so the base blends into the card border.
        ctx.beginPath()
        if (!overlay.vertical && overlay.barPosition !== "bottom") {
          ctx.moveTo(0.5, height - 0.5)
          ctx.lineTo(width / 2, 0.5)
          ctx.lineTo(width - 0.5, height - 0.5)
        } else if (!overlay.vertical) {
          ctx.moveTo(0.5, 0.5)
          ctx.lineTo(width / 2, height - 0.5)
          ctx.lineTo(width - 0.5, 0.5)
        } else if (overlay.barPosition === "left") {
          ctx.moveTo(width - 0.5, 0.5)
          ctx.lineTo(0.5, height / 2)
          ctx.lineTo(width - 0.5, height - 0.5)
        } else {
          ctx.moveTo(0.5, 0.5)
          ctx.lineTo(width - 0.5, height / 2)
          ctx.lineTo(0.5, height - 0.5)
        }
        ctx.stroke()
      }
    }
  }

  // ------------------------------------------------ subtle hover tooltip

  Rectangle {
    id: hoverPill
    visible: overlay.showHover
    readonly property int edgeMargin: Style.space(8)
    readonly property int gap: Style.space(6)

    width: hoverLabel.implicitWidth + Style.space(14)
    height: hoverLabel.implicitHeight + Style.space(8)
    radius: Style.cornerRadius
    color: overlay.bgColor
    border.color: overlay.borderColor
    border.width: 1
    opacity: 0.96

    x: Math.round(overlay.vertical
      ? (overlay.barPosition === "left"
          ? overlay.barSize + gap
          : overlay.width - overlay.barSize - width - gap)
      : Math.max(edgeMargin, Math.min(overlay.width - width - edgeMargin, overlay.hoverAnchorPos - width / 2)))
    y: Math.round(overlay.vertical
      ? Math.max(edgeMargin, Math.min(overlay.height - height - edgeMargin, overlay.hoverAnchorPos - height / 2))
      : (overlay.barPosition === "bottom"
          ? overlay.height - overlay.barSize - height - gap
          : overlay.barSize + gap))

    PlainText {
      id: hoverLabel
      anchors.centerIn: parent
      text: overlay.hoverText
      opacity: 0.88
      font.pixelSize: Math.max(9, (Style.font.size ? Style.font.size : 12) - 2)
    }
  }
}
