# Kit de playtest do nível 1: como usar

Guia para quem conduz sessões de playtest do Game QA Pitch de CDJ (21 dez 2026) no seu PC. O lançador atribui um código a cada jogador, abre o formulário com esse código e guarda os registos do jogo numa pasta por jogador. As perguntas, as hipóteses e a análise estão em `formulario_para_o_grupo.md`.

## Códigos por PC

| PC | Códigos |
|---|---|
| António von Hafe | A1, A2, A3… |
| Diogo Veríssimo | D1, D2, D3… |
| Francisco Silva | F1, F2, F3… |
| Joaquim Martins | J1, J2, J3… |
| Sofia Amador | S1, S2, S3… |

A letra é a inicial do primeiro nome de quem conduz as sessões. Cada PC usa apenas a sua letra, sem limite de jogadores, para que dois jogadores nunca partilhem o mesmo código. Quem joga pela página do itch.io usa o código `ITCH`, que o link desse sítio já preenche. O primeiro jogador, a 18 dez, ficou com o código `P1`, do esquema anterior.

## Instalação (10 min, uma vez por PC)

1. Aceitar o convite do GitHub, que chega por email, e descarregar o `kit_playtest_P2D.zip` em Releases do repositório privado `JOKAsLAB/P2D-playtest-kit`.
2. Antes de extrair: botão direito no zip > Propriedades > marcar **Desbloquear** > OK. Evita os avisos do Windows em cada ficheiro extraído.
3. Extrair para uma pasta própria, por exemplo `Documentos\playtest`. A pasta `jogo\` não se copia nem se move depois de extraída (ver Problemas).
4. Duplo clique em `sessao_tester.bat`. Na primeira execução, o lançador pergunta de quem é o PC e guarda a resposta em `posto.txt`.
5. Se o PC tiver saves ou opções do jogo em `%APPDATA%\P2D`, o lançador pergunta se os guarda em `dados\_antes_<hora>`. A resposta é `S`: nada se apaga e, no fim, o lançador propõe repô-los.
6. Ensaio com o código `TESTE`: New Game, morrer uma vez, fechar o jogo. A pasta `dados\TESTE\<data_hora>\` deve conter `deaths_log.csv`, `events_log.csv` e `sessao.txt`. O `TESTE` não abre o formulário e não entra no estudo.

## Em cada sessão

Só participam pessoas com 18 anos ou mais, até os docentes se pronunciarem sobre os 16 e 17 anos. O jogador responde no seu telemóvel.

1. No lançador, Enter aceita o próximo código livre. O código aparece em grande e o formulário abre no browser do PC, com o código já escrito.
2. O jogador lê o código QR da página com o telemóvel. No Edge: botão direito na página > Criar código QR para esta página. Sem telemóvel, responde no browser do PC.
3. O jogador responde às páginas 1 e 2 e para na secção «STOP HERE AND PLAY». Enter no lançador abre o jogo: New Game, um slot, Normal.
4. O jogo termina no fim do nível ou quando o jogador quiser parar. O lançador move os registos para `dados\<código>\<data_hora>\`.
5. O jogador regressa ao formulário, carrega Next e responde de imediato, sem conversa prévia. Segue-se a conversa final.
6. Enter no lançador passa ao jogador seguinte; `Q` termina.

## No fim do dia

O lançador propõe criar `playtest_<PC>_<data_hora>.zip` com as pastas dos jogadores. Os saves próprios e o `TESTE` ficam de fora. O zip envia-se ao Joaquim Martins pelo Discord. Cada zip contém todos os jogadores do PC até essa hora, pelo que o último substitui os anteriores. Depois, o lançador propõe repor os saves e as opções de antes das sessões.

## O que o jogo regista

- `deaths_log.csv`: cada morte, com fase, zona, causa e posição.
- `offers_log.csv`: cada oferta, com a escolha e os segundos a ouvir.
- `events_log.csv`: início de cada fase; crucifixo erguido, esgotado, recusado e perdido; fim do nível, regresso ao menu e fecho do jogo. A leitura destes dados no build das sessões está em `formulario_para_o_grupo.md`.
- `sessao.txt` (do lançador): código, PC, início, fim, minutos e código de saída do jogo.

Nenhum ficheiro contém o nome do jogador. As respostas ao formulário ficam no Google Forms.

Se a janela do lançador fechar durante uma sessão, a execução seguinte recupera os ficheiros para `dados\<código>\<data_hora>_recuperada\`. Ficheiros do jogo que apareçam entre sessões (por exemplo, de um teste no editor) vão para `dados\_soltos_<hora>\` e não se misturam com os do jogador seguinte.

## Problemas

- **«O Windows protegeu o computador»:** Mais informações > Executar mesmo assim.
- **O Windows bloqueia o `P2D.exe` sem opção de o executar (Smart App Control):** neste caso é preciso exportar o jogo no próprio PC. Descarregar o código exato deste build em `https://github.com/P2D2627/P2D/archive/8194d3c.zip`. Abrir o `Projeto/project.godot` no Godot, com os export templates da mesma versão instalados. Depois, Project > Export > Windows Desktop > Export Project, com «Export With Debug» desligado, para `jogo\P2D.exe` dentro do kit. Num PC de teste, o Smart App Control deixou correr o executável escrito pelo Godot e bloqueou as cópias dele.
- **O jogo ocupa o ecrã inteiro:** o lançador fica à espera por trás e retoma quando o jogo fecha.
- **«Codigo de outro PC»:** a letra do código pertence a outro PC. Para mudar o PC do kit, apaga-se o `posto.txt`.
