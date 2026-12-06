# Migração do repo para o mise — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fazer o repo de dotfiles refletir o ambiente real, com o mise como único gerenciador de runtimes e ferramentas de linguagem.

**Architecture:** Um `mise/config.toml` versionado vira a fonte de verdade e é linkado para `~/.config/mise/config.toml` pelo instalador. O `linux-install.sh` instala o mise, linka o config e roda `mise install`; o `zshrc` troca nvm/SDKMAN/bun/Go por `mise activate`. O Python continua com o uv, que o mise instala.

**Tech Stack:** zsh, bash, mise, uv, TOML.

**Spec:** `docs/superpowers/specs/2026-12-06-mise-migration-design.md`

> **Revisão 2026-12-06 (aplicada):** a abordagem de link do
> `mise/config.toml` descrita nas Tasks 1–4 foi substituída por
> `mise use -g` no instalador. O plano abaixo fica como registro
> histórico; a fonte atual é o spec.

## Global Constraints

- Alvos: Debian/Ubuntu + zsh; nada de macOS.
- Scripts precisam ser idempotentes: rodar duas vezes não pode duplicar backup nem reinstalar à toa.
- `mise/config.toml` **não** contém `python`; Python é do uv.
- Versões: `bun=latest`, `go=latest`, `java=temurin-25`, `node=26`, `pnpm=latest`, `ruff=latest`, `ty=latest`, `uv=latest`.
- Python via uv: `--default` + `3.12 3.13 3.14`.
- `~/.local/bin` precisa estar no PATH antes de `mise activate zsh`.
- Backup antes de sobrescrever `~/.config/mise/config.toml` e `~/.zshrc`.
- Não rodar `install/linux-pre-install.sh` (faz `apt upgrade`, `chsh` e reboot).

## Review Focus

- Máquina nova sem `~/.local/bin` no PATH: `zsh/my.zshrc` precisa exportar o PATH **antes** de `mise activate`, senão o shell novo não acha o mise. Coberto no Task 3.
- `~/.config/mise/config.toml` já existente: o instalador deve fazer backup só na primeira vez e detectar o link na segunda. Coberto no Task 2 (checagem de link) e Task 5 (simulação).
- `mise` instalado em outro lugar que não `~/.local/bin/mise`: o script precisa instalar e chamar o mesmo caminho absoluto. Coberto no Task 2 (`MISE_BIN`).
- Config linkado depois do `mise install`: instalaria as ferramentas do config antigo. O plano linka antes de instalar. Coberto no Task 2 e verificado no Task 5.
- `mise use -g` precisa escrever no arquivo do repo através do symlink. Coberto no Task 2 (link absoluto) e Task 5 (`readlink`).

---

### Task 1: Versionar a configuração do mise

**Files:**
- Create: `mise/config.toml`
- Add: `docs/superpowers/specs/2026-12-06-mise-migration-design.md`
- Add: `docs/superpowers/plans/2026-12-06-mise-migration.md`

**Interfaces:**
- Produces: o caminho `mise/config.toml`, consumido pelo Task 2 (`$REPO_ROOT/mise/config.toml`).

- [ ] **Step 1: Criar a branch de trabalho**

```bash
git switch -c feat/mise-migration
```

- [ ] **Step 2: Criar `mise/config.toml` com exatamente este conteúdo**

```toml
[tools]
bun = "latest"
go = "latest"
java = "temurin-25"
node = "26"
pnpm = "latest"
ruff = "latest"
ty = "latest"
uv = "latest"
```

- [ ] **Step 3: Validar o TOML**

Run:
```bash
python3 -c "import tomllib; print(sorted(tomllib.load(open('mise/config.toml','rb'))['tools']))"
```
Expected:
```
['bun', 'go', 'java', 'node', 'pnpm', 'ruff', 'ty', 'uv']
```

- [ ] **Step 4: Confirmar que o mise lê o arquivo (sandbox, sem tocar no config real)**

