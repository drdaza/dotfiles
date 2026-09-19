#!/bin/bash

# Define tu menú personalizado aquí
apps=(
  " Brave:brave"
  " Terminal:kitty"
  " ranger:ranger"
  " cursor:cursor"
  " insomnia:insomnia"
  "󰒓 Power:__power__"
)

# Power submenu. Reboot and shutdown ask for confirmation, with "No" first,
# so a mis-click or a stray Enter can never turn the machine off.
confirm() {
  [ "$(printf 'No\nYes\n' | rofi -dmenu -i -p "$1")" = "Yes" ]
}

power_menu() {
  sel=$(printf '%s\n' "󰌾 Lock" "󰜉 Reboot" "󰐥 Shut down" | rofi -dmenu -i -p "Power")
  case "$sel" in
    *Lock)        loginctl lock-session ;;
    *Reboot)      confirm "Reboot?"    && systemctl reboot ;;
    *"Shut down") confirm "Shut down?" && systemctl poweroff ;;
  esac
}

# Muestra el menú con rofi
choice=$(printf '%s\n' "${apps[@]}" | rofi -dmenu -i -p "Selecciona App" | cut -d':' -f2)

# Ejecuta la app si se seleccionó algo
if [ "$choice" = "__power__" ]; then
  power_menu
elif [ -n "$choice" ]; then
  nohup $choice >/dev/null 2>&1 &
fi