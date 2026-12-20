#!/usr/bin/env bash
set -euo pipefail

INSTALL_DIR="/opt/antigravity"
BIN_LINK="/usr/local/bin/antigravity"
DESKTOP_FILE="/usr/share/applications/antigravity.desktop"

usage() {
  cat << 'EOF'
Uso:
  sudo ./install-antigravity.sh <caminho-para-tar.gz-ou-pasta-extraida>
  sudo ./install-antigravity.sh --uninstall

Exemplos:
  sudo ./install-antigravity.sh ~/Downloads/Antigravity.tar.gz
  sudo ./install-antigravity.sh ~/Downloads/Antigravity
EOF
}

require_root() {
  if [[ "${EUID}" -ne 0 ]]; then
    echo "Erro: execute este script com sudo." >&2
    exit 1
  fi
}

uninstall() {
  require_root
  echo "Removendo Google Antigravity do sistema..."
  rm -rf "${INSTALL_DIR}"
  rm -f "${BIN_LINK}"
  rm -f "${DESKTOP_FILE}"
  if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
  fi
  echo "Concluído. Seus dados pessoais em ~/.gemini e ~/.config foram preservados."
}

if [[ "${#}" -ne 1 ]]; then
  usage
  exit 1
fi

if [[ "$1" == "--help" || "$1" == "-h" ]]; then
  usage
  exit 0
fi

if [[ "$1" == "--uninstall" ]]; then
  uninstall
  exit 0
fi

require_root

SOURCE_PATH="$1"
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

CONTENT_DIR=""

if [[ -f "${SOURCE_PATH}" ]]; then
  echo "Extraindo arquivo ${SOURCE_PATH}..."
  TMP_DIR="$(mktemp -d)"
  tar -xzf "${SOURCE_PATH}" -C "${TMP_DIR}"
  # Se houver uma única subpasta dentro do tar.gz, usa ela como raiz
  shopt -s nullglob dotglob
  entries=("${TMP_DIR}"/*)
  shopt -u nullglob dotglob
  if [[ "${#entries[@]}" -eq 1 && -d "${entries[0]}" ]]; then
    CONTENT_DIR="${entries[0]}"
  else
    CONTENT_DIR="${TMP_DIR}"
  fi
elif [[ -d "${SOURCE_PATH}" ]]; then
  CONTENT_DIR="${SOURCE_PATH}"
else
  echo "Erro: informe um arquivo .tar.gz válido ou um diretório extraído." >&2
  exit 1
fi

echo "Instalando em ${INSTALL_DIR}..."
rm -rf "${INSTALL_DIR}"
mkdir -p "${INSTALL_DIR}"
cp -a "${CONTENT_DIR}/." "${INSTALL_DIR}/"

# Detecta o executável principal
EXEC_PATH=""
for candidate in \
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

# Ajusta permissão do chrome-sandbox caso exista
if [[ -f "${INSTALL_DIR}/chrome-sandbox" ]]; then
  chown root:root "${INSTALL_DIR}/chrome-sandbox"
  chmod 4755 "${INSTALL_DIR}/chrome-sandbox"
fi

# Detecta o ícone
ICON_PATH=""
for candidate in \
  "${INSTALL_DIR}/resources/app/icon.png" \
  "${INSTALL_DIR}/resources/app/resources/linux/code.png" \
  "${INSTALL_DIR}/resources/icon.png"; do
  if [[ -f "${candidate}" ]]; then
    ICON_PATH="${candidate}"
    break
  fi
done

if [[ -z "${ICON_PATH}" ]]; then
  ICON_PATH="$(find "${INSTALL_DIR}" -maxdepth 4 -iname "*icon*.png" -o -iname "*antigravity*.png" 2>/dev/null | head -n 1 || true)"
fi
ICON_PATH="${ICON_PATH:-applications-development}"

echo "Criando link simbólico em ${BIN_LINK}..."
ln -sf "${EXEC_PATH}" "${BIN_LINK}"

echo "Criando entrada de menu em ${DESKTOP_FILE}..."
cat > "${DESKTOP_FILE}" << EOF
[Desktop Entry]
Name=Google Antigravity
Comment=AI-first development platform
Exec=${EXEC_PATH} %U
Icon=${ICON_PATH}
Terminal=false
Type=Application
Categories=Development;Utility;
StartupNotify=true
StartupWMClass=Antigravity
EOF

if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
fi

echo "Google Antigravity instalado com sucesso!"
echo "Executável: ${EXEC_PATH}"
echo "Ícone:      ${ICON_PATH}"
echo "Você já pode abrir pelo menu de aplicativos ou digitando 'antigravity' no terminal."
