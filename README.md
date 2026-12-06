# Dotfiles

Esse repositório contém meus arquivos de configuração pessoal (dotfiles) para diversos aplicativos e ferramentas que utilizo no meu ambiente de desenvolvimento e pessoal.

## Estrutura do Repositório

- `install/`: Scripts de instalação para configurar o ambiente.
- `mise/`: Configuração de versões e ferramentas gerenciadas pelo mise.
- `zed/`: Configurações do editor Zed.
- `zsh/`: Configurações do Zsh.

## Instalação

Para instalar os dotfiles, clone este repositório e execute o script de instalação:

1.  Clone o repositório:

```bash
gh repo clone machadoah/dotfiles
```

2.  Navegue até o diretório do repositório:

```bash
cd dotfiles
```

3.  Execute o script de pré-instalação para Linux:

```bash
./install/linux-pre-install.sh
```

Nele será instalado e configurado:

- Git
- GitHub CLI
- curl
- ZSH
- unzip e xz-utils

4.  Após a execução do script, você será perguntado se deseja reiniciar o sistema para aplicar as mudanças.

5.  Após o reinício, você deve executar o script principal de instalação:

```bash
./install/linux-install.sh
```

Nele será configurado:

- Oh My Zsh
- Plugins do ZSH (Zinit, fast-syntax-highlighting, autosuggestions, completions)
- Starship prompt
- mise (gerenciador de versões)
- Link de `mise/config.toml` para `~/.config/mise/config.toml` (com backup)
- Ferramentas do `mise/config.toml`, via `mise install`
- Python 3.12–3.15 via `uv python install`
- Link do `zsh/my.zshrc` para `~/.zshrc` (com backup do arquivo anterior)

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

## Contribuição

Contribuições são bem-vindas! Sinta-se à vontade para abrir issues ou pull requests para melhorias, sugestões ou correções.

## Licença

Este projeto está licenciado sob a Licença Unlicense. Veja o arquivo [LICENSE](LICENSE) para mais detalhes.
