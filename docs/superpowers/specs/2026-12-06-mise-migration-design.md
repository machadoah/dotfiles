# Migração do repo para o mise

Data: 2026-12-06
Status: implementado

## Intenção

O ambiente pessoal já usa o mise como gerenciador de versões
(`~/.config/mise/config.toml` com go, java, node, pnpm e uv). O repo de
dotfiles ainda instala nvm, SDKMAN, Go por tarball e Python pelo uv.

Esta mudança faz o repo refletir o ambiente real: o mise passa a ser a
única fonte de verdade para runtimes e ferramentas de linguagem.

## Objetivos

- Aplicar as versões do mise pelo instalador, via `mise use -g`.
- Instalar e ativar o mise pelo fluxo de instalação existente.
- Manter o Python sob o uv, sem duplicar interpretadores no mise.
- Deixar o `zsh/my.zshrc` sem os gerenciadores antigos.
- Atualizar o README para o novo fluxo.

## Não-objetivos

- Fixar versões de patch exatas (usar major/`latest`).
- Suportar macOS ou distros que não sejam Debian/Ubuntu.
- Manter compatibilidade com nvm, SDKMAN, tarball do Go ou uv avulso.

## Anti-objetivos

- Linkar o `~/.config/mise/config.toml` ao repo ou sobrescrevê-lo.
- Deixar dois gerenciadores ativos para o mesmo runtime.
- Instalar a mesma ferramenta em dois lugares.
- Instalar Python pelo mise e pelo uv ao mesmo tempo.

## Restrições

- Scripts assumem Debian/Ubuntu e zsh (como hoje).
- `linux-install.sh` roda depois do `linux-pre-install.sh`.
- Scripts precisam ser idempotentes e legíveis.
- O config global do mise é estado da máquina; o repo é a receita.

## Abordagens consideradas

1. **Receita no instalador (escolhida).** O repo não guarda TOML do mise;
   o `linux-install.sh` aplica `mise use -g` com a lista de ferramentas.
   O config global continua da máquina, sem duplicação e sem link.
2. **TOML no repo via `conf.d`.** Manter um `mise/config.toml` e copiá-lo
   para `~/.config/mise/conf.d/`. Declarativo, mas duplica entradas que já
   existem no `config.toml` e exige re-rodar o instalador para sincronizar.
3. **Link do config global para o repo.** Descartada: faz um
   `mise use -g` rotineiro sujar o repo, mistura estado da máquina com
   repositório e arrasta lógica de backup/symlink.

A opção 1 é a que menos acopla: o repo descreve como montar o ambiente, e
o mise continua sendo o dono do estado global.

## Desenho

### Ferramentas

O instalador aplica, no config global:

```zsh
mise use -g --yes \
    bun@latest \
    go@latest \
    java@temurin-25 \
    node@26 \
    pnpm@latest \
    ruff@latest \
    ty@latest \
    uv@latest
```

`mise use -g` preserva outras entradas do config global e instala o que
falta. Python não entra nessa lista: continua com o uv (ver abaixo).

### Python

O uv é o dono dos interpretadores. O mise instala apenas o binário do uv;
os Pythons continuam sendo responsabilidade dele.

Depois do `mise use -g`, o script roda:

```bash
mise exec -- uv python install --default
mise exec -- uv python install 3.12 3.13 3.14
```

O `--default` instala o estável mais recente e o define como padrão; os
demais ficam disponíveis para projetos. O script baixa os interpretadores
se ainda não existirem.

### Instalação

`install/linux-install.sh` ganha três passos, no mesmo estilo idempotente
do script atual:

1. Instalar o mise via `https://mise.run` se não existir, respeitando
   `MISE_INSTALL_PATH` ou um `mise` já presente no PATH.
2. Aplicar as ferramentas com `mise use -g --yes` (lista acima).
3. Rodar os `uv python install` e verificar com `mise --version`,
   `mise ls -g` e `uv python list`.

`install/linux-pre-install.sh` passa a instalar `unzip` e `xz-utils`
junto dos pacotes atuais, porque plugins do mise podem precisar deles.

### Shell

Em `zsh/my.zshrc`:

- Remover o bloco do nvm, o bloco do bun, o bloco do SDKMAN, o
  `/usr/local/go/bin` e o `source` de `~/.local/bin/env`.
- Adicionar `export PATH="$HOME/.local/bin:$PATH"` (o mise fica ali) e
  `eval "$(mise activate zsh)"` no fim do arquivo.
- Manter Starship, Zinit, opencode e Homebrew como estão.

### Remoções e documentação

- Apagar `languages/` (quatro scripts).
- Reescrever a seção de instalação do README: o `linux-install.sh` agora
  instala o mise e aplica as ferramentas com `mise use -g`; a seção
  "Instalação de Linguagens" sai e dá lugar a "Ferramentas gerenciadas".

## Decisões minhas

- **Java = `temurin-25`**, não 17: é a versão do ambiente real, embora o
  README antigo citasse 17.
- **Node = `26`** e Go/uv/pnpm/bun/ruff/ty = `latest`: espelha o config
  global atual.
- **Sem Yarn/corepack**: o config global usa pnpm; Yarn pode ser
  adicionado depois com `mise use -g yarn@...` se fizer falta.
- **Sem link com o config global**: o instalador aplica `mise use -g`; o
  repo não vira o `~/.config/mise/config.toml`.
- **Python continua com o uv**: o mise instala o uv, mas os
  interpretadores vêm de `uv python install`. Evita dois gerenciadores
  para o mesmo runtime.
- **`~/.local/bin` explícito no PATH**: ali ficam o binário do mise e os
  links dos Pythons do uv; sem isso nenhum dos dois aparece numa sessão
  nova.

## O que fica em aberto

- Se o Yarn for necessário no dia a dia, incluir `yarn@latest` na lista
  do `install/linux-install.sh`.
