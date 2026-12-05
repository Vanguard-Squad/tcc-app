<div align="center">
  <h1>NavWay</h1>
  <p>Plataforma Rails para coordenar rotas, viagens, embarques e transporte universitário.</p>
  <p><strong>Português (Brasil)</strong> · <a href="README.md">English</a></p>
  <p>
    <a href="https://github.com/jconst-dev/tcc-app/actions/workflows/ci.yml"><img alt="Status do CI" src="https://github.com/jconst-dev/tcc-app/actions/workflows/ci.yml/badge.svg?branch=develop"></a>
    <img alt="Docker Compose" src="https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white">
    <img alt="Hotwire Turbo e Stimulus" src="https://img.shields.io/badge/Hotwire-Turbo%20%2B%20Stimulus-D33836?logo=hotwire&logoColor=white">
    <img alt="Ruby 4.0.10" src="https://img.shields.io/badge/Ruby-4.0.10-CC342D?logo=ruby&logoColor=white">
    <img alt="Rails 8.1.4.1" src="https://img.shields.io/badge/Rails-8.1.4.1-D30001?logo=rubyonrails&logoColor=white">
    <img alt="PostgreSQL 17" src="https://img.shields.io/badge/PostgreSQL-17-4169E1?logo=postgresql&logoColor=white">
    <img alt="Leaflet 1.9.4" src="https://img.shields.io/badge/Leaflet-1.9.4-199900?logo=leaflet&logoColor=white">
  </p>
</div>

O NavWay conecta equipes de transporte, motoristas e alunos em uma aplicação para gestão de rotas, viagens em tempo real, check-ins e revisão de contratos.

<table align="center">
  <tr>
    <td align="center"><strong>203 testes</strong><br>788 assertions · 0 falhas<br><small>Docker, 4 dez. 2026</small></td>
    <td align="center"><strong>93,91%</strong><br>Cobertura de linhas Ruby<br><small>58 arquivos <code>app/</code> carregados</small></td>
    <td align="center"><strong>67% menos consultas</strong><br><code>live_trips</code>: 36 → 12<br><small>Cenário sintético de painel</small></td>
    <td align="center"><strong>Scans sem alertas</strong><br>Brakeman: 0 avisos em 80 verificações<br><small>Auditorias Ruby e JavaScript sem dependências vulneráveis</small></td>
  </tr>
</table>

A cobertura exclui JavaScript, templates, arquivos Ruby não carregados e testes de sistema; consultas não medem tempo de resposta.

## Capturas de tela e demonstração

As capturas usam dados fictícios. A tela mobile é a interface web responsiva.

<p align="center"><strong>Desktop · Painel de gestão</strong></p>
<p align="center"><img src="docs/screenshots/management-dashboard.png" alt="Painel de gestão com viagem ativa, mapa da frota, alertas e check-ins" width="900"></p>

<p align="center"><strong>Mobile · Viagem do aluno</strong></p>
<p align="center"><img src="docs/screenshots/student-trip-mobile.png" alt="Tela mobile da viagem do aluno com próxima etapa de check-in e mapa" width="260"></p>

[Assistir ao vídeo de demonstração (MP4)](docs/screenshots/demo.mp4).

## Conteúdo

