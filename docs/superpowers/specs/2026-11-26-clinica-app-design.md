# App Clínica — desenho

Data: 2026-11-26
Autor: Zordon (com Alex)
Status: aguardando aprovação

## 1. Intenção e por quê

Alex precisa entregar e apresentar um projeto para a faculdade. O projeto é um aplicativo
Flutter simples, de uso acadêmico, para a clínica da Dra. Ana Carla Maximiano. O que
importa: o app precisa **funcionar ao vivo, no celular, sem internet, sem servidor e sem
senha**. Sofisticação vale menos que confiabilidade na apresentação.

Sucesso = na frente da banca, Alex cadastra um paciente, marca um agendamento, cadastra um
produto com lote e validade, tenta vincular um produto vencido, o app recusa com mensagem
clara, e ele vincula um produto válido. Tudo em menos de dois minutos, sem travar.

## 2. Objetivos

- Cadastro simples de pacientes (criar, listar, editar, excluir).
- Agendamentos por paciente, com data e hora, listados por data.
- Cadastro de produtos com nome, lote, validade, preço e quantidade em estoque.
- Vincular um produto a um paciente como **registro de aplicação/uso**, com data.
- Recusar vínculo de produto vencido, com mensagem explícita.
- Rodar offline em Android, com dados persistidos no aparelho.

## 3. Não-objetivos

- Sem backend, sem API, sem autenticação, sem multiusuário.
- Sem livro de movimentações de estoque, sem alerta de estoque mínimo, sem custo médio e sem
  estorno de saldo — o saldo é um número por produto (aditamento de 2026-11-27).
- Sem cobrança, pagamento, nota ou caixa.
- Sem integração com o Gama Clinic 2 nem com o ERP Firebird; este app é independente.
- Sem iOS, sem web, sem publicação na Play Store.
- Sem relatórios, gráficos ou exportação.

## 4. Anti-objetivos

- O app precisar de internet na apresentação.
- A regra de validade existir só na tela (dá para contornar e o banco aceita).
- Complexidade que Alex não consiga explicar na banca (arquitetura que ele não defende).
- Usar dados reais de pacientes: a demo usa dados fictícios por conta de LGPD.

## 5. Restrições

- Flutter, Android apenas, banco local com `sqflite`.
- Build feito na VPS por SSH, headless: sem emulador (sem GUI, 5 GB de RAM). O ciclo é
  `flutter build apk` aqui e instalação no aparelho de Alex via `adb` ou arquivo.
- Aparelho da apresentação: Samsung Galaxy S25 FE, Android recente, instalação por APK fora da
  Play Store confirmada. `minSdk` 21, que cobre o aparelho e qualquer reserva.
- Toolchain ainda não existe na VPS: Flutter + JDK + Android SDK precisam ser instalados
  (~2–3 GB) antes do primeiro build.
- Interface em português do Brasil, Material 3.
- Projeto de faculdade: código legível e explicável acima de esperto.

## 6. Abordagens consideradas

**A — `sqflite` + Provider, só Android (escolhida).** Banco SQLite nativo, pacote oficial,
sem geração de código. Menor superfície de falha no build e no aparelho. Contra: não roda no
navegador, então a demo é no celular (espelhamento de tela resolve projeção).

**B — `drift` + codegen, Android/Web/desktop.** SQL tipado, migrations versionadas, roda no
browser. Contra: `build_runner`, mais setup e mais peças móveis; com apresentação no celular,
o ganho não se paga.

**C — Flutter + API própria (Django/DRF ou FastAPI) + Postgres.** Academicamente mais
"completo". Descartada: traz servidor, rede e autenticação para uma demo de celular, com risco
de falha ao vivo e sem ganho de nota proporcional.

Escolha: **A**, porque a apresentação é no celular e o critério é não falhar ao vivo.

## 7. Modelo de dados (schema v1)

SQLite, três tabelas. Valores monetários em **centavos (INTEGER)**, nunca ponto flutuante.
Datas em ISO-8601 (`YYYY-MM-DD`) e data-hora de agendamento em `YYYY-MM-DDTHH:MM`.

