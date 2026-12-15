# Ferramentas do Vibe Studio

Extensão integrada à distribuição Vibe Studio baseada em Code - OSS.

## Recursos

- Página inicial própria do Vibe Studio, aberta automaticamente quando não há projeto carregado.
- Tema **Vibe Studio 2026 Dark**, com superfícies escuras, acento azul, abas, Activity Bar, painéis e barra de status coordenados.
- Tema de ícones próprio para arquivos, pastas, C#, projetos e soluções.
- Activity Bar própria do Vibe Studio com Explorador de Soluções, listando arquivos `.sln`, `.slnx`, `.csproj`, `.fsproj` e `.vbproj` por workspace.
- Editor configurado com minimapa, realce de pares, sticky scroll e guias de indentação.
- Ações de Scaffold e tarefas .NET no menu de contexto de arquivos `.csproj`.
- Autenticação GitHub pelo provedor de autenticação do editor.
- Lista de repositórios públicos e privados disponíveis para a conta autenticada.
- Clone sem inserir URL manualmente e sem gravar o token em arquivo.
- Assistente de projetos .NET Console, ASP.NET Core MVC, Web API, Blazor, Worker, Class Library e xUnit.
- Seleção de target framework com base nos SDKs instalados (.NET 10 e .NET 11).
- Atalhos para restaurar, compilar, testar e executar projetos no terminal integrado.
- Vibe AI configurável com endpoint compatível com OpenAI Chat Completions.
- Chave do Vibe AI armazenada no SecretStorage do editor, nunca nas configurações de texto.

## Configurar Vibe AI

Execute **Vibe Studio: Configurar Vibe AI** e informe:

1. Endpoint HTTPS do provedor compatível com Chat Completions.
2. Identificador do modelo disponibilizado pela sua conta.
3. Chave de API.

O Vibe Studio não inclui uma chave nem faz chamadas até que o usuário configure e solicite uma resposta. HTTP só é aceito para serviços locais. Se houver código selecionado, o editor pede confirmação antes de enviá-lo ao provedor.

## Desenvolvimento

Requisitos: Node.js 22 ou superior para compilar esta extensão.

```bash
cd extensions/vibe-studio-tools
npm install
npm run compile
```

## Identidade visual

A distribuição ativa o tema **Vibe Studio 2026 Dark** e o tema de ícones **Vibe Studio File Icons** por padrão. As cores e ícones são recursos originais do Vibe Studio, inspirados na organização visual de IDEs modernas. Eles não incluem assets proprietários da Microsoft.

Para alterar o tema, abra **Preferências → Tema de Cores**. Para alterar os ícones, abra **Preferências → Tema de Ícones de Arquivo**.
