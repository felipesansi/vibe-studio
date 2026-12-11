# Avisos legais e componentes de terceiros

O Vibe Studio é uma distribuição independente construída a partir do código aberto **Code - OSS** do projeto Visual Studio Code.

- Código-fonte upstream: https://github.com/microsoft/vscode
- Versão fixada nesta linha de desenvolvimento: ver `distribution/code-oss-version`.
- Licença do Code - OSS: MIT, conforme o arquivo `LICENSE.txt` do upstream.
- O build upstream inclui avisos e licenças de dependências de terceiros; esses arquivos devem ser preservados integralmente nos pacotes gerados.

## Marcas e serviços

Vibe Studio é uma distribuição independente e não é o Visual Studio Code oficial nem é afiliado à Microsoft. Não usa o Visual Studio Marketplace. A galeria configurada é Open VSX.

Marcas, nomes, ícones e serviços de terceiros permanecem propriedade de seus respectivos titulares. Extensões instaladas pelo usuário são componentes independentes, com licenças e políticas próprias.

## Extensões recomendadas

A disponibilidade no Open VSX não significa endosso ou garantia do Vibe Studio. Antes de instalar extensões, confira publisher, licença, permissões, origem e política de privacidade. O Vibe Studio não redistribui automaticamente extensões proprietárias do Visual Studio Marketplace.

## Dados e IA

A autenticação GitHub usa o provedor integrado ao editor. O token de acesso não é gravado pelo recurso de clone em arquivos de configuração.

O Vibe AI só faz chamadas após o usuário configurar endpoint, modelo e chave e executar o comando. A chave fica no SecretStorage do editor. Quando o usuário opta por enviar a seleção atual, o conteúdo é transmitido ao provedor configurado pelo próprio usuário; políticas de retenção e uso de dados desse provedor se aplicam.
