# Configurando o Google Antigravity no Linux

Guia prático e script auxiliar para instalar o **Google Antigravity** (v2.0+) no Linux — integrando o aplicativo ao menu de aplicativos, barra de tarefas/dock (GNOME / Zorin OS / Ubuntu) e terminal.

🌐 **Página no blog:** [tyagoalves.github.io/projetos/antigravity-no-linux](https://tyagoalves.github.io/projetos/antigravity-no-linux/)

> **Por que isso é necessário?**  
> A partir da versão 2.0, o Google distribui o Antigravity para Linux como um arquivo compactado (`.tar.gz`), e não mais via pacote `.deb` ou repositório APT (que atendia apenas a linha legada 1.x).

---

## Pré-requisitos

- Distribuição Linux com `glibc >= 2.28` (ex.: Zorin OS 18, Ubuntu 20+, Debian 10+, Fedora 36+)
- `python3` (opcional, usado para extrair o `icon.png` oficial de `resources/app.asar`; se ausente, usa ícone padrão `applications-development`)
- Pacote `.tar.gz` (ou pasta já extraída) baixado em [antigravity.google/download](https://antigravity.google/download)

---

## Opção 1: Instalação automática com o script (recomendado)

O script [`install-antigravity.sh`](./install-antigravity.sh):
- Aceita o arquivo `.tar.gz` **ou** a pasta já extraída (como `~/Downloads/Antigravity`, descendo automaticamente até `Antigravity-x64`)
- Detecta o executável real (`antigravity-app`)
- Extrai automaticamente o ícone oficial (`icon.png`) de dentro de `resources/app.asar`
- Cria o comando `antigravity` no terminal
- Registra a entrada `antigravity-app.desktop` no menu do sistema (compatível com o `desktopName` oficial do aplicativo)

### Instalação para o usuário atual (sem `sudo`, recomendada)

Instala em `~/.local/share/antigravity`, `~/.local/bin/antigravity` e `~/.local/share/applications/antigravity-app.desktop`:

```bash
chmod +x install-antigravity.sh
./install-antigravity.sh ~/Downloads/Antigravity
```

*(Ou passando o `.tar.gz` diretamente: `./install-antigravity.sh ~/Downloads/Antigravity*.tar.gz`.)*

### Instalação para todos os usuários (`/opt/antigravity`, com `sudo`)

```bash
chmod +x install-antigravity.sh
sudo ./install-antigravity.sh --system ~/Downloads/Antigravity
```

### Desinstalação

```bash
# Modo usuário
./install-antigravity.sh --user --uninstall

# Modo sistema
sudo ./install-antigravity.sh --system --uninstall

# Ajuda e flags disponíveis (como root, --system é selecionado automaticamente)
./install-antigravity.sh --help
```

---

## Opção 2: Instalação manual passo a passo

Exemplo instalando para o usuário atual. Para instalar em `/opt` com `sudo`, substitua `~/.local/share/antigravity` por `/opt/antigravity`, `~/.local/bin` por `/usr/local/bin`, `~/.local/share/icons` por `/usr/share/icons` e `~/.local/share/applications` por `/usr/share/applications` — e ajuste as permissões do sandbox: `sudo chown root:root /opt/antigravity/chrome-sandbox && sudo chmod 4755 /opt/antigravity/chrome-sandbox`.

### 1. Copiar a pasta extraída

```bash
mkdir -p ~/.local/share/antigravity ~/.local/bin ~/.local/share/icons/hicolor/512x512/apps ~/.local/share/applications
cp -a ~/Downloads/Antigravity/Antigravity-x64/. ~/.local/share/antigravity/
```

### 2. Criar o atalho de terminal (`PATH`) e preparar o ícone

```bash
ln -sf ~/.local/share/antigravity/antigravity-app ~/.local/bin/antigravity
# Se tiver o ícone PNG extraído, copie-o para ~/.local/share/icons/hicolor/512x512/apps/antigravity-app.png
# (ou use o script automático acima, que extrai o icon.png do resources/app.asar via Python 3).
# Caso prefira não extrair, troque a linha Icon= abaixo por: Icon=applications-development
```

### 3. Criar a entrada no menu de aplicativos (`.desktop`)

```bash
cat > ~/.local/share/applications/antigravity-app.desktop << EOF
[Desktop Entry]
Name=Antigravity
Comment=Antigravity - Agentic Desktop Application
Exec=${HOME}/.local/share/antigravity/antigravity-app %U
Icon=${HOME}/.local/share/icons/hicolor/512x512/apps/antigravity-app.png
Terminal=false
Type=Application
Categories=Development;IDE;
StartupNotify=true
StartupWMClass=antigravity
EOF
```

### 4. Atualizar o banco de aplicativos do sistema

```bash
update-desktop-database ~/.local/share/applications
```

---

## Atualizações futuras

Para atualizar o Antigravity no futuro:

1. Feche o aplicativo.
2. Baixe o novo `.tar.gz` em [antigravity.google/download](https://antigravity.google/download).
3. Rode novamente o script (`./install-antigravity.sh ~/Downloads/Antigravity-novo.tar.gz`).

Suas configurações, login e histórico ficam em `~/.gemini` e `~/.config` e permanecem intactos.

---

## CLI oficial (`agy`)

Para instalar também a interface de linha de comando oficial do Antigravity (`agy`):

```bash
curl -fsSL https://antigravity.google/cli/install.sh | bash
```
