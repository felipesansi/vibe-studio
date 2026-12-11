# Vibe Studio

IDE independente baseada no **Code - OSS**, com identidade própria, tela inicial em português, integração GitHub, ferramentas .NET e assistente Vibe AI.

> Esta branch contém a migração em andamento. A implementação Qt 6/C++/QML original permanece preservada na branch `main` até a nova distribuição passar por validação funcional e de instalação.

## O que está incluído

### IDE e experiência
- Núcleo Code - OSS fixado na versão indicada em `distribution/code-oss-version`.
- Nome, diretórios de dados, protocolo, tema escuro e logotipo próprios.
- Página inicial do Vibe Studio com atalhos para clonar, criar projetos, abrir pastas, projetos recentes, ferramentas C# e Vibe AI.
- Galeria Open VSX; o Visual Studio Marketplace não é configurado.
- Terminal integrado, editor, controle de versão e extensões do Code - OSS.

### GitHub
- Login pela autenticação GitHub integrada ao editor.
- Pesquisa e seleção visual de repositórios públicos e privados acessíveis à conta.
- Escolha da pasta de destino e clone sem precisar colar URL.
- Token privado usado apenas no ambiente do processo Git, sem ser gravado em arquivo pelo recurso de clone.

### .NET e C#
- Criação de projetos Console, ASP.NET Core MVC, Web API, Blazor, Worker, Class Library e xUnit.
- Seleção de target framework conforme SDK .NET 10 ou 11 instalado.
- Verificação dos SDKs instalados.
- Atalhos para `dotnet restore`, `dotnet build`, `dotnet test` e `dotnet run`.
- Descoberta de ferramentas C# compatíveis com Open VSX, incluindo C# Dev Tools para IntelliSense, Solution Explorer, NuGet, testes e depuração.

### Vibe AI
- Endpoint e modelo compatíveis com OpenAI Chat Completions configuráveis pelo usuário.
- Chave guardada no SecretStorage do editor.
- O Vibe Studio não inclui API key nem créditos de IA.
- O código selecionado só é enviado ao provedor após confirmação explícita.

### Idioma
- Ação para instalar o pacote de idioma Português (Brasil) pelo Open VSX.
- Após a instalação, o usuário escolhe Português (Brasil) em Configurar idioma de exibição e reinicia o editor.

## Requisitos para compilar Linux

- Linux x64
- Git
- Node.js 24.22.3 ou superior
- pnpm 12.16.0
- npm
- `rsvg-convert` (pacote `librsvg2-bin`)
- Ferramentas nativas de compilação e bibliotecas listadas em `.github/workflows/build-linux.yml`

A compilação completa do Code - OSS é pesada. Recomenda-se usar GitHub Actions, em vez de compilar localmente em notebooks com pouca RAM ou HDD.

## Compilar no Linux

Na raiz do repositório:

```bash
bash scripts/build-code-oss.sh
bash packaging/build-deb.sh
```

O pacote DEB será gerado em `dist/`. Para instruções de instalação no Linux Mint e Zorin, consulte [docs/INSTALL-LINUX.md](docs/INSTALL-LINUX.md).

## Windows

O workflow `Build Vibe Studio for Windows` compila a distribuição x64 e publica um ZIP portátil como artefato do GitHub Actions. Extraia o ZIP e execute `VibeStudio.cmd`.

## Desenvolvimento da extensão

```bash
cd extensions/vibe-studio-tools
npm install
npm run compile
```

## Documentação

- [Arquitetura e plano de migração](docs/CODE-OSS-DISTRIBUTION.md)
- [Instalação Linux](docs/INSTALL-LINUX.md)
- [Avisos legais e licenças](docs/LEGAL-NOTICES.md)
- [Ferramentas integradas](extensions/vibe-studio-tools/README.md)

## Estado

A fundação da distribuição, a extensão própria e os workflows de Linux/Windows estão em validação. Não mescle a migração nem distribua os pacotes como versão estável antes de os builds atuais terminarem e a instalação e abertura serem testadas em Linux Mint, Zorin e Windows.
