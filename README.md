# Vibe Studio

Ambiente de desenvolvimento para Linux, com interface em português do Brasil, criado com Qt 6, C++20 e QML.

## Recursos atuais

- Tela inicial com criação de projetos .NET, abertura de pastas e clonagem Git.
- Integração GitHub dentro do Vibe Studio: autenticação oficial por Device Flow, pesquisa e seleção visual de repositórios públicos e privados.
- Clonagem por Git, sem depender do GitHub CLI e sem colar URLs.
- Modelos para Console, ASP.NET Core Web API, ASP.NET Core MVC e biblioteca de classes.
- Verificação manual de novas versões do Vibe Studio publicadas no GitHub Releases.
- Consulta dos metadados oficiais do .NET para comparar versões do SDK.
- Identidade visual própria em SVG.

## Requisitos

- CMake 3.21 ou superior
- Compilador C++20
- Qt 6.4 ou superior: Quick, Quick Controls, Widgets e Network
- Git
- .NET SDK 10 para criar projetos .NET

## Configuração da integração GitHub

A integração usa a API oficial do GitHub e OAuth Device Flow. Para habilitá-la, registre um OAuth App nas configurações de desenvolvedor da conta GitHub, habilite **Device Flow** e informe o **Client ID** quando o Vibe Studio solicitar. O Client ID é público; não coloque Client Secret no aplicativo desktop.

A autorização concede o escopo `repo`, necessário para listar e clonar repositórios privados aos quais a conta já tem acesso. O token é mantido apenas na memória durante a execução atual do Vibe Studio; ao reiniciar, será necessário autenticar novamente. O token não é gravado em arquivo de configuração nem incluído na URL remota ou nos argumentos do Git.

## Instalar no menu do Linux Mint

Para compilar e instalar o executável no perfil do usuário, criando um atalho no menu de aplicativos:

```bash
bash packaging/install-user.sh
```

Depois, abra **Menu → Desenvolvimento → Vibe Studio** ou pesquise por “Vibe Studio”. Não será necessário abrir o terminal novamente para iniciar o programa. O executável fica em `~/.local/bin/vibe-studio`.

Para remover o executável e o atalho:

```bash
bash packaging/uninstall-user.sh
```

## Compilar manualmente

```bash
sudo apt install git cmake g++ qt6-base-dev qt6-declarative-dev qt6-tools-dev
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
./build/vibe-studio
```

## Atualizações

A verificação do aplicativo consulta a versão mais recente publicada em GitHub Releases. Para que novas versões sejam detectadas, publique os instaladores e notas de versão em Releases.

A verificação do .NET consulta os metadados oficiais de lançamento da Microsoft. Ela informa se existe um SDK mais recente, mas não instala atualizações automaticamente.

## Estado do projeto

O Vibe Studio está em desenvolvimento. A tela inicial, operações básicas de criação e clonagem e consulta de atualizações estão em implementação; recursos avançados de editor, depuração, NuGet e integração LSP ainda precisam evoluir.


## Interface de trabalho

A branch `feat/vscode-workbench-shell` inicia a migração da tela principal para uma organização inspirada no Visual Studio Code:

- Activity Bar à esquerda para Explorer, Pesquisa, Git, Execução/Depuração e Extensões.
- Barra lateral contextual.
- Área central de edição com abas.
- Painel inferior para Problemas, Saída e Terminal.
- Barra de status inferior.
- Paleta de comandos com `Ctrl+Shift+P`.
- Atalhos iniciais para abrir, salvar, alternar a barra lateral e o painel.

Esta etapa entrega a estrutura visual e os comandos que já possuem implementação no serviço atual. Explorer de arquivos completo, terminal real, IntelliSense/Roslyn, depurador DAP, gerenciamento NuGet e catálogo de extensões continuam sendo etapas de implementação; os painéis correspondentes não devem ser interpretados como recursos concluídos.

## Direção de arquitetura

O objetivo funcional é oferecer uma experiência de IDE inspirada nos recursos do Visual Studio 2026, mantendo uma organização de interface familiar ao VS Code. A implementação permanece em C++20, Qt 6 e QML para compatibilidade com Linux Mint e Zorin OS.