Run:
```bash
rm -rf /tmp/opencode/mise-verify && mkdir -p /tmp/opencode/mise-verify/mise
cp mise/config.toml /tmp/opencode/mise-verify/mise/config.toml
XDG_CONFIG_HOME=/tmp/opencode/mise-verify mise config ls | grep /tmp/opencode/mise-verify/mise/config.toml
```
Expected: linha contendo `bun, go, java, node, pnpm, ruff, ty, uv`.

- [ ] **Step 5: Commit**

```bash
git add mise/config.toml docs/superpowers/specs/2026-12-06-mise-migration-design.md docs/superpowers/plans/2026-12-06-mise-migration.md
git commit -m "chore: versiona configuração do mise"
```

---

### Task 2: Instalar e linkar o mise no fluxo de setup

**Files:**
- Modify: `install/linux-pre-install.sh`
- Modify: `install/linux-install.sh`

**Interfaces:**
- Consumes: `mise/config.toml` do Task 1.
- Produces: `$MISE_BIN` (`$HOME/.local/bin/mise`), usado no fim do script para `--version`, `config ls` e `exec -- uv`.

- [ ] **Step 1: Adicionar `unzip` e `xz-utils` ao pre-install**

Em `install/linux-pre-install.sh`, trocar:

```bash
sudo apt install -y gh zsh curl git
```

por:

```bash
sudo apt install -y gh zsh curl git unzip xz-utils
```

- [ ] **Step 2: Adicionar o bloco do mise em `install/linux-install.sh`**

Inserir depois do bloco do Starship e antes do bloco "Install the repository Zsh config":

```zsh
# Install mise
MISE_BIN="$HOME/.local/bin/mise"
if [[ -x "$MISE_BIN" ]]; then
    echo "✅ mise is already installed."
else
    echo "📦 Installing mise..."
    curl -fsSL https://mise.run | sh
    echo "✅ mise installed successfully."
fi

# Link the repository mise config to the global config
MISE_CONFIG_SOURCE="$REPO_ROOT/mise/config.toml"
MISE_CONFIG_TARGET="$HOME/.config/mise/config.toml"

if [[ ! -f "$MISE_CONFIG_SOURCE" ]]; then
    echo "❌ $MISE_CONFIG_SOURCE not found."
    exit 1
fi

mkdir -p "$(dirname "$MISE_CONFIG_TARGET")"

if [[ -L "$MISE_CONFIG_TARGET" && "$(readlink "$MISE_CONFIG_TARGET")" == "$MISE_CONFIG_SOURCE" ]]; then
    echo "✅ ~/.config/mise/config.toml is already linked to the repository config."
else
    if [[ -e "$MISE_CONFIG_TARGET" || -L "$MISE_CONFIG_TARGET" ]]; then
        MISE_BACKUP="$MISE_CONFIG_TARGET.backup.$(date +%Y%m%d%H%M%S)"
        echo "📦 Backing up existing mise config to $MISE_BACKUP"
        mv "$MISE_CONFIG_TARGET" "$MISE_BACKUP"
    fi

    echo "🔗 Linking $MISE_CONFIG_SOURCE -> $MISE_CONFIG_TARGET"
    ln -s "$MISE_CONFIG_SOURCE" "$MISE_CONFIG_TARGET"
fi

# Install the tools from the mise config
echo "📦 Installing mise tools..."
"$MISE_BIN" install --yes

# Install Python interpreters with uv (Python stays under uv, not mise)
"$MISE_BIN" exec -- uv python install --default
"$MISE_BIN" exec -- uv python install 3.12 3.13 3.14
```

- [ ] **Step 3: Adicionar as verificações no fim de `install/linux-install.sh`**

Junto do bloco "Verify installations", acrescentar:

```zsh
"$MISE_BIN" --version
"$MISE_BIN" config ls
"$MISE_BIN" exec -- uv python list
```

- [ ] **Step 4: Checar a sintaxe dos dois scripts**

Run:
```bash
bash -n install/linux-pre-install.sh
zsh -n install/linux-install.sh
```
Expected: nenhuma saída e exit 0.

- [ ] **Step 5: Verificar a lógica de link (sem tocar no config real)**

