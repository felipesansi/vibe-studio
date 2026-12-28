# Experiência Vibe Studio inspirada no Visual Studio 2026

Esta etapa aproxima a apresentação do Vibe Studio da linguagem visual da IDE Visual Studio 2026, sem copiar código, marcas, ícones proprietários ou serviços fechados da Microsoft.

## O que foi ajustado

- Tema escuro próprio com superfícies Fluent-like, contraste de painéis e realce azul para seleção e foco.
- Barra de título, Activity Bar, Explorer, abas, editor, painel inferior, terminal, notificações e barra de status com paleta coordenada.
- Realce de sintaxe com cores familiares para C#, TypeScript, JSON e linguagens suportadas pelo TextMate.
- Ícones próprios para arquivos, pastas, C# e soluções.
- Editor configurado com minimapa, guias de pares, sticky scroll, fonte compacta e abas persistentes.
- Explorer com pastas não compactadas e guias de indentação para leitura de soluções.
- Activity Bar própria com Explorador de Soluções e agrupamento por solução/projeto.\n- Ações do Vibe Studio no menu de contexto de arquivos .csproj.

## Mapeamento de experiência

| Visual Studio 2026 | Vibe Studio |
| --- | --- |
| Solution Explorer | Activity Bar própria + árvore de arquivos `.sln`, `.slnx` e projetos .NET |
| Editor e abas | Editor Monaco do Code - OSS |
| Error List / Output | Painel Problems / Output |
| Terminal | Terminal integrado |
| Git Changes | Source Control do Code - OSS |
| Extensions | Galeria Open VSX |
| .NET project templates | Comandos próprios Vibe Studio |
| Settings / Fonts and Colors | Preferências do Code - OSS + tema Vibe Studio |

## Limites desta etapa

O objetivo de “90%” é uma meta de semelhança visual e de fluxo, não uma alegação de equivalência funcional. Recursos exclusivos do Visual Studio — designers Windows, workloads proprietários, integração Azure específica, ferramentas MSVC e depuradores especializados — não são automaticamente fornecidos pelo Code - OSS.

A extensão mantém as operações .NET e GitHub existentes. O tema e os ícones são recursos próprios do Vibe Studio. A compilação do pacote Linux e os testes de inicialização precisam passar no CI antes de considerar esta etapa validada.


## Menu de contexto de projetos

- O menu de contexto do Explorador agrupa ações próprias em um submenu **Vibe Studio** para pastas e arquivos `.csproj`.
- Pastas oferecem criação de Areas ASP.NET Core, componentes C# / Razor, Scaffold e terminal aberto no diretório selecionado.
- Arquivos `.csproj` oferecem Scaffold, terminal no diretório do projeto, execução, tarefas .NET, NuGet e Entity Framework Core.
- As ações recebem o recurso selecionado no Explorador e mantêm os comandos nativos de arquivos e pastas do Code - OSS.
