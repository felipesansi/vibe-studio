# Instalação do Vibe Studio no Linux

## Sistemas suportados nesta etapa

- Linux Mint 22.x (Cinnamon), x86_64.
- Zorin OS baseado em Ubuntu 24.04, x86_64.

## Instalar o pacote DEB

Após baixar o arquivo `vibe-studio_<versão>_amd64.deb` nos artefatos do GitHub Actions ou em Releases:

```bash
sudo apt install ./vibe-studio_<versão>_amd64.deb
```

Abra **Vibe Studio** pelo menu de aplicativos ou execute:

```bash
vibe-studio
```

## Idioma e ferramentas C#

Na tela inicial, use **Instalar Português (Brasil)** e siga a opção de configuração do idioma. O pacote de idioma é distribuído pelo Open VSX; o editor precisa ser reiniciado para aplicar a tradução. A documentação do editor descreve o procedimento de seleção do idioma de exibição. (https://code.visualstudio.com/docs/configure/locales/)

Para IntelliSense, navegação e depuração C#, abra **Ferramentas C# e .NET** na tela inicial e escolha uma extensão compatível no Open VSX. O C# Dev Tools é uma opção independente para forks; confira sempre licença e publisher antes de instalar.

## Ferramentas .NET

A IDE usa os SDKs instalados no sistema. Instale o SDK .NET 10 ou 11 e confirme:

```bash
dotnet --list-sdks
```

## GitHub

A ação **Vibe Studio: Clonar repositório do GitHub** abre a autenticação GitHub integrada, lista repositórios públicos e privados aos quais a conta autenticada tem acesso e permite escolher o diretório de destino. O token é usado somente durante o processo de clone e não é salvo em arquivo de configuração do Vibe Studio.

## Vibe AI

O assistente é opcional. Use **Configurar Vibe AI** para informar o endpoint HTTPS, o modelo e sua própria chave. A chave fica no armazenamento seguro do editor. O Vibe Studio não fornece créditos ou API key. A seleção de código só é enviada depois de confirmação explícita.

## Limitações da versão inicial

- O workflow de CI também prepara um pacote portátil ZIP para Windows x64; a disponibilidade de cada versão depende da conclusão bem-sucedida do respectivo workflow.
- O Vibe AI já está integrado como recurso opcional. É necessário configurar um endpoint compatível com OpenAI Chat Completions, o identificador do modelo e uma chave própria.
- A compatibilidade de extensões depende da disponibilidade e licença na galeria Open VSX.
