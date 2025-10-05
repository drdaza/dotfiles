#!/bin/bash

# Define tu menú personalizado aquí
apps=(
  " Brave:brave"
  " Terminal:kitty"
  " ranger:ranger"
  " cursor:cursor"
  " insomnia:insomnia"
)

# Muestra el menú con rofi
choice=$(printf '%s\n' "${apps[@]}" | rofi -dmenu -i -p "Selecciona App" | cut -d':' -f2)

# Ejecuta la app si se seleccionó algo
if [ -n "$choice" ]; then
  nohup $choice >/dev/null 2>&1 &
fi