Run:
```bash
tmp="$(mktemp -d)"
mkdir -p "$tmp/.config/mise"
printf '[tools]\nnode = "26"\n' > "$tmp/.config/mise/config.toml"
target="$tmp/.config/mise/config.toml"
source="$(pwd)/mise/config.toml"
# primeira execução: backup + link
mv "$target" "$target.backup"
ln -s "$source" "$target"
# segunda execução: detecta o link e não cria outro backup
[[ -L "$target" && "$(readlink "$target")" == "$source" ]]
ls "$tmp/.config/mise" | grep -E 'config\.toml(\.backup)?$'
rm -rf "$tmp"
```
Expected: exit 0 e as duas entradas (`config.toml` e `config.toml.backup`).

- [ ] **Step 6: Commit**

```bash
git add install/linux-pre-install.sh install/linux-install.sh
git commit -m "feat: instala e configura o mise no setup"
```

---

### Task 3: Trocar os gerenciadores antigos por `mise activate` no zshrc

**Files:**
- Modify: `zsh/my.zshrc`

**Interfaces:**
- Consumes: `$HOME/.local/bin/mise` instalado pelo Task 2.
- Produces: shell com `mise activate zsh` e `~/.local/bin` no PATH.

- [ ] **Step 1: Remover do `zsh/my.zshrc` os blocos do uv env, nvm, bun, SDKMAN e Go**

Remover:

```zsh
[[ -f "$HOME/.local/bin/env" ]] && . "$HOME/.local/bin/env"

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

#THIS MUST BE AT THE END OF THE FILE FOR SDKMAN TO WORK!!!
export SDKMAN_DIR="$HOME/.sdkman"
[[ -s "$HOME/.sdkman/bin/sdkman-init.sh" ]] && source "$HOME/.sdkman/bin/sdkman-init.sh"
```

e também:

```zsh
# Go (official tarball)
if [[ -d "/usr/local/go/bin" ]]; then
    export PATH="/usr/local/go/bin:$PATH"
fi
```

- [ ] **Step 2: Adicionar o PATH de `~/.local/bin` no lugar do bloco do uv env**

Onde estava a linha do `~/.local/bin/env`, deixar:

```zsh
export PATH="$HOME/.local/bin:$PATH"
```

- [ ] **Step 3: Adicionar o `mise activate` no fim do arquivo**

No fim de `zsh/my.zshrc`, depois do bloco do Homebrew, acrescentar:

```zsh
# mise
eval "$(mise activate zsh)"
```

- [ ] **Step 4: Validar a sintaxe**

Run:
```bash
zsh -n zsh/my.zshrc
```
Expected: nenhuma saída e exit 0.

- [ ] **Step 5: Confirmar que não sobrou gerenciador antigo e que o mise está ativo**

Run:
```bash
! grep -nE 'NVM_DIR|SDKMAN_DIR|BUN_INSTALL|/usr/local/go/bin|\.local/bin/env' zsh/my.zshrc
grep -n 'export PATH="$HOME/.local/bin:$PATH"' zsh/my.zshrc
grep -n 'mise activate zsh' zsh/my.zshrc
```
Expected: os dois `grep` encontram uma linha cada; o `! grep` sai 0.

- [ ] **Step 6: Commit**

```bash
git add zsh/my.zshrc
git commit -m "refactor: troca nvm, sdkman, bun e go por mise"
```

---

### Task 4: Remover `languages/` e atualizar o README

**Files:**
- Delete: `languages/golang/install.sh`, `languages/java/install.sh`, `languages/node/install.sh`, `languages/python/install.sh`
- Modify: `README.md`

**Interfaces:**
- Consumes: nomes de arquivos e comportamento dos Tasks 1–3.

- [ ] **Step 1: Remover o diretório `languages/`**

```bash
git rm -r languages
```

- [ ] **Step 2: Atualizar a seção "Estrutura do Repositório"**

Trocar a lista por:

```markdown
- `install/`: Scripts de instalação para configurar o ambiente.
- `mise/`: Configuração de versões e ferramentas gerenciadas pelo mise.
- `zed/`: Configurações do editor Zed.
- `zsh/`: Configurações do Zsh.
```

- [ ] **Step 3: Atualizar os passos 3–5 da instalação**

