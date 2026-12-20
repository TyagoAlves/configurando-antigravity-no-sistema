#!/usr/bin/env bash
set -euo pipefail

MODE="auto"
ACTION="install"
SOURCE_PATH=""

usage() {
  cat << 'EOF'
Uso:
  ./install-antigravity.sh [--user | --system] <caminho-para-tar.gz-ou-pasta-extraida>
  ./install-antigravity.sh [--user | --system] --uninstall

Modos:
  --user    Instala para o usuário atual em ~/.local (não exige sudo; padrão sem root)
  --system  Instala para todos os usuários em /opt (exige sudo; padrão com root)

Exemplos:
  ./install-antigravity.sh ~/Downloads/Antigravity
  ./install-antigravity.sh ~/Downloads/Antigravity.tar.gz
  sudo ./install-antigravity.sh --system ~/Downloads/Antigravity
  ./install-antigravity.sh --user --uninstall
EOF
}

while [[ "${#}" -gt 0 ]]; do
  case "$1" in
    --user)
      MODE="user"
      shift
      ;;
    --system)
      MODE="system"
      shift
      ;;
    --uninstall)
      ACTION="uninstall"
      shift
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    -*)
      echo "Erro: opção desconhecida: $1" >&2
      usage
      exit 1
      ;;
    *)
      if [[ -n "${SOURCE_PATH}" ]]; then
        echo "Erro: informe apenas um caminho de origem." >&2
        usage
        exit 1
      fi
      SOURCE_PATH="$1"
      shift
      ;;
  esac
done

if [[ "${MODE}" == "auto" ]]; then
  if [[ "${EUID}" -eq 0 ]]; then
    MODE="system"
  else
    MODE="user"
  fi
fi

if [[ "${MODE}" == "system" ]]; then
  if [[ "${EUID}" -ne 0 ]]; then
    echo "Erro: o modo --system exige sudo. Use 'sudo $0 --system ...' ou '--user'." >&2
    exit 1
  fi
  INSTALL_DIR="/opt/antigravity"
  BIN_DIR="/usr/local/bin"
  APPS_DIR="/usr/share/applications"
  ICON_DIR="/usr/share/icons/hicolor/512x512/apps"
  ICON_THEME_ROOT="/usr/share/icons/hicolor"
else
  INSTALL_DIR="${HOME}/.local/share/antigravity"
  BIN_DIR="${HOME}/.local/bin"
  APPS_DIR="${HOME}/.local/share/applications"
  ICON_DIR="${HOME}/.local/share/icons/hicolor/512x512/apps"
  ICON_THEME_ROOT="${HOME}/.local/share/icons/hicolor"
fi

BIN_LINK="${BIN_DIR}/antigravity"
DESKTOP_FILE="${APPS_DIR}/antigravity-app.desktop"
ICON_FILE="${ICON_DIR}/antigravity-app.png"

refresh_desktop_caches() {
  if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "${APPS_DIR}" >/dev/null 2>&1 || true
  fi
  if command -v gtk-update-icon-cache >/dev/null 2>&1 && [[ -d "${ICON_THEME_ROOT}" ]]; then
    gtk-update-icon-cache -f -t "${ICON_THEME_ROOT}" >/dev/null 2>&1 || true
  fi
}

if [[ "${ACTION}" == "uninstall" ]]; then
  echo "Removendo Google Antigravity (${MODE})..."
  rm -rf "${INSTALL_DIR}"
  rm -f "${BIN_LINK}"
  rm -f "${DESKTOP_FILE}"
  rm -f "${ICON_FILE}"
  refresh_desktop_caches
  echo "Concluído. Seus dados pessoais em ~/.gemini e ~/.config foram preservados."
  exit 0
fi

if [[ -z "${SOURCE_PATH}" ]]; then
  usage
  exit 1
fi

if [[ ! -e "${SOURCE_PATH}" ]]; then
  echo "Erro: caminho não encontrado: ${SOURCE_PATH}" >&2
  exit 1
fi

TMP_DIR=""
cleanup() {
  if [[ -n "${TMP_DIR}" && -d "${TMP_DIR}" ]]; then
    rm -rf "${TMP_DIR}"
  fi
}
trap cleanup EXIT

