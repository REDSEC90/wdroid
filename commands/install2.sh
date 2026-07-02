#!/bin/bash
# =============================================================================
# commands/install.sh — Instala dependências e inicializa Waydroid
# =============================================================================

set -euo pipefail

_install_usage() {
    cat <<EOF
Uso: wdroid install [--gapps|--vanilla|--no-init|--help]

Opções:
  --gapps      Instala inicialização com Google Apps (GAPPS)
  --vanilla    Instala versão sem Google Apps
  --no-init    Instala sem inicializar o Waydroid
  --help       Mostra esta ajuda
EOF
}

INSTALL_FLAVOR="ask"
INSTALL_INIT=true

while [[ $# -gt 0 ]]; do
    case "$1" in
        --gapps)
            INSTALL_FLAVOR="gapps"
            ;;
        --vanilla|--foss)
            INSTALL_FLAVOR="vanilla"
            ;;
        --no-init)
            INSTALL_INIT=false
            ;;
        -h|--help|help)
            _install_usage
            exit 0
            ;;
        *)
            echo "Argumento inválido: $1"
            _install_usage
            exit 1
            ;;
    esac
    shift
done

_install_waydroid_repo() {
    local repo_script
    repo_script="$(mktemp)" || {
        echo "Falha ao criar arquivo temporário."
        exit 1
    }

    cleanup() {
        rm -f "$repo_script"
    }
    trap cleanup EXIT

    echo "Baixando repositório Waydroid..."

    if ! curl -fsSL https://repo.waydro.id -o "$repo_script"; then
        echo "Falha ao baixar repositório Waydroid."
        exit 1
    fi

    if ! sudo bash "$repo_script"; then
        echo "Falha ao instalar repositório Waydroid."
        exit 1
    fi
}

header "INSTALAÇÃO DO WAYDROID"

command -v sudo >/dev/null 2>&1 || {
    echo "sudo não encontrado."
    exit 1
}

log "Atualizando pacotes..."
sudo apt update
sudo apt install -y curl ca-certificates iptables adb

log "Adicionando repositório Waydroid..."
_install_waydroid_repo

log "Instalando Waydroid..."
sudo apt install -y waydroid

if [[ "$INSTALL_INIT" == true ]]; then
    case "$INSTALL_FLAVOR" in
        ask)
            read -rp "Instalar com GAPPS (Google Play)? (y/n): " gapps
            case "$gapps" in
                y|Y|s|S)
                    sudo waydroid init -s GAPPS
                    ;;
                *)
                    sudo waydroid init
                    ;;
            esac
            ;;
        gapps)
            sudo waydroid init -s GAPPS
            ;;
        vanilla)
            sudo waydroid init
            ;;
    esac
else
    log "Inicialização do Waydroid pulada (--no-init)."
fi

target_user="${SUDO_USER:-$USER}"

if [[ -n "$target_user" && "$target_user" != "root" ]]; then
    if getent group waydroid >/dev/null; then
        sudo usermod -aG waydroid "$target_user"
        log "Usuário adicionado ao grupo waydroid: $target_user"
    else
        warn "Grupo 'waydroid' não existe ainda."
    fi
else
    warn "Usuário alvo não detectado; ajuste manualmente."
fi

log "Instalação concluída. Reinicie a sessão para aplicar grupos."