```sql
CREATE TABLE pacientes (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  nome          TEXT    NOT NULL,
  telefone      TEXT,
  nascimento    TEXT,            -- YYYY-MM-DD, opcional
  observacoes   TEXT,
  criado_em     TEXT    NOT NULL -- ISO-8601
);

CREATE TABLE produtos (
  id                     INTEGER PRIMARY KEY AUTOINCREMENT,
  nome                   TEXT    NOT NULL,
  lote                   TEXT    NOT NULL,
  validade               TEXT    NOT NULL, -- YYYY-MM-DD
  preco_centavos         INTEGER NOT NULL CHECK (preco_centavos >= 0),
  quantidade_em_estoque  INTEGER NOT NULL DEFAULT 0 CHECK (quantidade_em_estoque >= 0),
  criado_em              TEXT    NOT NULL
);

CREATE TABLE agendamentos (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  paciente_id   INTEGER NOT NULL REFERENCES pacientes(id) ON DELETE RESTRICT,
  data_hora     TEXT    NOT NULL, -- YYYY-MM-DDTHH:MM
  observacoes   TEXT,
  criado_em     TEXT    NOT NULL
);
CREATE INDEX idx_agendamentos_data ON agendamentos(data_hora);

CREATE TABLE aplicacoes (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  paciente_id   INTEGER NOT NULL REFERENCES pacientes(id) ON DELETE RESTRICT,
  produto_id    INTEGER NOT NULL REFERENCES produtos(id) ON DELETE RESTRICT,
  data          TEXT    NOT NULL, -- YYYY-MM-DD, dia da aplicação
  quantidade    INTEGER NOT NULL DEFAULT 1 CHECK (quantidade >= 1),
  observacoes   TEXT,
  criado_em     TEXT    NOT NULL
);
CREATE INDEX idx_aplicacoes_paciente ON aplicacoes(paciente_id);
```

`ON DELETE RESTRICT` é a integridade de histórico: paciente ou produto com vínculo registrado
não pode ser excluído; o app informa isso em vez de quebrar.

## 8. Regras de negócio

1. **Validade.** Produto com `validade` anterior à data de hoje está vencido e não pode ser
   vinculado. Vencer **hoje** é permitido. Comparação por data local (sem hora), no fuso do
   aparelho.
2. **Dupla barreira, visível.** O seletor de vínculo **mostra** os produtos vencidos,
   desabilitados e com o selo "vencido — não pode ser vinculado"; a camada de serviço rejeita o
   vínculo mesmo que chamada direto. Esconder o produto esconderia a regra da banca: a regra
   precisa ser vista recusando. Tem teste unitário.
3. **Agendamento.** Data e hora obrigatórias e no futuro ou hoje. Dois pacientes no mesmo
   paciente+data-hora exato é recusado (evita duplicidade acidental). Horários diferentes no
   mesmo dia são permitidos, sem controle de duração.
4. **Vínculo de aplicação.** Paciente, produto e **quantidade** obrigatórios. Data da aplicação
   padrão = hoje, editável, mas **nunca futura** e **nunca posterior à validade do produto**;
   datas passadas são livres dentro da validade. A quantidade é inteiro ≥ 1 e não pode passar do
   saldo: a baixa (`saldo = saldo - quantidade`) acontece na mesma transação do vínculo, e
   produto sem saldo aparece desabilitado na lista, com o motivo. Detalhe no aditamento
   `2026-11-27-estoque-produtos-design.md`.
5. **Exclusão.** Bloqueada quando existe vínculo dependente (aplicação registrada para aquele
   paciente ou produto, ou agendamento), com mensagem explicando o motivo.
6. **Preço.** Exibido como `R$ 0,00`, a partir dos centavos, com `intl`.

## 9. Telas e fluxo

- **Início**: contadores (pacientes, agendamentos de hoje, produtos vencidos), recarregados ao
  voltar de outra tela ou do segundo plano, e atalhos. O card "Agendamentos hoje" abre a tela
  **Hoje** (`/agenda-hoje`): agendamentos do dia em ordem de horário, com toque para o detalhe do
  paciente e atalho para vincular produto.
- **Pacientes**: lista com busca por nome → cadastro/edição (nome, telefone, nascimento,
  observações) → detalhe com agendamentos e aplicações do paciente.
