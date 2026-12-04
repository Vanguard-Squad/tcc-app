# Validação final

As suítes e a cobertura abaixo foram executadas na árvore de código do branch `docs/portfolio` no commit `45a7bda`, em 4 de dezembro de 2026. A simulação de produção foi revalidada na árvore final `db73078`. Todas as verificações foram executadas em containers Docker, com PostgreSQL descartável 17 e as dependências de `Gemfile.lock`; nenhum dado de produção foi usado.

## Resultados

| Verificação | Resultado |
|---|---|
| `bin/rails db:test:prepare && bin/rails test` | 203 testes, 788 assertions, 0 falhas, 0 erros, 0 skips. |
| `bin/rails test:system` | 6 testes Chromium, 28 assertions, 0 falhas, 0 erros, 0 skips. Inclui a fila offline persistida e sincronizada ao reabrir o app. |
| Cobertura de linhas Ruby da suíte unitária | 1.188 de 1.265 linhas executáveis (93,91%) em 58 arquivos de `app/` carregados pela suíte. Medição temporária com `Coverage` da própria versão do Ruby; não adiciona gem. |
| `bin/rubocop -f simple` | 166 arquivos inspecionados, nenhuma infração. |
| `bin/brakeman --no-pager` | Brakeman 8.1.1, Rails 8.1.4.1, 80 verificações, 0 avisos. |
| `bin/bundler-audit check --update` | Nenhuma vulnerabilidade nas dependências Ruby; banco de avisos atualizado em 4 de dezembro de 2026. |
| `bin/importmap audit` | Nenhum pacote vulnerável encontrado. |
| Gitleaks 8.24.3 | 93 commits de todos os branches e aproximadamente 1,09 MB examinados; nenhum segredo encontrado. A saída foi redigida. |
| Compose de produção simulado | Build concluído com pré-compilação dos assets; PostgreSQL e web saudáveis; worker iniciado. `/up` e `/assets/actioncable.esm-e0ec9819.js` responderam 200. Login sintético abriu o painel, o navegador confirmou a assinatura Action Cable e recebeu um broadcast do Solid Cable. A simulação HTTP local manteve `ASSUME_SSL` e `FORCE_SSL` desligados. Credenciais e dados eram fictícios e descartáveis. |

## Limites da cobertura e validação

A cobertura de 93,91% considera somente linhas executáveis dos arquivos Ruby de `app/` que foram carregados pela suíte unitária. Ela não inclui arquivos não carregados, JavaScript, templates não alcançados nem cobertura dos system tests. Portanto, não representa cobertura total do repositório.

Os system tests cobrem os fluxos críticos de gestor, aluno e motorista no Chromium. Compatibilidade Hotwire Native não foi validada em um app móvel. Geocodificação e disponibilidade real de serviços externos não foram testadas contra provedores externos; os limites e medições estão em [performance.md](performance.md).

O QR exige conexão com o servidor e expira em dois minutos. A fila manual é vinculada à conta, expira após 7 dias e tenta sincronizar ao reabrir o app ou quando a conexão retorna. O servidor só aceita a sincronização se a viagem correspondente continuar ativa; depois do encerramento, rejeita o evento e a interface o remove da fila após avisar o aluno. O horário gravado é sempre o recebimento pelo servidor; o cliente não fornece um horário de presença. O proprietário pediu para omitir autoria individual, repositório mobile e PDF acadêmico do README por enquanto.

Para a medição original anterior às correções, consulte [baseline-validation.md](baseline-validation.md).
