# Estoque por produto e baixa no vínculo (aditamento à spec de 2026-11-26)

## Por que

Alex pediu, no app Clínica, duas coisas que a spec original excluía de propósito
(§3: "sem controle de estoque, quantidade, entrada/saída"): ver **quanto tem em
estoque** na tela de produtos e **escolher a quantidade** ao vincular um produto
ao paciente, com baixa no estoque. Este documento substitui aquele não-objetivo
e a regra 4 do §8; o resto da spec de 2026-11-26 continua valendo.

## Escopo

1. `produtos` ganha `quantidade_em_estoque` (inteiro ≥ 0).
2. `aplicacoes` ganha `quantidade` (inteiro ≥ 1) — quanto foi usado naquele vínculo.
3. Lista de produtos mostra o saldo; o formulário de produto permite informar/ajustar o saldo.
4. Vincular produto pede a quantidade e desconta do saldo, atomicamente.
5. Histórico do paciente mostra a quantidade aplicada.
6. Seed de demonstração nasce com saldos e já com as duas aplicações baixadas.

## Não-objetivos

- Sem livro de movimentações, entrada/saída, histórico de ajustes ou auditoria de saldo.
- Sem alerta de estoque mínimo, sem custo médio, sem valor de estoque.
- Sem estorno automático: não existe exclusão de aplicação no app, então nada devolve saldo.
- Sem estoque por lote separado do produto (o lote continua sendo campo do produto).

## Schema (v2)

```sql
ALTER TABLE produtos ADD COLUMN quantidade_em_estoque INTEGER NOT NULL DEFAULT 0
  CHECK (quantidade_em_estoque >= 0);
ALTER TABLE aplicacoes ADD COLUMN quantidade INTEGER NOT NULL DEFAULT 1
  CHECK (quantidade >= 1);
```

`onCreate` já cria as colunas; `onUpgrade` de <2 aplica os dois `ALTER TABLE`.
Saldo de produto já existente fica **0** (não se inventa saldo); o ajuste é o
campo de estoque no editar produto.

## Regras

- Ordem das recusas no vínculo: vencido → data posterior à validade → data futura
  → quantidade inválida → estoque insuficiente. As três primeiras continuam em
  `validarAplicacao`; as duas últimas em regra própria.
- Quantidade é inteiro: `parseQuantidade` aceita só dígitos (0 permitido no
  cadastro de produto, ≥ 1 no vínculo); vazio, negativo, decimal ou texto → recusa.
- Mensagens exatas: `Informe a quantidade.` / `A quantidade deve ser pelo menos 1.` /
  `Estoque insuficiente: restam 3 unidades.` (singular: `resta 1 unidade.`).
- Dupla barreira: a tela desabilita produto com saldo 0 e mostra o motivo
  (`SEM ESTOQUE — não pode ser vinculado`), e `AplicacoesRepo.criar` relê o produto
  **dentro da transação**, refaz as regras e faz
  `UPDATE produtos SET quantidade_em_estoque = quantidade_em_estoque - ? WHERE id = ? AND quantidade_em_estoque >= ?`;
  se nenhuma linha mudar, lança `EstoqueInsuficienteError` e nada é gravado.
- Produto vencido continua visível e bloqueado; produto sem estoque idem. Nenhum dos
  dois é filtrado para fora da lista.

## UI

- Produtos: `Estoque: 12 un.` no subtítulo; com 0, `Sem estoque` em vermelho.
- Formulário de produto: campo `Quantidade em estoque` (numérico, padrão 0 no novo).
- Vincular: campo `Quantidade` (numérico, padrão 1) com o saldo do produto escolhido
  visível; Salvar só habilita com quantidade entre 1 e o saldo.
- Detalhe do paciente: aplicação mostra `Lote X — 2 un.`.

## Decisões do pai (Alex aprovou)

- Migração começa em 0, não em 1.
- Sem livro de movimentações; saldo é editável no produto.
- Quantidade padrão no vínculo: 1.
