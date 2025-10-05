#!/bin/bash

# --- Configuración visual ---
COLOR_ERROR='\033[1;31m'
COLOR_SUCCESS='\033[1;32m'
COLOR_MENU='\033[1;36m'
COLOR_RESET='\033[0m'

# --- Verificaciones iniciales ---
check_docker() {
    # Permisos
    if ! docker ps >/dev/null 2>&1; then
        echo -e "${COLOR_ERROR}❌ Error: Permisos de Docker no configurados.${COLOR_RESET}"
        echo -e "   Ejecuta estos comandos y reinicia la sesión:"
        echo -e "   ${COLOR_MENU}sudo usermod -aG docker \$USER"
        echo -e "   newgrp docker${COLOR_RESET}"
        exit 1
    fi

    # Servicio
    if ! systemctl is-active --quiet docker; then
        echo -e "${COLOR_MENU}⚠️  Iniciando Docker...${COLOR_RESET}"
        sudo systemctl start docker
        sleep 3
    fi
}

# --- Menú interactivo mejorado ---
show_menu() {
    while true; do
        clear
        echo -e "${COLOR_MENU}"
        echo "  ██████╗  ██████╗  ██████╗██╗  ██╗███████╗██████╗ "
        echo " ██╔════╝ ██╔═══██╗██╔════╝██║ ██╔╝██╔════╝██╔══██╗"
        echo " ██║  ███╗██║   ██║██║     █████╔╝ █████╗  ██████╔╝"
        echo " ██║   ██║██║   ██║██║     ██╔═██╗ ██╔══╝  ██╔══██╗"
        echo " ╚██████╔╝╚██████╔╝╚██████╗██║  ██╗███████╗██║  ██║"
        echo -e "  ╚═════╝  ╚═════╝  ╚═════╝╚═╝  ╚═╝╚══════╝╚═╝  ╚═╝${COLOR_RESET}"
        echo -e "\n${COLOR_SUCCESS}Workspace 2 - Docker Manager${COLOR_RESET}"
        echo -e "${COLOR_MENU}1) Listar contenedores (todos)"
        echo "2) Iniciar contenedores (docker-compose up -d)"
        echo "3) Detener todos los contenedores"
        echo "4) Limpiar contenedores detenidos"
        echo "5) Ver logs de un contenedor"
        echo -e "6) Salir${COLOR_RESET}"
        read -p "➤ Elige una opción: " choice

        case $choice in
            1) 
                echo -e "\n${COLOR_SUCCESS}🚀 Contenedores activos:${COLOR_RESET}"
                docker ps
                echo -e "\n${COLOR_SUCCESS}💤 Contenedores detenidos:${COLOR_RESET}"
                docker ps -a --filter "status=exited"
                ;;
            2)
                if [ -f "docker-compose.yml" ]; then
                    echo -e "${COLOR_SUCCESS}🔨 Iniciando contenedores...${COLOR_RESET}"
                    docker-compose up -d
                else
                    echo -e "${COLOR_ERROR}⚠️  No se encontró docker-compose.yml en este directorio.${COLOR_RESET}"
                fi
                ;;
            3)
                echo -e "${COLOR_SUCCESS}🛑 Deteniendo todos los contenedores...${COLOR_RESET}"
                docker stop $(docker ps -q)
                ;;
            4)
                echo -e "${COLOR_SUCCESS}🧹 Limpiando contenedores detenidos...${COLOR_RESET}"
                docker container prune -f
                ;;
            5)
                read -p "Ingresa el ID o nombre del contenedor: " container_id
                docker logs -f $container_id
                ;;
            6)
                echo -e "${COLOR_SUCCESS}👋 ¡Hasta luego!${COLOR_RESET}"
                exit 0
                ;;
            *)
                echo -e "${COLOR_ERROR}❌ Opción inválida. Intenta nuevamente.${COLOR_RESET}"
                sleep 1
                ;;
        esac
        read -p "Presiona [Enter] para volver al menú..."
    done
}

# --- Ejecución principal ---
check_docker
show_menu
