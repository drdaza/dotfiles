#!/bin/bash
# Power menu. Reboot and shutdown ask for confirmation with "No" preselected,
# so a mis-click or stray Enter can never power off the machine.

confirm() {
  [ "$(printf "No\nYes\n" | rofi -dmenu -i -p "$1")" = "Yes" ]
}

sel=$(printf "%s\n" "U000F033E Lock" "U000F0709 Reboot" "U000F0425 Shut down" | rofi -dmenu -i -p "Power")
case "$sel" in
  *Lock)        loginctl lock-session ;;
  *Reboot)      confirm "Reboot?"    && systemctl reboot ;;
  *"Shut down") confirm "Shut down?" && systemctl poweroff ;;
esac
