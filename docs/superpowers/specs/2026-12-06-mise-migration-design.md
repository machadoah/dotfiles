# Migração do repo para o mise

Data: 2026-12-06
Status: proposto

## Intenção

O ambiente pessoal já usa o mise como gerenciador de versões
(`~/.config/mise/config.toml` com go, java, node, pnpm e uv). O repo de
dotfiles ainda instala nvm, SDKMAN, Go por tarball e Python pelo uv.

Esta mudança faz o repo refletir o ambiente real: o mise passa a ser a
única fonte de verdade para runtimes e ferramentas de linguagem.

## Objetivos

- Versionar a configuração do mise no repo (`mise/config.toml`).
- Instalar e ativar o mise pelo fluxo de instalação existente.
- Manter o Python sob o uv, sem duplicar interpretadores no mise.
- Deixar o `zsh/my.zshrc` sem os gerenciadores antigos.
- Atualizar o README para o novo fluxo.

## Não-objetivos

- Fixar versões de patch exatas (usar major/`latest`).
- Suportar macOS ou distros que não sejam Debian/Ubuntu.
- Manter compatibilidade com nvm, SDKMAN, tarball do Go ou uv avulso.

## Anti-objetivos

- Sobrescrever o `~/.config/mise/config.toml` atual sem backup.
- Deixar dois gerenciadores ativos para o mesmo runtime.
- Instalar a mesma ferramenta em dois lugares.
- Instalar Python pelo mise e pelo uv ao mesmo tempo.

## Restrições

- Scripts assumem Debian/Ubuntu e zsh (como hoje).
- `linux-install.sh` roda depois do `linux-pre-install.sh`.
- Scripts precisam ser idempotentes e legíveis.

## Abordagens consideradas

1. **Centralizar no mise (escolhida).** Um `mise/config.toml` no repo,
   linkado para `~/.config/mise/config.toml`; scripts por linguagem
   removidos. Menos duplicação e uma fonte de verdade só.
2. **Manter um script por linguagem.** Cada `languages/*/install.sh`
   viraria wrapper de `mise use -g`. Preserva a estrutura atual, mas
   espalha as versões e duplica responsabilidade.
3. **Só compatibilizar o zshrc.** Remover nvm/SDKMAN/bun do shell e
   adicionar `mise activate`, sem versionar nada. Rápido, porém o repo
   continua sem representar o ambiente.

A opção 1 elimina a duplicação que o mise existe para resolver.

## Desenho

### Configuração

Novo arquivo `mise/config.toml`:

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

As versões espelham o que está instalado hoje, mais as ferramentas do
Zed (ruff, ty) que os scripts antigos instalavam. Python não entra aqui:
continua com o uv (ver abaixo).

### Python

O uv já gerencia os interpretadores na máquina
(`~/.local/share/uv/python`, com links em `~/.local/bin`). O mise instala
apenas o binário do uv; os Pythons continuam sendo responsabilidade dele.

Depois do `mise install`, o script roda:

```bash
mise exec -- uv python install --default
mise exec -- uv python install 3.12 3.13 3.14
```

O `--default` instala o estável mais recente e o define como padrão; os
demais ficam disponíveis para projetos. Assim o repo cobre os 3.12–3.15
que já existem na máquina, sem duplicar interpretadores.

### Instalação

`install/linux-install.sh` ganha quatro passos, no mesmo estilo
idempotente do script atual:

1. Instalar o mise via `https://mise.run` se `~/.local/bin/mise` não
   existir.
2. Criar `~/.config/mise/` e linkar `mise/config.toml` do repo para
   `~/.config/mise/config.toml`, com backup do arquivo existente
   (mesmo padrão do `.zshrc`).
3. Rodar `mise install --yes` e verificar `mise --version` / `mise ls`.
4. Rodar os `uv python install` acima e verificar com `uv python list`.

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
  instala o mise e as ferramentas; a seção "Instalação de Linguagens"
  sai e dá lugar a uma lista das ferramentas gerenciadas e à instrução
  de trocar versão com `mise use -g`.

## Decisões minhas

- **Java = `temurin-25`**, não 17: é a versão do ambiente real, embora o
  README antigo citasse 17.
- **Node = `26`** e Go/uv/pnpm/bun/ruff/ty = `latest`: espelha o config
  global atual.
- **Sem Yarn/corepack**: o config global usa pnpm; Yarn pode ser
  adicionado depois com `mise use -g yarn@...` se fizer falta.
- **Python continua com o uv**: o mise instala o uv, mas os
  interpretadores vêm de `uv python install`. Evita dois gerenciadores
  para o mesmo runtime e preserva o que já existe na máquina.
- **`~/.local/bin` explícito no PATH**: ali ficam o binário do mise e os
  links dos Pythons do uv; sem isso nenhum dos dois aparece numa sessão
  nova.

## O que fica em aberto

- Se o Yarn for necessário no dia a dia, incluir `yarn` no
  `mise/config.toml`.
