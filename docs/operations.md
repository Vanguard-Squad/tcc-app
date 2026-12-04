# Operação e ambientes Docker

## Desenvolvimento e demo local

O Compose padrão usa PostgreSQL 17, uma única base de desenvolvimento e o adapter de Action Cable em memória. As migrations são preparadas pelo entrypoint antes de iniciar o servidor.

```sh
export HOST_UID="$(id -u)"
export HOST_GID="$(id -g)"
docker compose up --build -d
docker compose exec web bin/rails db:seed
```

Os seeds são fictícios e repetíveis. Eles exibem as contas de demonstração e a senha compartilhada `Senha@segura123`. Não reutilize essas contas em produção nem exponha a demo com credenciais conhecidas.

Para apagar somente a demo local deste projeto e recriá-la:

```sh
docker compose down --volumes --remove-orphans
docker compose up --build -d
docker compose exec web bin/rails db:seed
```

Esse reset remove o banco e os anexos locais mantidos pelos volumes do Compose padrão.

## Simulação de produção

`compose.production.yml` inicia o servidor web e um worker separado, com PostgreSQL 17, volumes persistentes, usuário não root e healthcheck HTTP em `/up`. O entrypoint executa `db:prepare` antes do servidor; o worker só inicia depois do healthcheck do servidor.

O Dockerfile pré-compila os assets durante o build usando URLs de banco fictícias, sem conectar a um banco. O Compose ativa `RAILS_SERVE_STATIC_FILES` para servir os arquivos compilados pelo próprio container.

Configure fora do repositório:

- `DB_PASSWORD`: senha URL-safe do usuário PostgreSQL `navway` neste Compose; para outros caracteres, aplique percent-encoding ao formar as URLs.
- `RAILS_MASTER_KEY`: chave que corresponde às credenciais criptografadas do ambiente. Em deploy real, configure a chave correspondente; na simulação isolada ela pode ficar vazia se a aplicação usar somente `SECRET_KEY_BASE`.
- `SECRET_KEY_BASE`: chave aleatória para a simulação local de produção.
- `APP_PORT`: porta local opcional, padrão `3000`.
- `ASSUME_SSL` e `FORCE_SSL`: a simulação local usa `false` por padrão porque publica HTTP diretamente. Em deploy atrás de um proxy que termina TLS, defina ambas como `true`; a aplicação então confia no protocolo HTTPS encaminhado pelo proxy e força HTTPS, HSTS e cookies seguros.

Suba a simulação com um arquivo de ambiente que não seja versionado:

```sh
docker compose --env-file .env.production -f compose.production.yml up --build -d
docker compose -f compose.production.yml ps
```

O `database.yml` de produção exige quatro URLs PostgreSQL distintas: `DATABASE_URL`, `CACHE_DATABASE_URL`, `QUEUE_DATABASE_URL` e `CABLE_DATABASE_URL`. Este Compose deriva todas do mesmo serviço PostgreSQL, mas usa bancos separados. Em outro provedor, crie os quatro bancos e configure as URLs como segredos; o usuário precisa poder conectar e preparar os schemas. Os dumps são `db/schema.rb`, `db/cache_schema.rb`, `db/queue_schema.rb` e `db/cable_schema.rb`.

O adapter de cache usa `cache`, Solid Queue usa `queue` e Solid Cable usa `cable`. Não execute `db:seed` em produção: o próprio arquivo de seeds aborta nesse ambiente. O Compose de produção é somente uma simulação isolada. Para validar HTTPS localmente, configure um proxy TLS antes da aplicação; não defina `ASSUME_SSL=true` ao acessar diretamente por HTTP. Antes de qualquer deploy, configure domínio, TLS no proxy, armazenamento durável de produção e credenciais reais. A configuração Rails mantém `FORCE_SSL` habilitado por padrão fora deste Compose de simulação.
