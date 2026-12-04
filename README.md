# NavWay

NavWay é uma aplicação web para organizar o transporte de estudantes e dar visibilidade à operação durante as viagens. A empresa configura a frota e as rotas; o motorista acompanha a escala e transmite a posição do ônibus; o aluno acompanha a viagem e registra as etapas do trajeto.

## Perfis e funcionalidades

- **Gestão da empresa:** cadastro de gestores, motoristas, alunos, veículos, faculdades, rotas e pontos; acompanhamento de viagens e check-ins; análise de contratos e consulta ao registro de auditoria.
- **Motorista:** consulta passageiros e rota, inicia e encerra viagens, compartilha posição do GPS e exibe um QR code rotativo para check-in.
- **Aluno:** acompanha o ônibus no mapa, visualiza o próximo ponto de referência, registra embarque e desembarque e envia o contrato assinado para análise.
- **Check-in:** quatro etapas distribuem-se entre os trajetos de ida e volta. O QR code exige conexão com o servidor e expira em dois minutos. O registro manual pode ser salvo offline por conta por até 7 dias e tenta sincronizar quando o app é reaberto ou a conexão volta. A mesma viagem precisa continuar ativa; o horário gravado é o recebimento pelo servidor.
- **Contratos:** a empresa disponibiliza um modelo PDF; o aluno envia o documento assinado; a equipe confere a assinatura e aprova ou recusa o envio manualmente. Não há integração automática com o gov.br.
- **Separação por empresa:** os dados operacionais são associados à empresa e as ações relevantes aparecem na auditoria.

## Demonstração

As telas e o vídeo abaixo foram produzidos com dados fictícios e coordenadas aproximadas de demonstração. O vídeo é uma montagem de capturas estáticas, não uma gravação de interação ao vivo.

| Gestão | Acompanhamento do aluno em tela móvel |
|---|---|
| ![Painel de gestão com dados fictícios](docs/screenshots/management-dashboard.png) | ![Tela móvel da viagem do aluno com dados fictícios](docs/screenshots/student-trip-mobile.png) |

[Vídeo curto da demonstração (7 segundos)](docs/screenshots/demo.mp4)

## Arquitetura e tecnologias

- **Servidor:** Ruby 4.0.10, Rails 8.1.4.1 e PostgreSQL 17.
- **Interface:** HTML renderizado pelo Rails, Hotwire (Turbo e Stimulus), Importmap e CSS da aplicação.
- **Mapa:** Leaflet e tiles do OpenStreetMap; OSRM fornece o traçado e a estimativa de rota quando disponível.
- **Atualização ao vivo:** Action Cable transmite posição e estado das viagens.
- **Arquivos e processamento:** Active Storage, Solid Queue, Solid Cache e Solid Cable. A simulação de produção usa bancos PostgreSQL separados para os dados principais, cache, fila e Action Cable.
- **Organização:** MVC do Rails, regras de domínio nos modelos e autorização por perfil e empresa.

O esquema está resumido em [docs/data-model.md](docs/data-model.md). O processo de deploy simulado e as variáveis necessárias estão em [docs/operations.md](docs/operations.md). As medições e limitações da etapa de performance estão em [docs/performance.md](docs/performance.md).

## Executar com Docker

Requisitos: Docker Engine e Docker Compose plugin. No diretório do repositório:

```sh
export HOST_UID="$(id -u)"
export HOST_GID="$(id -g)"
docker compose up --build -d
docker compose exec web bin/rails db:seed
```

Acesse [http://localhost:3000](http://localhost:3000). O Compose prepara o banco ao iniciar; `db:seed` pode ser repetido e cria dados de demonstração fictícios. As contas de demonstração e a senha compartilhada são exibidas pelo seed. Use-as apenas no ambiente local isolado.

Para executar os testes de unidade, modelo, controller e integração dentro de um container Docker, mantenha o serviço `db` ativo e rode:

```sh
docker compose up -d db
docker compose run --rm --no-deps \
  -e RAILS_ENV=test \
  -e DATABASE_URL=postgresql://tcc:tcc_dev_password@db:5432/tcc_app_test \
  web bin/rails db:test:prepare test
```

Os testes de sistema usam Chromium e são executados no workflow de CI em [.github/workflows/ci.yml](.github/workflows/ci.yml). A imagem Compose de desenvolvimento não inclui um navegador. Consulte o [registro de validação final](docs/validation.md), a [linha de base anterior às correções](docs/baseline-validation.md) e [docs/operations.md](docs/operations.md) para os resultados, reset da demo e simulação de produção.

## Limitações conhecidas

- Geocodificação de novos endereços, tiles do mapa e cálculo de rota dependem de serviços externos (Nominatim/OpenStreetMap e OSRM). A disponibilidade e os limites desses serviços não são controlados pela aplicação.
- A posição depende da permissão de localização e do sinal GPS do dispositivo. Para acesso fora de `localhost`, o navegador exige origem segura, normalmente HTTPS.
- Quando OSRM não responde, o mapa indica que usa uma aproximação em linha reta; essa linha não representa uma rota rodoviária calculada.
- O QR code só funciona online. O check-in manual offline fica na fila da conta por até 7 dias e tenta sincronizar ao reabrir o app ou recuperar conexão. Para sincronizar, a mesma viagem ainda precisa estar ativa; depois que termina, o servidor rejeita o evento e a interface avisa o aluno. O horário gravado é o recebimento pelo servidor, não o relógio do aparelho.
- A conferência do contrato é humana; validação de PDF não comprova a autenticidade da assinatura. A aplicação não verifica assinatura gov.br automaticamente.
- `compose.production.yml` é uma simulação técnica isolada, não um deploy pronto para clientes. Domínio, TLS, política de backup e restauração, observabilidade, resposta a incidentes, retenção e demais requisitos operacionais e de privacidade precisam ser definidos antes de uso real.

## Autoria e materiais acadêmicos

Por enquanto, autoria individual, repositório mobile e PDF acadêmico foram omitidos a pedido do proprietário. Este repositório também não declara uma licença open source.
