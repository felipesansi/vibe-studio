# Vibe Studio — distribuição baseada em Code - OSS

## Decisão

O Vibe Studio passa a adotar o repositório **Code - OSS** como núcleo do editor. O aplicativo Qt/QML atual não será apagado nesta etapa: ele permanece como referência funcional para os fluxos já implementados e como plano de recuperação até que a nova distribuição seja validada.

A distribuição será construída a partir de uma versão estável e identificável do upstream, com personalizações mantidas neste repositório. Não será feito um fork integral e permanente de centenas de milhares de arquivos do VS Code.

## Componentes

- **Núcleo:** Microsoft Code - OSS, versão fixada em `distribution/code-oss-version`.
- **Identidade:** nome Vibe Studio, diretórios de dados independentes, protocolo próprio, ícones e tela de boas-vindas.
- **Galeria:** Open VSX. O Marketplace do Visual Studio não será apontado nem acessado por uma distribuição derivada.
- **Experiência Vibe:** extensão própria para comandos de criação .NET, GitHub, atalhos, boas-vindas e integração futura com Vibe AI.
- **Toolchain:** SDKs .NET instalados no sistema; a IDE detecta versões e executa comandos somente após ação explícita do usuário.
- **Pacotes:** primeiro Linux x64 em formato AppImage/DEB; depois Windows x64. A escolha final de formato depende da validação do empacotamento e atualização.

## Compatibilidade e licenças

O código do repositório Code - OSS é MIT. A distribuição oficial do VS Code contém componentes, marcas e serviços adicionais sob termos próprios. O Vibe Studio usará apenas a base aberta e serviços permitidos.

Cada extensão incluída ou recomendada deve ser avaliada individualmente quanto a licença, origem, dependências, telemetria e compatibilidade com forks. Extensões do Visual Studio Marketplace destinadas exclusivamente à família Visual Studio não serão redistribuídas. A galeria padrão será Open VSX.

Os avisos de copyright, licenças de terceiros e créditos do Chromium/Electron devem acompanhar cada pacote. A licença do código do Vibe Studio será definida separadamente; não se presume que todo o repositório herde automaticamente a licença MIT do upstream.

## Migração sem perda

1. Manter a implementação Qt/QML na branch principal enquanto a distribuição Code - OSS é construída em branch separada.
2. Registrar e portar os fluxos úteis: autenticação GitHub por Device Flow, seleção de repositórios privados/públicos e criação de projetos .NET.
3. Implementar a extensão Vibe Studio em TypeScript, sem acoplar lógica de negócio ao código interno do editor quando uma API de extensão for suficiente.
4. Validar abertura de pastas, terminal, Git, .NET, extensões, idioma, tema, persistência e atualização.
5. Só depois da validação funcional decidir se o shell Qt será descontinuado ou mantido como launcher.

## Alvos

- **Primeiro:** Linux Mint e Zorin OS, x64.
- **Depois:** Windows 10/11, x64.
- **Hardware de referência:** notebook com 8 GB de RAM e HDD. A compilação completa do Code - OSS é pesada; deve ocorrer preferencialmente em CI/runner com recursos adequados, não no notebook de uso diário.

## Critérios de aceite

- Nome, ícone, protocolo e diretório de dados do Vibe Studio independentes do Code - OSS.
- Nenhum endpoint do Visual Studio Marketplace configurado.
- Open VSX funcionando para pesquisa e instalação de extensões compatíveis.
- Instalação limpa e atualização verificadas em Linux Mint.
- Recursos existentes de GitHub e criação .NET reimplementados e testados antes de remover o shell antigo.
- Avisos legais e licenças de terceiros presentes nos artefatos distribuídos.