- [Funcionalidades](#funcionalidades)
- [Tecnologias e arquitetura](#tecnologias-e-arquitetura)
- [Modelo de dados](#modelo-de-dados)
- [Executar com Docker](#executar-com-docker)
- [Fluxo de demonstração](#fluxo-de-demonstração)
- [Validação e desempenho](#validação-e-desempenho)
- [Segurança e limites operacionais](#segurança-e-limites-operacionais)
- [Créditos](#créditos)
- [Projetos relacionados e documentação](#projetos-relacionados-e-documentação)

## Funcionalidades

| Perfil | Principais fluxos |
|---|---|
| Gestão | Gerenciar equipe, frota, rotas e paradas; revisar contratos e acompanhar viagens, alertas, check-ins e auditoria. |
| Motorista | Ver rota e passageiros; iniciar/finalizar ida ou volta; compartilhar GPS e exibir QR de check-in. |
| Aluno | Acompanhar veículo e rota; registrar check-ins em ordem; enviar contrato assinado para revisão. |

Alunos precisam de conta elegível e contrato aprovado. Motoristas precisam de veículo e rota atribuídos para iniciar uma viagem.

### Check-ins e funcionamento offline

Check-ins manuais podem ficar em fila no armazenamento local do navegador, vinculados à conta, por até sete dias; a sincronização ocorre ao reconectar ou reabrir o app. O servidor registra o horário de recebimento e só aceita enquanto a mesma viagem estiver ativa. QR exige internet; o token vence em dois minutos e é renovado a cada 60 segundos. O registro diário guarda quatro horários por aluno e veículo.

## Tecnologias e arquitetura

| Área | Tecnologias |
|---|---|
| Backend | Ruby **4.0.10**, Rails **8.1.4.1**, PostgreSQL **17**; monólito MVC. |
| Interface e mapas | ERB, Hotwire Turbo, Stimulus, Importmap e Leaflet **1.9.4**; `uqr` renderiza QR. |
| Tempo real e execução | Action Cable; Solid Cable, Queue e Cache na configuração de produção; Docker Compose. |
| Arquivos e serviços | Active Storage local; OpenStreetMap, OSRM, Nominatim via Geocoder e ViaCEP. |
| Qualidade | Minitest, Capybara, Selenium, RuboCop, Brakeman, Bundler Audit e Importmap Audit. |

Rails entrega páginas HTML/Turbo; Stimulus cuida de interações de mapa e check-in. Clientes Android e iOS relacionados usam a interface Rails via Hotwire Native.

```mermaid
flowchart LR
  People[Gestores, motoristas e alunos] --> Browser[Web responsiva<br/>ERB, Turbo, Stimulus]
  Native[Apps Android e iOS] -->|Hotwire Native WebView| Rails[Monólito Rails<br/>controllers, models, views]
  Native -->|/configurations/android e /ios| Rails
  Browser -->|HTTP| Rails
  Browser <-->|WebSocket| Cable[Action Cable]
  Rails --> Primary[(PostgreSQL<br/>dados da aplicação)]
  Rails --> Files[Active Storage<br/>disco local]
  Rails --> Cache[(Solid Cache<br/>produção)]
  Rails --> Queue[(Solid Queue<br/>produção)]
  Queue --> Worker[Worker separado<br/>Compose simulado]
  Cable --> CableDB[(Solid Cable<br/>produção)]
  Browser --> Maps[Tiles OpenStreetMap / Leaflet]
  Browser --> Routing[Serviços públicos OSRM]
  Browser --> CEP[ViaCEP]
  Rails --> Geocoder[Nominatim via Geocoder]
  Browser --> CDN[Importmap: JSPM e jsDelivr]
```

No desenvolvimento, PostgreSQL e Action Cable async atendem a aplicação. O Compose de produção simulado separa bancos de dados e containers web/worker. O isolamento entre empresas é aplicado pela autorização e pelo escopo dos registros no Rails.

## Modelo de dados

Diagrama resumido das entidades do transporte; tabelas internas do Rails foram omitidas.

```mermaid
erDiagram
  COMPANY ||--o{ USER : employs
  USER ||--o| STUDENT : profile
  USER ||--o| DRIVER : profile
  COMPANY ||--o{ ADDRESS : scopes
  ADDRESS ||--o| COLLEGE : locates
  ADDRESS ||--o| STUDENT : residence
  COMPANY ||--o{ ROUTE : owns
  ROUTE ||--o{ STOP : contains
  ADDRESS ||--o{ STOP : locates
  COMPANY ||--o{ VEHICLE : owns
  ROUTE o|--o{ VEHICLE : assigned_to
  VEHICLE ||--o{ VEHICLE_DRIVER : schedule
  DRIVER ||--o{ VEHICLE_DRIVER : schedule
  VEHICLE ||--o{ VEHICLE_STUDENT : assigned
  STUDENT ||--o{ VEHICLE_STUDENT : assigned
  COLLEGE ||--o{ STUDENT : enrolls
  STUDENT ||--o| CONTRACT : submits
  USER o|--o{ CONTRACT : reviews
  VEHICLE ||--o{ TRIP : runs
  DRIVER ||--o{ TRIP : drives
  VEHICLE ||--o{ CHECKIN : receives
  STUDENT ||--o{ CHECKIN : records
  USER ||--o{ LOG : performs
  COMPANY o|--o{ LOG : groups
```

`VehicleStudent.is_return` guarda o sentido do vínculo; `Trip` guarda situação e última localização. Veja [docs/data-model.md](docs/data-model.md) para relações completas e bancos auxiliares.

## Executar com Docker

### Pré-requisitos

- Git
- Docker Engine e plugin Docker Compose

O ambiente local documentado usa Docker Compose.

### Iniciar a aplicação

```sh
git clone https://github.com/jconst-dev/tcc-app.git
cd tcc-app

# No Linux, alinhe o usuário do container ao usuário do host no bind mount.
export HOST_UID="$(id -u)"
export HOST_GID="$(id -g)"

docker compose up --build -d
docker compose exec web bin/rails db:seed
```

O entrypoint executa `db:prepare`; `db:seed` pode ser executado novamente com segurança. As contas de demonstração aparecem nos logs locais: mantenha-as privadas e não as use em produção.

Acesse [http://localhost:3000](http://localhost:3000). A porta padrão é `3000`; `APP_PORT` pode alterá-la. O fuso horário da aplicação é `America/Sao_Paulo`.

Para parar mantendo os volumes locais:

```sh
docker compose down
```

Veja [docs/operations.md](docs/operations.md) para modos do Compose, variáveis e instruções de reset.

### Testes e verificações no Docker

O comando de testes Rails usa um banco de testes separado, hospedado no serviço PostgreSQL do ambiente de desenvolvimento; não usa o banco de desenvolvimento:

```sh
docker compose up -d db
docker compose run --rm --no-deps \
  -e RAILS_ENV=test \
  -e PARALLEL_WORKERS=1 \
  -e DATABASE_URL=postgresql://tcc:tcc_dev_password@db:5432/tcc_app_test \
  web bin/rails db:test:prepare test
```

Verificações estáticas no container:

```sh
docker compose run --rm --no-deps web bin/rubocop -f simple
docker compose run --rm --no-deps web bin/brakeman --no-pager
docker compose run --rm --no-deps web bin/bundler-audit
docker compose run --rm --no-deps web bin/importmap audit
```

Testes de sistema usam `bin/rails test:system` e requerem Chromium, ausente da imagem Docker padrão. O CI executa essa suíte em um job com navegador.

## Fluxo de demonstração

1. Use uma conta fictícia impressa nos logs locais e confira os dados como gestor.
2. Como motorista, permita a localização do navegador e inicie uma viagem.
3. Como aluno, acompanhe o veículo e registre o próximo check-in manual ou por QR online.
4. Finalize a viagem na tela do motorista. Use apenas dados fictícios; não publique as contas demo.

## Validação e desempenho

Foram refeitos o build e a inicialização Docker, a verificação do endpoint `/up`, os seeds, os testes Rails e as verificações estáticas em **4 de dezembro de 2026**, sobre o código no commit `0e478a1`; esta branch contém mudanças apenas nos READMEs. `/up` respondeu HTTP 200 e os seeds concluíram.

| Verificação refeita para este README | Resultado |
|---|---|
| Compose de desenvolvimento | Imagem construída; web e PostgreSQL iniciados; `/up` respondeu HTTP 200; `db:seed` concluiu no banco isolado. |
| Testes Rails | 203 testes, 788 assertions, 0 falhas, erros ou skips com `PARALLEL_WORKERS=1`. |
| RuboCop | 166 arquivos analisados, nenhuma infração. |
| Brakeman | 8.1.1, Rails 8.1.4.1; 80 verificações, 0 avisos. |
| Bundler Audit | Nenhuma dependência Ruby vulnerável encontrada. |
| Importmap Audit | Nenhum pacote JavaScript vulnerável encontrado. |

O último registro de cobertura no repositório é de 93,91% das linhas Ruby em 58 arquivos `app/` carregados no commit `45a7bda`; não inclui JavaScript, templates, arquivos Ruby não carregados nem testes de sistema. O smoke test do Compose de produção está registrado no commit `db73078`. Consulte [docs/validation.md](docs/validation.md) para escopo e resultados anteriores.

O workflow `.github/workflows/ci.yml` roda testes, suíte de navegador, lint e scans em runners do GitHub. Consulte o badge acima para o estado atual.

O relatório de desempenho usa um cenário Docker sintético de **4 de dezembro de 2026**: uma empresa, uma viagem, rota com 25 paradas, 30 alunos e 30 check-ins. Consultas foram contadas com cache desabilitado; amostras pequenas não comprovam ganho de tempo de resposta.

| Fluxo | Consultas SQL antes → depois | Efeito observado |
|---|---:|---|
| `Management#live_trips` | 36 → 12 | 67% menos consultas; leituras de endereços caíram de 26 para 2. |
| `Management#alerts` | 10 → 8 | 20% menos consultas. |
| Contagens do painel e seis check-ins recentes | 10 → 7 | 30% menos; o tempo medido não melhorou nesta amostra. |
| `Student#active_trip` | 3 → 2 | Uma consulta a menos. |
| `Trip#update_position!` e broadcast Solid Cable | 7 → 7 | Nenhuma redução. |

Veja [docs/performance.md](docs/performance.md) para metodologia, tempos e limites da medição.

## Segurança e limites operacionais

O app aplica autorização por perfil e empresa, protege assinaturas Action Cable, e inclui CSRF, Content Security Policy, filtragem de parâmetros, validação de PDF, restrições de banco e locks para check-ins e contratos. Os scans recentes não encontraram alertas Brakeman nem dependências vulneráveis; são resultados pontuais, não uma garantia de segurança.

GPS depende de permissão e rede. Geocodificação é síncrona e mapas, rotas e CEP usam serviços externos. Contratos passam por revisão humana, sem verificação criptográfica da assinatura.

O Compose de produção é uma simulação com arquivos locais e um serviço PostgreSQL. Uma operação hospedada requer implantação, backups duráveis, monitoramento e políticas de privacidade. A demonstração deve usar somente dados fictícios.

## Créditos

O NavWay foi desenvolvido no contexto de um TCC brasileiro. Implementação do software: **Alex Constantino** ([GitHub: `jconst-dev`](https://github.com/jconst-dev)).

Não há arquivo `LICENSE` neste repositório.

## Projetos relacionados e documentação

### Aplicativos nativos

O repositório complementar [jconst-dev/tcc-app-native](https://github.com/jconst-dev/tcc-app-native) contém shells Android (Kotlin) e iOS (Swift) com Hotwire Native. Eles carregam a aplicação Rails e consultam `/configurations/android` ou `/configurations/ios` para obter as regras de navegação. No Android local, a integração usa `adb reverse`; builds iOS requerem macOS e Xcode. O código e a integração foram inspecionados, mas os apps não foram compilados nem testados em dispositivos nesta revisão.

| Documento | Conteúdo |
|---|---|
| [Modelo de dados](docs/data-model.md) | Relacionamentos de domínio e bancos auxiliares Rails. |
| [Operações](docs/operations.md) | Compose de desenvolvimento, seeds, simulação de produção e variáveis. |
| [Validação](docs/validation.md) | Resultados datados de testes, cobertura, lint, scans e smoke test. |
| [Validação de baseline](docs/baseline-validation.md) | Diagnóstico anterior às melhorias. |
| [Desempenho](docs/performance.md) | Consultas, GPS, UX e metodologia de medição. |

---

[Repositório](https://github.com/jconst-dev/tcc-app) · [Workflow CI](https://github.com/jconst-dev/tcc-app/actions/workflows/ci.yml)
