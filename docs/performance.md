# Medições de performance e feedback operacional

## Método e volume

Medição executada em 4 de dezembro de 2026. As consultas foram contadas por `sql.active_record`, com cache de consultas desativado. O tempo mede o fluxo Rails inteiro no Compose de produção simulado. O volume foi sintético: 1 empresa, 1 veículo, 1 viagem ativa, 1 rota, 25 paradas, 30 alunos e 30 check-ins. Os dados foram criados em uma transação revertida no PostgreSQL descartável; nenhuma coordenada ou endereço de usuário foi usado.

O antes foi coletado em uma amostra. O depois usa três amostras e mostra mediana e valores observados. Os tempos variam com cache do banco, inicialização do worker e carga do container; a contagem de consultas é a comparação mais estável.

| Fluxo | Antes | Depois | Efeito observado |
|---|---:|---:|---|
| `Management#live_trips` | 36 consultas, 319,15 ms | 12 consultas; 225,55 / 80,19 / 47,57 ms (mediana 80,19 ms) | 67% menos consultas; leituras de `addresses` caíram de 26 para 2 |
| `Management#alerts` | 10 consultas, 197,59 ms | 8 consultas; 101,60 / 19,87 / 20,90 ms (mediana 20,90 ms) | 20% menos consultas e as contagens não materializam alunos, veículos, paradas e rotas |
| Contagens do painel e seis check-ins recentes | 10 consultas, 36,57 ms | 7 consultas; 56,28 / 64,24 / 45,00 ms (mediana 56,28 ms) | 30% menos consultas; o tempo não melhorou neste volume e não é apresentado como ganho |
| `Student#active_trip` | 3 consultas, 17,61 ms | 2 consultas; 21,60 / 5,36 / 3,57 ms (mediana 5,36 ms) | uma consulta a menos; tempos variaram entre amostras |
| `Trip#update_position!` e broadcast Solid Cable | 7 consultas, 171,54 ms | 7 consultas; 190,39 / 19,21 / 10,31 ms (mediana 19,21 ms) | nenhuma redução de consultas; não houve mudança na frequência do GPS |

O painel agora pré-carrega os endereços das paradas uma vez para a viagem e reutiliza os dados já carregados. Os alertas e contagens usam `COUNT` e `LEFT OUTER JOIN`; a busca da viagem combina atribuição do veículo e direção no banco. Os testes de regressão verificam contagens preservadas, compatibilidade de direção e consultas de endereços limitadas.

## Geocodificação e GPS

A geocodificação continua síncrona ao salvar um endereço novo ou alterar seus campos de localização, com timeout configurado de 5 segundos em `config/initializers/geocoder.rb`. O benchmark não chamou Nominatim: mesmo com texto sintético, isso enviaria consultas externas e não produziria uma medição representativa da latência em produção. A geocodificação em background continua fora do escopo desta etapa porque precisa de estados e tratamento de falha definidos.

O rastreador do motorista aceita leituras com precisão de até 50 m; após 30 segundos de sinal fraco, aceita até 150 m. Entre leituras aceitas, a gravação exige intervalo mínimo de 3 segundos e deslocamento de 8 m, com envio de manutenção após 15 segundos sem deslocamento. Isso permite até 20 atualizações por minuto em movimento ou 4 por minuto parado, quando o navegador continua entregando leituras aceitas. Uma gravação e seu broadcast foram medidos acima; a frequência não foi alterada.

## Feedback validado

- Para o aluno, uma localização com mais de 2 minutos sem atualização é identificada como GPS desatualizado; se o motorista ainda não enviou localização, a tela informa que não há uma posição atual. Uma nova mensagem Action Cable reinicia a idade exibida.
- Quando OSRM não responde, o mapa desenha a aproximação em linha reta. A interface agora informa que a linha e o tempo são estimativas, para não apresentar o fallback como rota calculada.
- As falhas de conexão e permissão do GPS já exibiam mensagens. A aplicação ainda depende dos tiles externos do OpenStreetMap; esta etapa não adiciona detecção específica de erro dos tiles.
- System tests reproduzem GPS antigo e OSRM bloqueado no Chromium Docker. O fluxo de geocodificação foi revisado sem enviar endereços a serviços externos.
- A fila de check-ins pendentes permanece identificada por conta, expira depois de 7 dias, para em falha de autenticação e anuncia quantidade e resultado. Erros de sessão aparecem como instrução para entrar novamente.
- Formulários usam o partial compartilhado de erros; os estilos existentes incluem foco visível, alvos de toque de 44 px e breakpoints móveis. O painel do mapa passa para uma coluna em telas estreitas. Nenhuma regressão reproduzível foi encontrada nesses fluxos e nenhum redesenho foi necessário.
