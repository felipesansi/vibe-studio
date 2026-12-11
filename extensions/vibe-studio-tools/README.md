# Ferramentas do Vibe Studio

Extensão inicial da distribuição Vibe Studio baseada em Code - OSS.

## Recursos desta primeira versão

- Boas-vindas no Explorer quando nenhuma pasta está aberta.
- Assistente para criar projetos .NET Console, Web API, MVC e Class Library.
- Verificação dos SDKs .NET instalados.
- Execução do CLI com argumentos separados (sem montar comandos de shell).
- Confirmação explícita antes de criar arquivos no disco.

## Desenvolvimento

Requisitos: Node.js e npm.

```bash
cd extensions/vibe-studio-tools
npm install
npm run compile
```

A extensão ainda não implementa a autenticação GitHub que existe no shell Qt/QML atual. Essa funcionalidade será portada em uma etapa separada, preservando o Device Flow e evitando persistir tokens em texto simples.
