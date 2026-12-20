# Configurando o Google Antigravity no Linux

Guia prático e script auxiliar para instalar o **Google Antigravity** (v2.0+) no sistema Linux — integrando o aplicativo ao menu de aplicativos, barra de tarefas e terminal.

> **Por que isso é necessário?**  
> A partir da versão 2.0, o Google distribui o Antigravity para Linux como um arquivo compactado (`.tar.gz`), e não mais via pacote `.deb` ou repositório APT (que atendia apenas a linha legada 1.x).

---

## Pré-requisitos

- Distribuição Linux baseada em Debian/Ubuntu (ex.: Zorin OS, Ubuntu 20+, Linux Mint, Pop!_OS), Fedora 36+ ou similar com `glibc >= 2.28`
- Arquivo `.tar.gz` baixado em [antigravity.google/download](https://antigravity.google/download)

> **Importante:** se o Antigravity estiver aberto a partir da pasta `Downloads`, feche o aplicativo antes de movê-lo ou rodar o script.

---

## Opção 1: Instalação automática com o script

O script [`install-antigravity.sh`](./install-antigravity.sh) detecta o executável e o ícone automaticamente, instala em `/opt/antigravity`, cria o comando `antigravity` no terminal e adiciona o ícone ao menu do sistema.

### Passando o arquivo `.tar.gz`

```bash
chmod +x install-antigravity.sh
sudo ./install-antigravity.sh ~/Downloads/Antigravity*.tar.gz
```

### Passando a pasta já extraída

```bash
chmod +x install-antigravity.sh
sudo ./install-antigravity.sh ~/Downloads/Antigravity
```

### Desinstalação

```bash
sudo ./install-antigravity.sh --uninstall
```

---

## Opção 2: Instalação manual passo a passo

### 1. Extrair e mover para `/opt/antigravity`

```bash
tar -xzf ~/Downloads/Antigravity*.tar.gz -C /tmp/antigravity-extract
sudo mv /tmp/antigravity-extract/* /opt/antigravity
```

*(Se você já extraiu em `~/Downloads`, basta mover a pasta diretamente com `sudo mv ~/Downloads/PastaDoAntigravity /opt/antigravity`.)*

### 2. Criar o atalho de terminal (`PATH`)

Verifique o nome do binário dentro de `/opt/antigravity` (`Antigravity` ou `antigravity`) e crie o link simbólico:

```bash
sudo ln -sf /opt/antigravity/Antigravity /usr/local/bin/antigravity
```

### 3. Criar a entrada no menu de aplicativos (`.desktop`)

```bash
sudo tee /usr/share/applications/antigravity.desktop > /dev/null << 'EOF'
[Desktop Entry]
Name=Google Antigravity
Comment=AI-first development platform
Exec=/opt/antigravity/Antigravity %U
Icon=/opt/antigravity/resources/app/icon.png
Terminal=false
Type=Application
Categories=Development;Utility;
StartupNotify=true
StartupWMClass=Antigravity
EOF
```

*(Caso o ícone esteja em outro subdiretório, encontre o caminho exato com `find /opt/antigravity -name "*.png"`.)*

### 4. Atualizar o banco de aplicativos do sistema

```bash
sudo update-desktop-database /usr/share/applications
```

---

## Atualizações futuras

Para atualizar o Antigravity no futuro:

1. Feche o aplicativo.
2. Baixe o novo `.tar.gz` em [antigravity.google/download](https://antigravity.google/download).
3. Rode novamente o script (`sudo ./install-antigravity.sh ~/Downloads/Antigravity-novo.tar.gz`) ou substitua o conteúdo de `/opt/antigravity`.

Suas configurações, login e histórico ficam armazenados na sua pasta pessoal (`~/.gemini` e `~/.config`) e permanecem intactos.

---

## CLI oficial (`agy`)

Se você também quiser instalar a interface de linha de comando oficial do Antigravity (`agy`), utilize o instalador oficial do Google:

```bash
curl -fsSL https://antigravity.google/cli/install.sh | bash
```