unwrap_single_subdir() {
  local dir="$1"
  local depth=0
  while [[ "${depth}" -lt 3 ]]; do
    shopt -s nullglob dotglob
    local entries=("${dir}"/*)
    shopt -u nullglob dotglob
    if [[ "${#entries[@]}" -eq 1 && -d "${entries[0]}" ]]; then
      dir="${entries[0]}"
      depth=$((depth + 1))
    else
      break
    fi
  done
  printf '%s\n' "${dir}"
}

CONTENT_DIR=""
if [[ -f "${SOURCE_PATH}" ]]; then
  echo "Extraindo arquivo ${SOURCE_PATH}..."
  TMP_DIR="$(mktemp -d)"
  tar -xzf "${SOURCE_PATH}" -C "${TMP_DIR}"
  CONTENT_DIR="$(unwrap_single_subdir "${TMP_DIR}")"
elif [[ -d "${SOURCE_PATH}" ]]; then
  CONTENT_DIR="$(unwrap_single_subdir "${SOURCE_PATH}")"
else
  echo "Erro: informe um arquivo .tar.gz válido ou um diretório extraído." >&2
  exit 1
fi

echo "Instalando (${MODE}) a partir de ${CONTENT_DIR} em ${INSTALL_DIR}..."
mkdir -p "${BIN_DIR}" "${APPS_DIR}" "${ICON_DIR}"
rm -rf "${INSTALL_DIR}"
mkdir -p "${INSTALL_DIR}"
cp -a "${CONTENT_DIR}/." "${INSTALL_DIR}/"

# Detecta o executável principal (v2.x usa antigravity-app)
EXEC_PATH=""
for candidate in \
  "${INSTALL_DIR}/antigravity-app" \
  "${INSTALL_DIR}/Antigravity" \
  "${INSTALL_DIR}/antigravity" \
  "${INSTALL_DIR}/bin/antigravity"; do
  if [[ -f "${candidate}" ]]; then
    EXEC_PATH="${candidate}"
    break
  fi
done

if [[ -z "${EXEC_PATH}" ]]; then
  echo "Erro: não foi possível localizar o executável do Antigravity dentro de ${INSTALL_DIR}." >&2
  exit 1
fi

chmod +x "${EXEC_PATH}"

# No modo system, ajusta permissão do chrome-sandbox caso exista
if [[ "${MODE}" == "system" && -f "${INSTALL_DIR}/chrome-sandbox" ]]; then
  chown root:root "${INSTALL_DIR}/chrome-sandbox"
  chmod 4755 "${INSTALL_DIR}/chrome-sandbox"
fi

# Extrai icon.png de resources/app.asar quando disponível (ou procura PNG solto)
ICON_VALUE="applications-development"
ASAR_PATH="${INSTALL_DIR}/resources/app.asar"
if [[ -f "${ASAR_PATH}" ]] && command -v python3 >/dev/null 2>&1; then
  if python3 - "${ASAR_PATH}" "${ICON_FILE}" << 'PYEOF'
import json, struct, sys
asar_path, out_path = sys.argv[1], sys.argv[2]
with open(asar_path, "rb") as f:
    f.seek(4)
    header_size = struct.unpack("<I", f.read(4))[0]
    f.seek(12)
    json_size = struct.unpack("<I", f.read(4))[0]
    header = json.loads(f.read(json_size).decode("utf-8"))
    info = header.get("files", {}).get("icon.png")
    if not info or "offset" not in info:
        sys.exit(1)
    f.seek(8 + header_size + int(info["offset"]))
    data = f.read(info["size"])
    if not data.startswith(b"\x89PNG\r\n\x1a\n"):
        sys.exit(1)
with open(out_path, "wb") as out:
    out.write(data)
PYEOF
  then
    ICON_VALUE="${ICON_FILE}"
  fi
fi

if [[ "${ICON_VALUE}" == "applications-development" ]]; then
  FOUND_PNG="$(find "${INSTALL_DIR}" -maxdepth 4 \( -iname "*icon*.png" -o -iname "*antigravity*.png" \) 2>/dev/null | head -n 1 || true)"
  if [[ -n "${FOUND_PNG}" ]]; then
    cp -f "${FOUND_PNG}" "${ICON_FILE}"
    ICON_VALUE="${ICON_FILE}"
  fi
fi

echo "Criando link simbólico em ${BIN_LINK}..."
ln -sf "${EXEC_PATH}" "${BIN_LINK}"

echo "Criando entrada de menu em ${DESKTOP_FILE}..."
cat > "${DESKTOP_FILE}" << EOF
[Desktop Entry]
Name=Antigravity
Comment=Antigravity - Agentic Desktop Application
Exec=${EXEC_PATH} %U
Icon=${ICON_VALUE}
Terminal=false
Type=Application
Categories=Development;IDE;
StartupNotify=true
StartupWMClass=antigravity
EOF

chmod 644 "${DESKTOP_FILE}"
refresh_desktop_caches

echo ""
echo "Google Antigravity instalado com sucesso (${MODE})!"
echo "Diretório:  ${INSTALL_DIR}"
echo "Executável: ${EXEC_PATH}"
echo "Comando:    ${BIN_LINK}"
echo "Ícone:      ${ICON_VALUE}"
echo "Menu:       ${DESKTOP_FILE}"
echo ""
echo "Você já pode abrir pelo menu de aplicativos ou digitando 'antigravity' no terminal."
