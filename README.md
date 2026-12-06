# Dotfiles

Esse repositório contém meus arquivos de configuração pessoal (dotfiles) para diversos aplicativos e ferramentas que utilizo no meu ambiente de desenvolvimento e pessoal.

## Estrutura do Repositório

- `install/`: Scripts de instalação para configurar o ambiente.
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
- Ferramentas aplicadas ao config global do mise, via `mise use -g`
- Python 3.12–3.14 + versão padrão do uv, via `uv python install`
- Link do `zsh/my.zshrc` para `~/.zshrc` (com backup do arquivo anterior)

### Ferramentas gerenciadas

As versões de Go, Java, Node.js, pnpm, uv, Bun, ruff e ty são aplicadas
ao config global do mise (`~/.config/mise/config.toml`) pelo instalador,
com `mise use -g`. O Python continua sendo gerenciado pelo uv.

Para trocar uma versão nesta máquina:

```bash
mise use -g node@22
```

O comando atualiza o config global. O repositório não é alterado; para
reproduzir a mudança em outra máquina, ajuste a lista no
`install/linux-install.sh`.

> [!NOTE]
> Os scripts de instalação assumem uma distribuição Debian/Ubuntu (usam `apt`).
> Analise os scripts antes de executá-los para garantir que atendam às suas
> necessidades. As versões e ferramentas refletem o meu setup; ajuste a
> lista no `install/linux-install.sh` conforme o seu ambiente.

## Contribuição

Contribuições são bem-vindas! Sinta-se à vontade para abrir issues ou pull requests para melhorias, sugestões ou correções.

## Licença

Este projeto está licenciado sob a Licença Unlicense. Veja o arquivo [LICENSE](LICENSE) para mais detalhes.
