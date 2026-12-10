# Vibe Studio

Ambiente de desenvolvimento para Linux, com interface em português do Brasil, criado com Qt 6, C++20 e QML.

## Recursos atuais

- Tela inicial com criação de projetos .NET, abertura de pastas e clonagem Git.
- Integração GitHub dentro do Vibe Studio: autenticação oficial por Device Flow, pesquisa e seleção visual de repositórios públicos e privados.
- Clonagem por Git, sem depender do GitHub CLI e sem colar URLs.
- Modelos para Console, ASP.NET Core Web API, ASP.NET Core MVC e biblioteca de classes.
- Verificação manual de novas versões do Vibe Studio publicadas no GitHub Releases.
- Consulta dos metadados oficiais do .NET para comparar versões do SDK.
- Explorador recursivo de arquivos com exclusão de pastas geradas comuns.
- Editor com abas, indicador de alterações não salvas, realce lexical, localizar/substituir, salvar como e atalhos de teclado.
- Completion, diagnósticos, definição e hover via LSP para C#, C/C++, JavaScript/TypeScript e Python.
- Depuração .NET via DAP com breakpoints, pilha, variáveis e execução passo a passo quando `netcoredbg` está instalado.
- Painel de comandos assíncrono e ações para build, teste, execução, pacotes NuGet e operações Git (status, diff, stage, commit, branch, pull e push).
- Lista persistente de projetos recentes.
- Identidade visual própria em SVG.

## Requisitos

- CMake 3.21 ou superior
- Compilador C++20
- Qt 6.4 ou superior: Quick, Quick Controls, Widgets e Network
- Git
- .NET SDK 10 para criar projetos .NET

Servidores de linguagem e o depurador são opcionais e precisam estar disponíveis no `PATH`: `csharp-ls`, `clangd`, `typescript-language-server` (com TypeScript), `pyright-langserver` e `netcoredbg`. O Vibe Studio mostra uma mensagem quando um servidor selecionado não está instalado.

O painel executa cada comando como um processo separado no diretório do projeto e permite cancelar o processo. Ele não é um emulador de terminal interativo; programas que precisam de TTY não são compatíveis.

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

O Vibe Studio está em desenvolvimento e não é uma implementação completa do Visual Studio. Ainda faltam refatorações avançadas, execução e cobertura de testes em segundo plano, profiling, extensões, colaboração e ferramentas Microsoft/Azure. A depuração .NET requer que o projeto seja compilado e que o usuário selecione o assembly `.dll`. Os comandos do terminal só são executados após ação explícita do usuário.
