# Ferramentas do Vibe Studio

Extensão integrada à distribuição Vibe Studio baseada em Code - OSS.

## Recursos

- Página inicial própria do Vibe Studio, aberta automaticamente quando não há projeto carregado, com atalhos para GitHub, projetos .NET, projetos recentes, IA e configurações.

- Ações iniciais no Explorer para clonar, criar projetos e verificar o .NET.
- Autenticação GitHub pelo provedor de autenticação do editor.
- Lista de repositórios públicos e privados disponíveis para a conta autenticada.
- Clone sem inserir URL manualmente e sem gravar o token em arquivo.
- Assistente de projetos .NET Console, ASP.NET Core MVC, Web API, Blazor, Worker, Class Library e xUnit.
- Seleção de target framework com base nos SDKs instalados (.NET 9, 10 ou 11).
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


### Scaffold C# / .NET
- Assistente integrado com pesquisa dos requisitos do projeto, SDKs, templates e dependências de geração.
- Instalação assistida do `dotnet-aspnet-codegenerator` e do pacote `Microsoft.VisualStudio.Web.CodeGeneration.Design` compatível com .NET 10/11.
- Geração de Controllers MVC/CRUD, API Controllers, Razor Pages e páginas ASP.NET Core Identity.
- Execução com argumentos separados e confirmação antes de alterar o projeto.
