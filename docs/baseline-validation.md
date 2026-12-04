# Linha de base da validação

Registro da revisão anterior às correções, no commit `cd8ab3b` (`develop`, 12 de novembro de 2026). A imagem usada foi `navway-security-stage1:cd8ab3b`; seu `Gemfile.lock` corresponde ao commit (SHA-256 `2a8daf7083c8861f8e46b90c82ece10249eea609c6c8cd2a78f1b9a6075f2f21`). A aplicação e o banco descartável PostgreSQL 17.10 foram executados em containers Docker isolados.

## Versões

- Ruby 4.0.6
- Rails 8.1.3.1
- PostgreSQL 17.10

## Resultados

| Verificação | Resultado na baseline |
|---|---|
| `bundle check` | Dependências instaladas e satisfeitas. |
| `bin/rails db:test:prepare test` com `PARALLEL_WORKERS=1` | 180 testes, 668 assertions, 2 falhas, 0 erros, 0 skips. As duas falhas eram de revogação de Action Cable: os testes esperavam um broadcast de desconexão, mas nenhum era enviado. |
| Mesmo teste com paralelismo padrão (16 workers no container) | A preparação concorrente dos fixtures gerou deadlocks PostgreSQL e esgotamento do pool de conexões. A execução foi interrompida; as contagens dessa tentativa não são usadas como resultado. |
| `bin/rubocop -f simple` | 156 arquivos inspecionados, nenhum offense. |
| `bin/bundler-audit check --update` | Encontrados dois avisos para `websocket-driver` 0.8.2: `CVE-2026-140015` (High) e `GHSA-pf93-24xc-xgxc` (Critical). A ferramenta indicou atualização para 0.9.1 ou superior. |
| `bin/importmap audit` | Nenhum pacote vulnerável encontrado. |
| `bin/brakeman --no-pager` | Não produziu relatório: encerrou com status 5 informando que Brakeman 8.0.6 não era a versão mais recente (8.1.1). Portanto, esta execução não confirma ausência de avisos da aplicação. |
| `bin/rails test:system` | Não executado nessa imagem de baseline porque ela não continha Chromium. Os testes de sistema foram executados posteriormente no CI e em container com navegador. |

O serializador foi limitado a um worker somente para obter uma medição completa sem a falha de concorrência do ambiente. Nenhum arquivo da aplicação foi modificado para produzir este diagnóstico. Todas as verificações acima foram feitas dentro de Docker; o banco foi descartável e não continha dados reais.
