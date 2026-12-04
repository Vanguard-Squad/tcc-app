# Validação final

Registro da árvore de código publicada em `docs/portfolio` no commit `bcc0799`, validada em 4 de dezembro de 2026. Todas as verificações foram executadas em containers Docker. O teste usou PostgreSQL descartável 17 e as dependências de `Gemfile.lock`; nenhum dado de produção foi usado.

## Resultados

| Verificação | Resultado |
|---|---|
| `bin/rails db:test:prepare && bin/rails test` | 204 testes, 788 assertions, 0 falhas, 0 erros, 0 skips. |
| `bin/rails test:system` | 5 testes Chromium, 22 assertions, 0 falhas, 0 erros, 0 skips. |
| Cobertura de linhas Ruby da suíte unitária | 1.192 de 1.269 linhas executáveis (93,93%) em 58 arquivos de `app/` carregados pela suíte. Medição temporária com `Coverage` da própria versão do Ruby; não adiciona gem. |
| `bin/rubocop -f simple` | 166 arquivos inspecionados, nenhuma infração. |
| `bin/brakeman --no-pager` | Brakeman 8.1.1, Rails 8.1.4.1, 80 verificações, 0 avisos. |
| `bin/bundler-audit check --update` | Nenhuma vulnerabilidade nas dependências Ruby; banco de avisos atualizado em 4 de dezembro de 2026. |
| `bin/importmap audit` | Nenhum pacote vulnerável encontrado. |
| Gitleaks 8.24.3 | 68 commits e aproximadamente 1,04 MB examinados; nenhum segredo encontrado. A saída foi redigida. |
| Compose de produção simulado | Build concluído; PostgreSQL saudável; web saudável; worker iniciado; `/up` respondeu 200. A simulação HTTP local manteve `ASSUME_SSL` e `FORCE_SSL` desligados; ambos ativaram quando definidos para o cenário de proxy TLS. Credenciais usadas eram fictícias e descartáveis. |

## Limites da cobertura e validação

A cobertura de 93,93% considera somente linhas executáveis dos arquivos Ruby de `app/` que foram carregados pela suíte unitária. Ela não inclui arquivos não carregados, JavaScript, templates não alcançados nem cobertura dos system tests. Portanto, não representa cobertura total do repositório.

Os system tests cobrem os fluxos críticos de gestor, aluno e motorista no Chromium. Compatibilidade Hotwire Native não foi validada em um app móvel. Geocodificação e disponibilidade real de serviços externos não foram testadas contra provedores externos; os limites e medições estão em [performance.md](performance.md).

O QR exige conexão com o servidor e expira em dois minutos. A fila manual expira após 7 dias, mas o servidor só aceita a sincronização se a viagem correspondente continuar ativa; depois do encerramento, retorna rejeição definitiva e a interface remove o evento da fila após avisar o aluno. No fluxo aceito, `recorded_at` do aparelho é usado quando está entre o início da viagem e o horário atual; esse dado não comprova presença. A política autorizada para esses casos — inclusive se deve haver janela de sincronização após a viagem — ainda depende de confirmação do proprietário. Autoria individual, repositório mobile e PDF acadêmico também aguardam os dados e a autorização dos titulares antes de serem publicados no README.

Para a medição original anterior às correções, consulte [baseline-validation.md](baseline-validation.md).
