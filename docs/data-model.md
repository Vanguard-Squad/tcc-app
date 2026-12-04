# Modelo de dados

O esquema principal está em `db/schema.rb`. O diagrama abaixo resume as relações centrais do transporte; tabelas de autenticação, Active Storage e filas do Rails foram omitidas para manter a leitura. As cardinalidades mostram as associações usadas pela aplicação; algumas regras de uma conta por perfil também são garantidas pela camada de domínio.

```mermaid
erDiagram
  COMPANY ||--o{ USER : "vincula"
  USER ||--o{ COMPANY : "administra"
  COMPANY ||--o{ ADDRESS : "organiza"
  ADDRESS ||--o{ COLLEGE : "localiza"
  ADDRESS ||--o{ STUDENT : "residencia"
  USER ||--o{ STUDENT : "perfil"
  USER ||--o{ DRIVER : "perfil"
  COLLEGE ||--o{ STUDENT : "matricula"
  STUDENT ||--o| CONTRACT : "assina"
  USER o|--o{ CONTRACT : "revisa"

  COMPANY ||--o{ ROUTE : "mantem"
  ROUTE ||--o{ STOP : "inclui"
  ADDRESS ||--o{ STOP : "localiza"
  ROUTE o|--o{ VEHICLE : "define"
  COMPANY ||--o{ VEHICLE : "possui"
  VEHICLE ||--o{ VEHICLE_DRIVER : "escala"
  DRIVER ||--o{ VEHICLE_DRIVER : "escala"
  VEHICLE ||--o{ VEHICLE_STUDENT : "vincula"
  STUDENT ||--o{ VEHICLE_STUDENT : "usa"
  VEHICLE ||--o{ TRIP : "realiza"
  DRIVER ||--o{ TRIP : "conduz"
  VEHICLE ||--o{ CHECKIN : "recebe"
  STUDENT ||--o{ CHECKIN : "registra"
  USER ||--o{ LOG : "gera"
  COMPANY o|--o{ LOG : "agrupa"
```

`VehicleStudent.is_return` distingue os vínculos de ida e volta. `Trip` mantém estado e posição da viagem atual. `Checkin` guarda as quatro etapas diárias por aluno e ônibus, com unicidade garantida no banco. Contratos pertencem ao aluno e avançam por revisão da empresa.

Em produção, o Rails usa bancos PostgreSQL nomeados para dados principais, cache, fila e Action Cable. Os esquemas auxiliares estão em `db/cache_schema.rb`, `db/queue_schema.rb` e `db/cable_schema.rb`; detalhes de operação estão em [operations.md](operations.md).
