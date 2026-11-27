# Demonstração offline

## Preparar o APK

Na raiz do projeto, execute:

```bash
./tool/flutter.sh build apk --release --dart-define=SEED=true
```

APK: `build/app/outputs/flutter-apk/app-release.apk`.
O seed só age em banco vazio (sem pacientes); não duplica os dados ao reabrir.
Use uma instalação de demonstração sem cadastros anteriores. Sem o define
`SEED=true`, o app não semeia dados nem altera o banco existente.
A instalação e a verificação no S25 FE ficam com o Alex.

## Apresentação em 6 passos

1. Desligue a internet e abra o app. Mostre os contadores do Início e, em
   Pacientes, os cinco cadastros fictícios: Ana Exemplo Souza, Bruno Teste Lima,
   Carla Demonstração Alves, Diego Fictício Rocha e Elisa Amostra Dias.
2. Cadastre um novo paciente fictício, por exemplo, “Fabio Demo”, e salve.
3. Crie um agendamento para amanhã para Fabio Demo, escolhendo um horário futuro,
   e confira o registro na agenda. Volte ao Início: o contador e o card "Agendamentos hoje" já
   aparecem atualizados ao voltar; toque no card para abrir a lista do dia (dali se chega ao
   paciente e ao vínculo de produto).
4. Abra o detalhe de Fabio Demo na lista de pacientes.
5. Toque em “Vincular produto”. **Destaque que o produto vencido continua visível,
   desabilitado, com o selo “VENCIDO — não pode ser vinculado”; ele não some da lista.**
   Mostre, por exemplo, Anestésico Tópico 30g vencido e Vitamina C 10ml com validade
   no dia em que o banco foi semeado. Faça a demonstração no mesmo dia do seed
   para mostrar o caso de validade hoje.

   O que dizer: “Vence hoje ainda vale; vencido desde ontem não pode ser vinculado.
   A tela mostra essa restrição em vez de esconder o produto.”

6. Vincule um produto válido a Fabio Demo, escolhendo a **quantidade** (padrão 1) e preenchendo os
   demais campos. Mostre o registro no histórico com a quantidade e volte a Produtos para mostrar
   que o saldo já vem descontado. Para exibir o bloqueio por falta de estoque, edite um produto e
   zere a quantidade: ele continua na lista de vínculo com "SEM ESTOQUE — não pode ser vinculado",
   desabilitado. Volte à lista de pacientes, tente excluí-lo e confirme a tentativa: mostre a
   recusa explicada pela existência de histórico (o agendamento e o vínculo são preservados).

## LGPD

Todos os dados do seed são fictícios; nenhum paciente real é utilizado.
Use somente dados fictícios também nos cadastros feitos durante a apresentação.
