import QtQuick 2.15
import QtQuick.Controls 2.15

TextField {
  id: passwordField
  focus: true
  selectByMouse: true
  placeholderText: "Password"
  echoMode: TextInput.Password
  passwordCharacter: "•"
  passwordMaskDelay: config.PasswordShowLastLetter
  selectionColor: "#6C7086"
  renderType: Text.NativeRendering
  font {
    family: config.Font
    pointSize: config.FontSize
    bold: true
  }
  color: "#CDD6F4"
  placeholderTextColor: "#A6ADC8"
  verticalAlignment: TextInput.AlignVCenter
  leftPadding: 24
  rightPadding: 24
  horizontalAlignment: TextInput.AlignHCenter
  background: Rectangle {
    id: passFieldBackground
    // hyprlock-style: base fill, rounded, outlined
    color: "#1E1E2E"
    radius: 28
    border.width: 3
    border.color: "#45475A"
  }
  states: [
    State {
      name: "focused"
      when: passwordField.activeFocus
      PropertyChanges {
        target: passFieldBackground
        border.color: "#B4BEFE"
      }
    },
    State {
      name: "hovered"
      when: passwordField.hovered
      PropertyChanges {
        target: passFieldBackground
        border.color: "#6C7086"
      }
    }
  ]
  transitions: Transition {
    ColorAnimation {
      duration: 300
    }
  }
}
