# Início que se atualiza e tela "Hoje" (aditamento de 2026-11-27, nº 2)

## Por que

Alex criou um agendamento para hoje e o contador do Início continuou em 1 até ele fechar e reabrir
o app; e o card "Agendamentos hoje" não faz nada ao toque. Ele quer ver a lista do dia, entrar no
paciente e vincular produto a partir dali. "Push para atualizar" aqui é **recarregar ao voltar**,
não notificação.

## Escopo

1. Início recarrega os três contadores quando uma tela empilhada volta e quando o app volta do
   segundo plano.
2. Card "Agendamentos hoje" abre a tela **Hoje**: agendamentos do dia, em ordem de horário.
3. Na linha do Hoje: tocar abre o detalhe do paciente; um botão na linha vai direto ao vínculo de produto.
4. Agenda (`/agendamentos`) passa a abrir o detalhe do paciente ao tocar na linha.

## Não-objetivos

- Sem notificação local/push, sem serviço em segundo plano, sem sincronização.
- Sem mudança de schema, repositório novo ou regra de negócio nova.
- Sem filtro por período na tela Hoje (só hoje, como o card promete).

## Regras

- `ClinicaApp` abre rotas com `await` e, ao voltar, chama `InicioController.carregar()` — a única
  fonte dos contadores continua sendo o banco, nada de contador otimista.
- Rota inexistente mantém o aviso "Tela em construção." e não mexe nos contadores.
- Tela Hoje usa `AgendamentosRepo.listarPorData(hoje)` com o relógio injetado; vazio mostra
  "Nenhum agendamento para hoje."; puxar para baixo recarrega.
- Linha do Hoje: `HH:MM` + nome do paciente; toque → `/paciente`; ícone de remédio → `/vincular`.
  Ao voltar de qualquer uma das duas, a lista recarrega.
- Ordem: `data_hora ASC` (o repositório já garante), sem reordenar em memória por nome.

## Decisões

- Card abre tela própria "Hoje" em vez da Agenda completa (o número do card e a lista precisam
  contar a mesma história).
- Pacientes e Produtos vencidos ganham o mesmo refresh automático de graça; os cards deles não
  viram atalho nesta rodada.