No passo 3, a lista de pacotes do pre-install passa a incluir:

```markdown
- Git
- GitHub CLI
- curl
- ZSH
- unzip e xz-utils
```

No passo 5, a lista do `linux-install.sh` passa a ser:

```markdown
- Oh My Zsh
- Plugins do ZSH (Zinit, fast-syntax-highlighting, autosuggestions, completions)
- Starship prompt
- mise (gerenciador de versões)
- Link de `mise/config.toml` para `~/.config/mise/config.toml` (com backup)
- Ferramentas do `mise/config.toml`, via `mise install`
- Python 3.12–3.15 via `uv python install`
- Link do `zsh/my.zshrc` para `~/.zshrc` (com backup do arquivo anterior)
```

- [ ] **Step 4: Substituir a seção "Instalação de Linguagens" por "Ferramentas gerenciadas"**

```markdown
### Ferramentas gerenciadas

As versões de Go, Java, Node.js, pnpm, uv, Bun, ruff e ty ficam em
`mise/config.toml`. O Python continua sendo gerenciado pelo uv.

Para trocar uma versão:

```bash
mise use -g node@22
```

Como `~/.config/mise/config.toml` aponta para o arquivo do repositório,
o comando atualiza o `mise/config.toml` versionado.

> [!NOTE]
> Os scripts de instalação assumem uma distribuição Debian/Ubuntu (usam `apt`).
> Analise os scripts antes de executá-los para garantir que atendam às suas
> necessidades. As versões e ferramentas refletem o meu setup; ajuste o
> `mise/config.toml` conforme o seu ambiente.
```

- [ ] **Step 5: Verificar que não restaram referências aos scripts antigos**

Run:
```bash
test ! -d languages
! grep -RniE 'languages/|nvm|sdkman' README.md install zsh mise
```
Expected: exit 0 nos dois comandos.

- [ ] **Step 6: Commit**

```bash
git add -A
git commit -m "docs: atualiza README para o fluxo com mise"
```

---

### Task 5: Verificação final do repo

**Files:** nenhum (só verificação)

- [ ] **Step 1: Checar sintaxe de tudo**

Run:
```bash
bash -n install/linux-pre-install.sh
zsh -n install/linux-install.sh
zsh -n zsh/my.zshrc
```
Expected: nenhuma saída.

- [ ] **Step 2: Checar whitespace e conflitos**

Run:
```bash
git diff --check main...HEAD
git status --short
```
Expected: `git diff --check` sem saída; `git status` limpo.

- [ ] **Step 3: Simular o `mise install` com o config do repo (sem instalar nada)**

Run:
```bash
rm -rf /tmp/opencode/mise-verify && mkdir -p /tmp/opencode/mise-verify/mise
cp mise/config.toml /tmp/opencode/mise-verify/mise/config.toml
XDG_CONFIG_HOME=/tmp/opencode/mise-verify mise install --dry-run
```
Expected: lista `bun`, `go`, `java`, `node`, `pnpm`, `ruff`, `ty`, `uv` (os que já existem aparecem como já instalados).

- [ ] **Step 4: Verificar que o `mise activate` funciona com o PATH correto**

Run:
```bash
zsh -c 'export PATH="$HOME/.local/bin:$PATH"; eval "$(mise activate zsh)"; command -v mise node uv pnpm'
```
Expected: quatro caminhos, todos resolvidos; os de node/uv/pnpm vindos de `~/.local/share/mise/`.

- [ ] **Step 5: Revisar o diff completo**

Run:
```bash
git log --oneline main..HEAD
git diff --stat main...HEAD
```
Expected: quatro commits (Tasks 1–4) e só os arquivos previstos.

---

## Aplicar na máquina atual (fora do escopo do repo)

O repo fica pronto com o Task 5. Para esta máquina passar a usar o config
versionado, rode **só o bloco do mise** do `linux-install.sh` (link +
`mise install`), não o script inteiro: seu `~/.zshrc` atual tem blocos
locais (laravel, tailscale) que não estão no repo e seriam substituídos
pelo backup. Antes de rodar, confirme com o usuário.