- **Agendamentos**: lista agrupada por data, começando por hoje → novo agendamento escolhendo
  paciente e data/hora; tocar numa linha abre o detalhe do paciente.
- **Produtos**: lista com validade, saldo em estoque e selo "vencido" em destaque →
  cadastro/edição (incluindo ajuste do saldo).
- **Vincular produto**: aberta a partir do detalhe do paciente; escolhe produto (vencidos e sem
  estoque listados, desabilitados e com o motivo), quantidade, data e observação; ao salvar, o
  vínculo aparece no histórico do paciente e o saldo do produto já vem descontado.

Navegação: `Navigator` com rotas nomeadas simples; sem `go_router` (peça a menos).

## 10. Arquitetura

Camadas explícitas, sem exagero:

```
lib/
  main.dart
  app.dart                    # MaterialApp, tema, rotas
  data/
    db.dart                   # abre o banco, schema v1, onCreate/onUpgrade
    pacientes_repo.dart
    produtos_repo.dart
    agendamentos_repo.dart
    aplicacoes_repo.dart
  domain/
    modelos.dart              # Paciente, Produto, Agendamento, Aplicacao (fromMap/toMap)
    regras.dart               # produtoVencido(), podeVincular(), conflito de horário, validações
  ui/
    inicio/  pacientes/  agendamentos/  produtos/
    widgets/                   # campos, seletores, selo "vencido", vazio
test/
  regras_test.dart            # validade, conflito, validações
  repos_test.dart             # CRUD + RESTRICT (sqflite_common_ffi em teste)
```

- Estado: **Provider + `ChangeNotifier`** por feature, sem codegen. Simples de explicar.
- Toda validação de regra vive em `domain/regras.dart`, funções puras, testáveis sem banco.
- Repositórios expõem `Future<List<...>>` e recebem `Database` no construtor (injeção trivial).
- `intl` para datas e moeda; locale `pt_BR`.

## 11. Testes

- Unitários obrigatórios: produto vencido (ontem vence, hoje vale, amanhã vale), vínculo
  recusado por serviço, data de aplicação futura recusada, data posterior à validade recusada,
  conflito de horário, validação de campos, preço em centavos.
- Repositórios: CRUD e `RESTRICT` na exclusão, usando `sqflite_common_ffi` (roda no build
  Linux headless, sem emulador).
- Widget test: uma tela (lista de produtos com selo de vencido), para não abrir escopo.
- Sem teste de integração em aparelho: a verificação final é manual no celular de Alex.

## 12. Build e entrega

- `flutter build apk --release` na VPS → APK para instalar no aparelho.
- Seed de demonstração (comando/flag de debug): 5 pacientes, 6 produtos (2 vencidos), 3
  agendamentos, 2 aplicações — todos fictícios, nomes claramente inventados.
- Repositório git local em `/home/alex/repos/clinica-app`, entregável ao professor (zip ou
  GitHub privado, decidido no plano).
- Versão inicial `0.1.0`; nome do app: "Clínica Ana Carla".
- Sem permissões de rede no manifest.

## 13. Riscos

- **Toolchain na VPS**: JDK + Android SDK com 2–3 GB e Gradle pode ser lento ou esbarrar em
  RAM (5 GB). Mitigação: instalar antes de escrever UI, provar um APK "hello world" primeiro.
- **Build release do Gradle baixando dependências**: fechar o build de release antes do dia da
  apresentação, não na véspera.
- **Aparelho** — resolvido: Samsung Galaxy S25 FE, Android recente, instalação por APK fora da
  Play Store confirmada por Alex; `minSdk` 21.
- **Escopo**: cada tela nova depois da aprovação passa por novo desenho; o escopo deste
  documento é o que vale.

## 14. O que fica para quem construir

- Textos exatos das mensagens de erro e vazios de lista.
- Ícones, espaçamentos e cores além do tema base Material 3.
- Formato do seed (script Dart, `main` alternativo ou flag) e como desligá-lo em produção.
- Estratégia de busca (LIKE com `lower()` e remoção de acentos ou igualdade simples).
- Detalhes de como o APK chega ao celular (adb USB, cabo, ou envio do arquivo).
