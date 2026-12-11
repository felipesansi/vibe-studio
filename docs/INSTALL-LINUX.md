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

## Ferramentas .NET

A IDE usa os SDKs instalados no sistema. Instale o SDK .NET 10 ou 11 e confirme:

```bash
dotnet --list-sdks
```

## GitHub

A ação **Vibe Studio: Clonar repositório do GitHub** abre a autenticação GitHub integrada, lista repositórios públicos e privados aos quais a conta autenticada tem acesso e permite escolher o diretório de destino. O token é usado somente durante o processo de clone e não é salvo em arquivo de configuração do Vibe Studio.

## Limitações da versão inicial

- A compilação Windows ainda não está disponível.
- O assistente Vibe AI será integrado após definição do provedor e das credenciais pelo usuário.
- A compatibilidade de extensões depende da disponibilidade e licença na galeria Open VSX.
