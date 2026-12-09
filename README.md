# Vibe Studio

Ambiente de desenvolvimento para Linux, com interface em português do Brasil, criado com Qt 6, C++20 e QML.

## Recursos atuais

- Tela inicial com criação de projetos .NET, abertura de pastas e clonagem Git.
- Navegador de repositórios GitHub com pesquisa, seleção visual e suporte a repositórios públicos e privados acessíveis à conta autenticada.
- Autenticação GitHub pelo fluxo oficial de dispositivo no navegador, iniciada pelo terminal.
- Modelos para Console, ASP.NET Core Web API, ASP.NET Core MVC e biblioteca de classes.
- Verificação manual de novas versões do Vibe Studio publicadas no GitHub Releases.
- Consulta dos metadados oficiais do .NET para comparar o SDK 10 instalado com a versão mais recente do canal .NET 10.
- Identidade visual própria em SVG.

## Requisitos

- CMake 3.21 ou superior
- Compilador C++20
- Qt 6.4 ou superior: Quick, Quick Controls, Widgets e Network
- Git para operações de versionamento
- GitHub CLI (`gh`) para autenticar e navegar pelos repositórios da conta sem informar URLs
- .NET SDK 10 para criar projetos .NET

## Compilar

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
./build/vibe-studio
```

## Clonagem pelo GitHub

Instale o GitHub CLI e autentique a conta uma única vez:

```bash
# Linux Mint / Ubuntu (pacote disponível nos repositórios configurados)
sudo apt update
sudo apt install gh git

# Autenticação pelo navegador
gh auth login --web --git-protocol https
```

Na tela inicial, escolha **Clonar repositório**, pesquise pelo nome, selecione o projeto e a pasta de destino. O Vibe Studio consulta os repositórios aos quais a conta autenticada tem acesso e usa o GitHub CLI para realizar a clonagem, sem pedir que a URL seja colada.

## Atualizações

A verificação do aplicativo consulta a versão mais recente publicada em GitHub Releases. Para que novas versões sejam detectadas, publique os instaladores e notas de versão em Releases.

A verificação do .NET consulta os metadados oficiais de lançamento da Microsoft. Ela informa se existe um SDK .NET 10 mais recente, mas não instala atualizações automaticamente.

## Estado do projeto

O Vibe Studio está em desenvolvimento. A tela inicial, operações básicas de criação e clonagem e consulta de atualizações estão em implementação; recursos avançados de editor, depuração, NuGet e integração LSP ainda precisam evoluir.
