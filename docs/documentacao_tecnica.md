# P2D: documentação técnica

O resumo do jogo, para quem chega, está no [README](../README.md). Este documento guarda o detalhe:
o que se pode experimentar, as medidas, as decisões de arquitetura, os testes e os créditos.

Aventura de plataformas 2D desenvolvida em Godot 4 para a unidade curricular de
**Projeto de Jogo 2D** (Mestrado em Desenvolvimento de Jogos Digitais, Universidade de Aveiro).
Tema: *Destroy Yourself*. Título: *O Deus!*

Uma alma sem passado acorda no inferno apenas com o nome e tem de subir sete níveis, um por pecado
capital, sem poder atacar. Cada demónio oferece-lhe um atalho, e o jogo regista o que o jogador
aceita. Quem a alma acha que é sai só das escolhas do jogador, para que sejam dele e não de uma
personagem já definida; fora delas, a alma só reage ao que acontece.

> **Estado:** a personagem jogável já anda, salta e tem controlo no ar, desliza nas paredes e salta
> delas, e o salto tolera pedidos ligeiramente fora de tempo. O jogo abre num menu principal, que dá
> acesso à sala de teste, ao nível 1 e à sala de treino, e tem pausa e opções gravadas. A câmara do
> jogo está descrita em "Câmara". Na sala de teste, dois demónios perseguem a personagem, mordem-na
> e, com o SP baixo, agarram-na; o crucifixo afasta-os, e quem morre recomeça a sala. O nível 1 já
> tem arte (chão, rochas e fundo em parallax), e o som começou pela personagem e pelo crucifixo.

Este documento tem duas partes. A primeira descreve, para toda a equipa, o que já pode ser
experimentado e as medidas que servem o desenho de níveis. A segunda, "Para quem programa",
documenta a organização técnica do projeto.

O desenho do nível 1 (as três fases, o comportamento dos cães, as medidas e a lista de verificação de
cada sala) está em `docs/nivel1_desenho.md`, e os artigos que o fundamentam em `docs/referencias/`.

## Experimentar

1. Instalar o Godot 4.7.x, versão standard (não a versão .NET).
2. No Project Manager, importar `Projeto/project.godot`. O projeto Godot encontra-se na subpasta
   `Projeto/`, e não na raiz do repositório.
3. Premir F5. O jogo abre no menu principal: New Game começa o nível 1, Settings abre as opções,
   Credits mostra os créditos e as licenças e Quit fecha o jogo. Uma cena aberta com F6 corre sozinha, sem menus nem pausa. A sala de teste,
   o blockout antigo e a sala de treino servem o desenvolvimento e ficam fora do menu: abrem-se com
   F6 (ver "Estrutura", em "Para quem programa").
4. A sala de teste (`scenes/levels/test_room/test_room.tscn`, com F6) tem um bloco elevado, com duas bordas, para experimentar os saltos a partir de
   uma borda, e uma chaminé de 120 px entre a parede esquerda e um pilar suspenso, por baixo do qual
   se entra a andar. A sala é maior do que o ecrã, e a câmara segue a personagem desde o início. Para
   a direita há uma corrida longa, uma escada de quatro degraus de 200 px, uma segunda chaminé de
   120 px junto à parede direita e, no topo desta, uma passagem que termina numa queda de 1500 px.
   Há dois demónios, um no chão da corrida longa e outro na passagem do topo (ver "Demónios").
   Durante o jogo, a tecla F3 passa pelas páginas do texto de depuração descrito em "Overlay de
   depuração" (números, luz e shaders, escondido), e a tecla F4 retira 10 SP à personagem, como um
   golpe, para experimentar a regeneração descrita em "SP".
5. O nível 1 é uma só cena, `scenes/levels/lust/level1.tscn`, com o tutorial e as fases 1, 2 e 3,
   e é ele que inicia uma partida nova. O New Game abre-o com a iluminação aprovada no protótipo,
   pela cena `scenes/levels/lust/level1_lit.tscn`, que herda o nível e lhe junta o `LightingRig` e,
   a seguir, o `LivingBackdrop`, o fogo do fundo ("Fogos do nível 1 e fundo vivo"). O
   `test_level1_lit.gd` verifica que o nível arranca
   sem erros, com os mesmos nós do protótipo além dos do fundo vivo, que os efeitos ligados por defeito são os aprovados e
   que o recomeço e o atalho da Asmodeu mantêm a luz. As duas cenas contam como o mesmo nível nas
   estatísticas da partida (`id` = `level1`), para que passar de uma para a outra não reponha as
   mortes nem volte a abrir as ofertas por mortes. No início das fases 2 e 3, a Asmodeu
   aparece e oferece o atalho; depois de várias mortes nessas fases, volta a oferecê-lo à entrada
   da zona onde ele morre (ver "Ofertas por mortes"). Na saída, depois da fase 3 ou pelo atalho,
   ela oferece o dom e despede-se, e o jogo passa ao nível 2, por agora provisório (ver "Menus,
   pausa e opções"). O blockout antigo, com uma cena
   por fase, continua na lista Levels do Main como Level 1: Lust (old blockout), fora do menu e sem
   iniciar partida. Cada cena também corre sozinha com F6, sem gravar nada.
6. Entrar numa fase grava o jogo, o que é indicado por "Saving" no canto do ecrã, com um a três
   pontos que se acendem em ciclo, um a cada 0,4 s (SaveIndicator › Dot Time;
   `test_save_indicator_dots.gd`, #354). A palavra fica parada e os pontos crescem à direita dela
   (`scenes/screens/dots_label.gd`, partilhado com o «Loading»): antes, o texto estava alinhado à
   direita e a palavra recuava a cada ponto, o que o playtest de 5/12 apontou. No
   `test_dots_label.gd`, a primeira letra desloca-se 0,0 px ao longo do ciclo. O menu
   principal passa a mostrar Continue e Load, descritos em "Gravação do jogo", com os três slots.
7. A sala de treino (`scenes/levels/gym/gym.tscn`, com F6) põe à prova, uma de cada vez, as mecânicas que já
   existem: movimento, paredes e chaminés, câmara, zona fixa da câmara, cães, matilha e agarrão,
   crucifixo, SP e morte. Cada estação ocupa um ecrã e tem uma placa que explica o que experimentar.
   As teclas 1 a 9 levam ao início da estação com esse número, e o 0 à décima. Quem morre recomeça
   no início da estação onde estava. Ver "Sala de treino".
Os controlos de teclado e rato escolhem-se em Settings ▸ Controls, entre três perfis. O comando é
igual em todos. No nível 1, os avisos do tutorial aparecem numa faixa em baixo, ao centro, um de
cada vez (ver "Avisos do tutorial"). Cada aviso mostra a tecla do perfil escolhido ou, se o último
aparelho usado foi o comando, o ícone do botão de um comando Xbox (A, X, RT, stick esquerdo). Muda
quando se usa o outro aparelho, quando se liga um comando e quando se desliga o último comando usado.

| Ação | WASD (predefinido) | Setas e QWEASD | Comando |
|---|---|---|---|
| Andar | A / D ou setas | setas | stick esquerdo ou D-pad |
| Saltar | Espaço | Espaço | A / Cross |
| Deslizar numa parede | no ar, A / D ou setas contra a parede | no ar, setas contra a parede | stick esquerdo ou D-pad contra a parede |
| Saltar de uma parede | no ar, Espaço encostado à parede | no ar, Espaço encostado à parede | A / Cross encostado à parede |
| Erguer o crucifixo | premir Shift no chão; fica erguido enquanto premido; com Crucifix em Toggle, até ao toque seguinte | premir Q no chão; fica erguido enquanto premido; com Crucifix em Toggle, até ao toque seguinte | premir RT / R2 no chão; fica erguido enquanto premido; com Crucifix em Toggle, até ao toque seguinte |
| Usar o encanto, depois de perder o crucifixo | premir Shift | premir Q | premir RT / R2 |
| Soltar-se de um demónio | premir Espaço repetidamente; com Hold to escape, mantê-lo premido | premir Espaço repetidamente; com Hold to escape, mantê-lo premido | premir A / Cross repetidamente; com Hold to escape, mantê-lo premido |
| Interagir | E | Ctrl | X / Square |

O terceiro perfil, Custom, começa igual ao predefinido, e cada ação pode receber outra tecla ou
botão do rato. O Esc, as teclas de depuração (F1 a F4 e F7 a F10) e a tecla Windows, que ao ser
largada abre o menu Iniciar e tira o foco ao jogo, estão reservados; o 1, o 2 e o
3, que na página dos números do texto de depuração recomeçam numa fase, não estão. As teclas W,
E, A, S e D do perfil das setas ficam livres para os upgrades.

| Ação | Teclado | Comando |
|---|---|---|
| Pausar e retomar | Esc | Start |
| Confirmar nos menus | Enter / Espaço | A / Cross |
| Voltar nos menus | Esc | B / Circle |
| Passar à página seguinte do texto de depuração (números, luz e shaders, escondido) | F3 | — |
| Retirar 10 SP à personagem (só na versão de depuração) | F4 | — |
| Recomeçar o nível na fase 1, 2 ou 3 (na página dos números do texto de depuração) | 1 / 2 / 3 | — |

## Mecânicas implementadas

A personagem ocupa 48 px de largura (o corpo tem 47, #443) e 96 px de altura, e estas duas dimensões servem de unidade às
medidas desta secção. Todos os valores foram medidos no jogo, cuja física corre a 60 passos por
segundo, seja qual for o monitor.

### Deslocação horizontal

A personagem tem uma única velocidade, 600 px/s, sem botão de corrida, e percorre a largura de um
ecrã Full HD (1920 px) em pouco mais de 3 segundos. Atinge essa velocidade em 0,18 s, ao fim de
61 px, e, quando a tecla é libertada, desliza 40 px (pouco menos de uma largura) até parar. O
arranque demorado dá peso à personagem, e a travagem curta mantém a resposta quando o jogador quer
parar. Os valores foram revistos depois dos testes com o grupo e com os professores, em que a
personagem parecia rápida e leve demais. A corrida abrandou, o arranque ficou mais pesado e a
subida do salto mais calma, com a mesma altura e o mesmo alcance. As reduções de velocidade
resultam de elementos do jogo, como o crucifixo e o nível da preguiça.

### Queda

A velocidade de queda aumenta até um máximo de 1400 px/s, atingido após uma queda de 166 px, cerca
de uma altura e três quartos. Como a velocidade de queda é limitada, o dano de queda, quando for
implementado, será calculado a partir da altura de onde a personagem cai.

### Salto de altura variável

Com o botão premido até ao ponto mais alto, o salto atinge 240 px, duas vezes e meia a altura da
personagem. Com o botão largado logo, o salto mínimo sobe 86 px; com o botão premido durante 0,1 s,
sobe 139 px. Entre estes valores, a altura depende do tempo durante o qual o botão é mantido. A
subida demora 0,45 s e a descida 0,27 s, o que evita que o salto pareça flutuar.

O salto é definido pela altura e pelo tempo até ao ponto mais alto, a partir dos quais se calculam
a gravidade e a velocidade inicial (Pittman, 2016). Assim, o salto completo atinge exatamente a
altura definida. Libertar o botão durante a subida aumenta a gravidade, o que encurta o salto.

### Controlo aéreo

Durante o salto ou a queda, a personagem pode mudar de direção com 70 % da aceleração que tem no
chão. Acelerar, travar e inverter o sentido demoram, por isso, cerca de uma vez e meia o tempo
correspondente no chão. Ao largar a direção a meio de um salto em corrida, a personagem desliza
59 px até parar, contra 40 px no chão.

O controlo aéreo permite corrigir um salto mal calculado. O jogo avalia o jogador pelas escolhas
que faz, e mortes causadas pelos controlos levariam a aceitar atalhos por frustração. O valor de
70 % é provisório e será afinado com a câmara e nos níveis.

### Tolerâncias do salto

Um salto pedido uma fração de segundo fora de tempo é aceite, e um salto que fica poucos píxeis
abaixo de um degrau também chega a ele. O objetivo é que um salto que o jogador sente como certo
não falhe sem razão aparente, o que se confundiria com falta de resposta dos controlos; o efeito
será confirmado em playtest. As tolerâncias beneficiam também quem reage mais devagar.

- Tolerância de borda (*coyote time*): durante 0,1 s (6 passos de física) depois de sair de uma
  plataforma sem saltar, a personagem ainda pode saltar. A correr, o último salto aceite parte com a
  parte de trás do corpo 51 a 60 px para lá da borda, conforme o ponto de onde a corrida começa.
- Tolerância de aterragem (*jump buffer*): um salto pedido até 0,1 s antes de aterrar fica guardado
  e é executado no primeiro instante em contacto com o chão. A altura continua a depender do tempo
  durante o qual o botão é mantido: um toque dado antes da aterragem produz o salto mínimo.
- Ajuda nos degraus: se a personagem cai contra a parede de um degrau com os pés até 16 px abaixo
  do topo, um sexto da sua altura, a andar para ele ou só encostada, sobe o que falta e pousa.
  Como o deslize, não obriga a empurrar; mas, sem direção premida e sem velocidade própria em
  direção à parede, só atua no topo de uma subida ao longo dela, para que a personagem, ao descer
  ao longo de uma parede com um vão, não fique pousada na quina da parede de baixo. Não atua
  durante a subida do salto, que já a leva por cima, nem quando o jogador empurra para o lado
  oposto, nem nos demónios, para que os encontros com eles não mudem. Nas plataformas de sentido
  único também não atua, porque não têm um lado contra o qual a personagem bata.

Durante a tolerância de borda, a gravidade continua a atuar, para que a personagem não pareça
caminhar no ar. Por isso, o último salto aceite parte 27,5 px abaixo da borda e sobe 212,5 px acima
dela, menos 27,5 px do que um salto dado na borda. Os dois tempos passaram de 0,07 s para 0,1 s
depois dos testes com o grupo e com os professores, e podem ainda ser afinados nos níveis.

### Paredes

No ar, encostada a uma parede, a personagem pode deslizar e saltar da parede.

O deslize começa quando a personagem toca numa parede no ar, sem ser preciso empurrar, e mantém-se
sem nenhuma direção premida. Termina quando o jogador empurra para o lado oposto, salta, chega ao
chão ou a parede acaba. No lado de um demónio continua a ser preciso empurrar, para que encostar-se
a um demónio no ar não trave a queda. Na descida, a velocidade fica limitada a 350 px/s, um quarto
da velocidade máxima de queda: se a personagem cair mais depressa, trava de imediato para esse
valor; se cair mais devagar, como no topo de um salto, continua a acelerar até ele. A 350 px/s,
desce uma altura do corpo em 0,28 s. Na subida, não há travão. Dispensar a direção premida, para
entrar no deslize e para o manter, segue as Game Accessibility Guidelines (s.d.-a), que recomendam
não obrigar o jogador a manter teclas premidas. Antes, só se entrava no deslize a empurrar contra a
parede, e nos testes com o grupo e com os professores o deslize quase não aparecia.

Sem direção premida, o motor de física só deteta o contacto com a parede pela margem de segurança
da colisão (0,08 px). A partir de cerca de x = 2048 px (valor medido), os arredondamentos dos
números de 32 bits fazem esse contacto aparecer e desaparecer: no nível 1, a personagem caía a meio
de 226 das 322 paredes e, ao saltar a direito encostada a uma parede, não entrava no deslize. Por
isso, no ar e sem direção premida, a personagem é encostada 1 px por frame a uma parede do nível que
esteja a essa distância, desde que a parede esteja ao seu lado no início e no fim desse frame, para
não passar além do fim da parede nem ser levada para a quina de uma parede cujo topo passa ao cair.
O lado de um demónio fica de fora. Com esta correção, não cai a meio de nenhuma das 322 paredes, e
o custo é de até quatro testes de colisão por frame, cerca de 10 µs no pior caso.

O salto da parede é dado com a tecla de saltar sempre que a personagem toca numa parede no ar,
empurrando-a ou não. A personagem sai para o lado oposto à parede, à velocidade máxima da corrida e
com a altura de um salto completo (240 px). Como a direção do salto é sempre a de afastamento da
parede, numa chaminé basta premir a tecla de saltar, o que mantém os controlos simples (Game
Accessibility Guidelines, s.d.-b). Durante 0,2 s após o salto, a corrida não responde, e a
personagem afasta-se 120 px da parede. É este bloqueio que impede a subida de uma parede isolada:
mesmo com a melhor combinação de teclas, cada salto devolve a personagem à mesma parede 234 px mais
abaixo. Entre duas paredes próximas, numa chaminé, a subida não tem limite; na chaminé da sala de
teste, com 120 px de largura, cada salto sobe 87 px premindo apenas a tecla de saltar. A regra de
que uma parede isolada não se sobe por saltos da parede aguarda a confirmação do grupo.

Tal como na borda de uma plataforma, existe uma tolerância: durante 0,1 s depois de largar uma
parede, a tecla de saltar ainda produz o salto da parede. Os valores do deslize e do bloqueio são
provisórios e serão afinados com a câmara e nos níveis.

### Crucifixo

Enquanto o jogador recusar os upgrades, o crucifixo é a sua única defesa. Ergue-se ao premir o
Shift ou o gatilho direito do comando (RT / R2) com a personagem no chão e fica erguido enquanto o
botão estiver premido e houver carga. A carga funciona como uma bateria de 5 s: cada segundo
erguido gasta um segundo, e largar o botão guarda o resto. Com o crucifixo em baixo, a carga volta a
encher de vazia a cheia em 15 s, pelo que cada segundo gasto volta em 3 s. Um toque dado até 0,1 s
antes de aterrar ainda o ergue na aterragem, se o botão continuar premido, à semelhança da
tolerância do salto. Baixa quando o botão é largado, quando a personagem sai do chão ou morre, ou quando a
carga acaba. Depois da morte, nenhum toque o ergue até o nível recomeçar (#471). Se a carga acabar, o crucifixo fica bloqueado durante os 15 s em que volta a encher;
um toque dado até 0,1 s antes do fim do bloqueio também conta. Depois de baixar com carga, fica
pelo menos 0,35 s em baixo, para que toques rápidos não façam a luz piscar mais de três vezes por
segundo (medido: sem este tempo, toques a cada dois frames erguiam-no 60 vezes em 2 s).

Só um toque dado durante o jogo ergue o crucifixo. Um botão que já vinha premido, do bloqueio, do
menu principal ou da pausa, não o ergue até ser largado e premido outra vez. Assim, o jogador
decide sempre o momento e, se puser o crucifixo no botão esquerdo do rato no perfil Custom, o clique
nos menus, que passa a ser o mesmo botão, nunca o ergue por engano. Durante a pausa, o tempo de uso
para.

Para quem não consegue manter um botão premido, a linha Crucifix do separador Controls (#340)
troca Hold, o predefinido, por Toggle: um toque ergue o crucifixo e o seguinte baixa-o. A carga, o
bloqueio e todos os tempos ficam iguais, e o crucifixo continua a baixar sozinho quando a carga
acaba ou quando a personagem sai do chão ou morre; para o erguer outra vez é preciso um toque novo. O toque
que o baixa não fica guardado como pedido para o erguer, senão voltaria a subir passados os 0,35 s
em baixo. A linha diz Hold ou Toggle, e não On ou Off, porque o nome da escolha explica o que faz.
A alternativa segue as Game Accessibility Guidelines (s.d.-a), que pedem uma alternativa a manter
botões premidos.

Com Toggle, a dica do tutorial diz «Press» onde diz «Hold»: «Press to raise the crucifix.» no
nível 1 e «Press to raise the crucifix / and drive it away» na gruta. A legenda guarda o texto do
Toggle no metadado `toggle_text`; o `TutorialHints` escolhe um dos dois e troca-o logo quando a
opção muda na pausa, também na faixa. A dica não ensina a baixar o crucifixo: quem escolheu o
Toggle leu na descrição da opção que o toque seguinte o baixa, e a dica fica só com a ação que a
ameaça pede.

Erguido, o crucifixo:

- abranda a personagem: a velocidade máxima desce de 600 px/s para 150 px/s (25 %);
- só se ergue com os pés no chão do nível: em cima de um demónio não, e baixa se ela lhe subir para
  cima (#442). Um demónio contava como chão, e o crucifixo empurrava-o com ela às costas;
- afasta também os imps do nível 3. Atirado, o imp fica 0,5 s atordoado antes de poder ser atirado
  outra vez, para não saltar sem parar contra uma parede (10 vezes em 3 s antes, 4 agora). Um imp que
  caia na cabeça da personagem é empurrado para o lado a 600 px/s (Knock Off Speed), como um cão;
  antes ficava lá de pé. Teste: `test_imp_repel.gd`;
- impede o salto. Um salto pedido com o crucifixo erguido é descartado, e não acontece quando o
  crucifixo baixa;
- afasta os demónios e as almas perdidas que estiverem a menos de 200 px; o que estiver mais longe
  não se move. As almas são empurradas para fora desse raio a 1500 px/s. Os demónios são atirados
  para longe do crucifixo, cerca de 200 px com 40 px de altura, ou só na horizontal se estiverem no
  ar, e ficam 0,3 s parados onde aterram. De muito perto, o empurrão soma-se ao arremesso enquanto
  o demónio está no raio, e ele vai parar a cerca de 300 px;
- acende uma luz quente cujo alcance mostra o raio do afastamento. Quando resta segundo e meio de
  carga, a luz pulsa duas vezes por segundo, cada vez mais fundo, como aviso de que o crucifixo vai
  baixar.
  A descida mais funda, para 40 % do brilho, coincide com o instante em que o crucifixo baixa. O som
  do crucifixo erguido treme com a luz e, com comando, a vibração cresce ao mesmo tempo. Duas vezes
  por segundo fica abaixo do limite de três dos critérios 2.3.1 e 2.3.2 da WCAG 2.2, para quem tem
  epilepsia fotossensível
  ([Understanding 2.3.1](https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html)),
  e a luz nunca se apaga.

A carga limitada obriga a escolher quando usar a única defesa. Um uso curto custa só o seu tempo,
mas esvaziar a carga custa o bloqueio inteiro: o aviso do último segundo e meio pede ao jogador que
largue o botão a tempo (ADR 0066). Ao contrário do deslize na parede, o crucifixo obriga a manter o
botão premido: o esforço de o segurar faz parte da mecânica, e cada uso está limitado à carga. Uma
opção para o erguer e baixar com toques, em vez de manter o botão premido, fica para as opções de
acessibilidade.

O jogador tem o crucifixo desde o início e perde-o, de vez, ao aceitar o primeiro upgrade: nesse
momento, o crucifixo baixa e sai do jogo. Os valores são provisórios e serão afinados em playtest.

### SP

Os SP (*Soul Points*, pontos de alma) são a vida da personagem. Começam no máximo, 100 SP, descem
com o dano e nunca saem do intervalo entre 0 e o máximo. Com 25 SP ou menos, a personagem fica com
o SP baixo, o momento a partir do qual o jogo a avisará do perigo. A 0, os SP acabam, e desde então
nem o dano nem a cura os alteram. O máximo é um valor de dados e muda sem alterar código.

Os SP recuperam sozinhos. Depois de cada golpe, a regeneração para durante 2 s, e um golpe dado
nesse intervalo recomeça a contagem. Depois, a regeneração recomeça a 1,5 SP/s e acelera em linha
reta até 6 SP/s ao fim de 5 s, velocidade que mantém até encher.

A subida gradual mantém o peso de cada golpe: logo a seguir, a personagem continua fraca durante
alguns segundos, e quem evita o dano durante mais tempo recupera mais depressa: nos 2 s a seguir à
pausa, a regeneração dá só 4,8 SP. Depois de um golpe que deixe 20 SP, a personagem sai do SP baixo
ao fim de 4,07 s e enche ao fim de 17,22 s, contados desde o golpe. Com os valores anteriores (3 s
de pausa, de 0,5 a 3 SP/s em 10 s), os mesmos tempos eram 7,65 s e 33,85 s; no playtest de 5 de
dezembro, a recuperação pareceu lenta, e a velocidade passou para cerca do dobro. Estes valores foram
medidos com o `measure_soul_points.gd` (ver "Testes e medidas"), que usa o componente do jogo.

As pancadas dos demónios tiram SP (ver "Pancada e agarrão"). A tecla F4 da versão de depuração
continua a retirar 10 SP, para experimentar a regeneração sem demónios. Os valores são provisórios
e afinam-se a jogar.

### Demónios

Os demónios do nível 1, o da luxúria, perseguem a personagem. Como ela não pode atacar, só pode
fugir, erguer o crucifixo ou, se for agarrada, soltar-se. Cada demónio está sempre num destes
estados:

| Estado | O que o demónio faz |
|---|---|
| Parado | Espera no seu posto, onde o nível o colocou e virado para onde o nível o virou, até reparar na personagem. Com ronda, é a pausa entre duas idas, sorteada por cada demónio entre 0,8 e 2 s. |
| Ronda | Vai e vem a passo, a 150 px/s, num troço de 480 px do seu chão, centrado no posto. Vira-se nas pontas, à beira de um desnível e contra uma parede. Fora do ecrã, fica parado. |
| Alerta | Ao reparar na personagem, vira-se para ela e fica 0,3 s parado onde está, o tempo de ladrar, antes de a perseguir. Por cima da cabeça surge um "!", com o som de alerta do cão (1,8 s); o "!" fica mais 0,5 s já na perseguição, para se conseguir ler. Quando o som de alerta acaba, se o cão ainda a perseguir, ouve-se um de dois sons de quem se fixou na presa, ao acaso. |
| Perseguir | Segue-a a cerca de 560 px/s, no chão onde está. A personagem corre a 720 px/s, pelo que fugir resulta, mas com pouca margem. |
| Aviso | Antes de cada ataque, mostra qual vem, para que o jogador tenha tempo de reagir: antes da mordida, alarga-se e baixa durante 0,1 s, sem parar de correr; antes do salto, para e encolhe durante 0,35 s. |
| Atirar-se | Salta para onde a personagem vai estar, entre 200 e 420 px, e fica 0,35 s parado onde aterra. |
| Recuar | Depois de cada ataque, afasta-se de frente para a personagem, a cerca de 400 px/s, até ficar a cerca de 130 px dela. Enquanto não pode voltar a atacar, vai e vem entre cerca de 130 e 190 px dela, a cerca de 180 px/s e sempre virado para ela, e depois corre para ela e ataca à chegada. |
| Agarrar | Segura a personagem até ela se soltar ou morrer (ver "Pancada e agarrão"). |
| Atirado | Atirado pelo crucifixo, ou pela personagem quando esta se solta, voa até aterrar. |
| Repelido | Depois de atirado pelo crucifixo, fica 0,3 s parado onde aterrou e volta a perseguir. |
| Atordoado | Depois de atirado pela personagem ao soltar-se, fica 1,2 s no chão, achatado e mais escuro, e depois recua ou volta a perseguir. |
| Fora de alcance | Com a personagem num chão ou numa parede acima ou abaixo do que os seus ataques chegam, não a segue por baixo nem por cima: para virado para ela e ladra, e depois anda para trás e para a frente num troço de 160 px à volta do sítio onde parou e, em cada ponta, volta a parar e a ladrar; contra uma parede ou na borda do seu chão, do lado dela, salta no sítio. Se ela sair do troço por cima dele, corre por baixo à velocidade da perseguição até ficar debaixo dela e anda aí. O cão maior não fica debaixo dela: para 240 px ao lado, do lado de onde vem (Out Of Reach Stand Off), para que o seu salto chegue a ela de qualquer ponto do troço, e as suas pausas duram 0,2 a 0,4 s em vez de 0,6 a 1,2 s. Se uma parede ou a borda do seu chão o travar antes desse sítio, anda no troço onde parou e só volta a correr atrás dela quando ela se afastar mais de meio troço (80 px); antes, voltava logo a bater na parede e ladrava no mesmo sítio a cada pausa. Se ela descer ao seu alcance, volta a persegui-la. Enquanto a vir, nunca desiste; se ela sair da sua vista, ladra mais 3 s para onde ela estava e depois vai procurá-la. |
| Procurar | Quando uma parede a esconde durante 0,5 s, vai a 300 px/s até onde a viu pela última vez, ou até onde o seu chão deixa, e fareja ali durante 2,5 s, virando-se para o outro lado a meio. Se a vir, fica alerta e volta a persegui-la; se não, desiste. Fora do ecrã, desiste logo. Os dois bips a descer do início da procura estão desligados (Play Beeps, no nó `DemonSounds`); o "?" sobre a cabeça está desligado desde a linha de vista (Shows Search, no nó `Mark`). |
| Voltar | Depois de desistir, volta ao posto a passo, a 200 px/s, e retoma a ronda. Se a vir à frente pelo caminho, fica alerta e volta a persegui-la. |

O demónio vê a personagem a menos de 1100 px, mais de meio ecrã, se não houver uma parede entre os
seus olhos e o meio ou a cabeça dela: um muro baixo ou uma borda que tape só uma das duas não a
esconde. Só repara nela se estiver à sua frente, ou atrás a menos de 220 px (20 % do alcance), e
por isso é possível passar-lhe pelas costas. Também só começa e continua a persegui-la enquanto ele
próprio estiver no ecrã, para que nenhum demónio venha de onde o jogador não o vê; um ataque que já
começou acaba, mesmo que o demónio saia do ecrã a meio. Continua a persegui-la para lá dos 1100 px, e
desiste quando ela se afasta mais de 1600 px ou quando ele sai do ecrã; quando uma parede a esconde,
vai procurá-la. Tem dois ataques, e só ataca a personagem praticamente à mesma altura (até 24 px
de diferença):

- **Mordida.** A menos de 100 px, morde a correr: continua a persegui-la durante o aviso e morde
  onde está.
- **Salto.** A menos de 360 px, salta às vezes, mas nunca a menos de cerca de 190 px, onde espera
  para atacar (ver abaixo): a probabilidade é de 90 % por cada segundo em que a personagem está ao
  alcance, o que torna o salto legível, pelo aviso, mas não previsível. No início do aviso, aponta
  para onde ela vai estar quando ele aterrar, se mantiver a velocidade, e não muda de pontaria:
  mudar de ritmo ou de direção durante o aviso faz o salto falhar. Nunca salta para um buraco, nem
  para uma personagem que, quando ele aterrar, já lhe terá passado.

Em grupo, cada demónio decide sozinho, mas o conjunto lê-se como uma matilha:

- os corpos dos demónios não colidem entre si, para que não tremam nem se bloqueiem. Em vez disso,
  um demónio a menos de 24 px de outro, no mesmo chão, afasta-se dele a 150 px/s, seja qual for o
  seu estado, exceto a meio de uma investida, de um salto, de uma descida ou de um arremesso, ou a
  correr na caça (ponto seguinte), e nunca para fora de uma borda; em ronda, a voltar ou fora de
  alcance, para a essa distância de outro, como numa parede. É a regra de separação dos bandos de
  Reynolds (1987). Assim, dois demónios nunca param um em cima do outro, e cada um lê-se como um
  animal à parte;
- na caça, enquanto persegue a personagem à vista dela ou avisa de um ataque, cada demónio passa
  pelos outros, e só um encostado a ela o faz parar, a 24 px dele (ADR 0053). Com ela fora de
  vista, um demónio atrás de outro fica a 24 px dele, e chegam um atrás do outro ao sítio onde a
  procuram. Só conta um demónio que também a persegue, incluindo um em alerta ou à espera fora do
  alcance: um parado, em ronda, a voltar ou a procurar não trava os outros. Dois que a procurem no
  mesmo sítio farejam à mesma distância um do outro;
- atacam à vez: de cada lado da personagem, só um demónio de cada vez avisa de um ataque ou o faz.
  Fica com a vez o primeiro que acabar a sua espera, que é sorteada, e larga-a quando morde, quando
  acaba o salto ou quando deixa de poder atacar, por exemplo se for atirado pelo crucifixo. Larga-a
  também quando não consegue chegar mais perto dela, por causa de uma borda, de uma parede ou de
  outro demónio encostado a ela, para que a vez passe a quem a pode usar. Assim, há no máximo dois
  avisos de mordida ao mesmo tempo, um de cada lado, e cada um dá tempo para fugir. A exceção é a
  personagem saltar por cima de um demónio com a vez: até à mordida seguinte de cada um, podem
  atacar dois do mesmo lado. Em 60 s, contra a personagem parada, que nesta medida não leva dano,
  cinco demónios, três de um lado e dois do outro, avisaram cada um de 56 a 65 ataques, e o maior
  intervalo sem atacar ficou entre 1,6 e 2,9 s em nove sorteios diferentes, contra até 12,7 s
  antes, porque continuam a atacar enquanto ela pisca (ADR 0055). O que avisa ou salta é desenhado
  à frente dos outros, para que nenhum o tape (ADR 0053);
- cada um persegue e recua ao seu ritmo, até 10 % acima ou abaixo dos valores, para que nunca se
  movam em uníssono. Dois a correr para o mesmo lado com os corpos sobrepostos separam-se: o que vai
  mais devagar abranda para metade até o outro passar (Pace Spread, ADR 0053);
- sempre que fica em condições de atacar, cada um espera um tempo sorteado entre 0 e 0,3 s, para
  que não ataquem todos no mesmo instante. Espera a cerca de 130 px da personagem e, depois de uma
  mordida, fica aí também o resto dos 0,3 s de recuperação; sem a vez, fica aí até ela se libertar.
  Enquanto espera, vai e vem entre cerca de 130 e 190 px dela, a cerca de 180 px/s, um terço da
  velocidade da perseguição, para que a corrida até ela se leia como o início do ataque. Troca de
  sentido numa borda, contra uma parede ou junto de outro demónio parado, e passa pelos que andam,
  para que dois encurralados nunca fiquem um em cima do outro. Entre os que se cruzam a andar para
  o mesmo lado, o da frente vai até 50 % mais depressa e o de trás até 50 % mais devagar, para que
  se separem em vez de andarem como um só. Só fica parado se estiver encurralado a menos de 130 px
  (ADR 0052). Acabada a espera, corre para ela e morde à chegada, com o aviso de
  0,1 s já em corrida, para que a pausa se sinta depois de cada ataque e nunca antes dele. O
  primeiro ataque depois de a ver não espera: o "!" e o bip do alerta já o anunciam e, com a
  personagem ao alcance, o aviso da mordida começa um passo de física (1/60 s) depois do alerta,
  sem sortear a espera (ADR 0051);
- enquanto a personagem pisca, depois de uma pancada, continuam a atacar à vez, e os ataques,
  mordidas e saltos, acertam e tiram SP. Com muitos demónios, ela perde o SP depressa e acaba
  agarrada: com cinco, três de um lado e dois do outro, fica com o SP baixo ao fim de 1,7 a 2,1 s,
  contra 5,4 a 5,9 s com um só, em nove sorteios diferentes (no sorteio do `test_demon.gd`, 2,3 s
  desde a mordida contínua nas costas, #271; os nove por medir de novo). O piscar já não a protege deles, e
  para escapar tem de fugir ou erguer o crucifixo. No segundo depois de ela se soltar de um
  agarrão, e com ela agarrada por todos os que a podem agarrar, nenhum ataca, e cada um espera no
  seu vaivém (Attacks Invulnerable Man, ADR 0055). Sem esse valor, como nos outros demónios,
  nenhum ataca enquanto ela pisca;
- mordem quem lhes está em cima. A personagem que aterra num cão, mesmo só na ponta das costas,
  leva logo a mordida dele (10 SP), que a atira num salto por cima dos cães até ao chão livre mais
  perto (#442): conta os cães de cada lado e escolhe a saída mais curta, sem parede, buraco nem
  picos. A mesma situação dá sempre o mesmo salto. O salto tem pelo menos 120 px (Back Bite
  Knockback Distance) e no máximo 480 px (Back Bite Max Distance), e quanto mais longo, mais alto,
  de 48 a 90 px. Se os cães forem demais para um só salto, dá o maior, cai mais perto da
  saída, em cima de outro cão, e é atirada outra vez para o mesmo lado: com 6 cães de um lado e 5 do
  outro, sai pelo dos 5 em 2 ou 3 saltos. Sem saída de nenhum dos lados, atira-a 120 px para o lado com espaço. Duas mordidas
  nas costas, deste cão ou de outro, têm sempre pelo menos 0,4 s entre elas
  (Back Bite Interval, #271), e o intervalo nunca desce de 0,34 s, para que os clarões das mordidas
  fiquem abaixo de três por segundo (WCAG 2.3.1). Com o SP baixo, a mordida agarra-a como qualquer
  pancada, e ela cai através do cão até ao chão, onde se afunda, nunca em cima dele. Antes, a
  mordida fazia-a saltar no sítio e ela voltava a cair no mesmo cão: parada 3 s em cima de um,
  passava 62 % do tempo sem controlo e levava 7 mordidas, e a correr sobre três cães grandes
  andava 368 px em cima deles. Um arremesso sempre igual não chegava: numa matilha de cinco,
  ainda a levava uns 250 px de costas em costas. Medido com 1, 2, 3 e 5 cães, normais e grandes,
  leva agora uma só mordida e está no chão 0,6 s depois de cair, no máximo. A mordida entra em qualquer piscar, também no segundo depois de a
  personagem se soltar de um agarrão. Entre dois cães, em cima dos dois, só um morde de cada vez.
  A área que a procura cobre as costas todas: antes tinha os 48 px do demónio de pé para que foi
  feita, e nas pontas das costas do cão ninguém era mordido. Só morde quem está em cima do cão:
  encostar-se a ele, saltar ao lado dele ou atravessá-lo, mesmo a saltar para fora dele, não
  (Bites Who Lands On It, ADR 0056). Junto a uma parede que não lhe deixa espaço ao lado, atira-a para o lado
  aberto. Sem a mordida, como nos outros demónios, a personagem é só empurrada para
  fora de cima dele (ADR 0022).

Todos os saltos de um demónio caem com a mesma gravidade e com o mesmo ângulo, como um salto dado
com menos força: um salto mais curto é mais baixo e mais rápido. O de 420 px sobe 32 px e dura
cerca de 0,31 s, pela conta; o de 200 px, medido pelo `measure_demon.gd` contra a personagem
parada, sobe 15,22 px (15,2 pela conta) e está de novo no chão 0,22 s depois de partir (ver "Salto
calculado a partir do desenho"). Os valores são provisórios e afinam-se a jogar.

É o desenho do nível que limita os demónios. Por omissão, um demónio não sobe, não salta para cima
e para à beira de um desnível (ver a seguir a opção que o deixa subir e descer). Como nenhum salto passa dos 32 px de altura, um degrau de 48 px, uma largura da
personagem, trava-o, e uma plataforma dessa altura protege-a dos ataques. Só é um refúgio se tiver
uma saída para fora da vista dos demónios, porque um demónio que a vê nunca desiste (ver "Nunca
desiste enquanto a vê", em "Para quem programa"). Um demónio que veja a
personagem num sítio desses para onde está, virado para ela, em vez de a acompanhar por baixo de um
lado para o outro, e o jogador lê que ali não lhe chega. O mesmo vale ao contrário: um demónio numa
plataforma alta, de onde não desce, não corre até à borda para a acompanhar lá de cima. Um salto da personagem no chão do demónio
não conta, porque ela só pode voltar a descer: a perseguição continua. Quem desenha um nível sabe
assim até onde cada demónio chega, sem limites invisíveis. A exceção é o crucifixo, que pode
atirar um demónio de uma borda abaixo: o demónio cai, fica no chão onde aterra e, se vir a
personagem, persegue-a a partir daí. Quando desiste, tenta voltar ao posto, e fica onde a borda ou
uma parede o param, fazendo aí a ronda; nunca fica a tentar subir. O posto não muda: de cada vez que
desiste, volta a tentar chegar-lhe. É uma mecânica: o jogador pode gastar o crucifixo para tirar
um demónio do caminho, e os níveis podem oferecer-lhe bordas e buracos para onde o atirar.

Uma opção, desligada no demónio da luxúria, deixa um demónio subir e descer atrás da personagem,
com alturas a que só ela chega (o salto dela sobe 240 px). Liga-se com dois valores do ficheiro de
dados: Jump Height, o degrau mais alto que o demónio sobe, e Max Drop, a queda mais funda que
desce; a 0, o demónio comporta-se como acima. Ligá-la num nível contraria a regra "o chão é dos
cães" do nível 1 e é uma decisão do grupo. Na sala de testes e na estação 10 da sala de treino, os
demónios usam-na com 96 px e 240 px:

- **Subir.** Com a personagem acima do seu alcance e um degrau no caminho, o demónio salta-o a
  correr, com a gravidade do seu salto de ataque, e passa a quina com 6 px de folga. Sem aviso: o
  aviso diria ao jogador que vem um ataque. Um degrau mais alto do que Jump Height, uma plataforma
  por cima dele ou a borda do seu chão deixam-no fora de alcance, como antes.
- **Descer.** Com a personagem abaixo do seu alcance, desce a borda aos saltos, com o mesmo salto.
  Antes de descolar, joga o arco passo a passo e só salta se aterrar num chão até Max Drop mais
  abaixo; uma parede, um teto ou o vazio deixam-no fora de alcance. À velocidade do cão mais rápido
  da matilha (561 px/s), o corpo aterra todo até cerca de 230 px depois da quina numa queda de 96 px,
  e até cerca de 314 px numa de 240 px; lá em baixo, esse chão tem de estar livre.
- **Voltar.** O demónio guarda o caminho por onde saiu do seu chão, até 8 passos, e no regresso
  refá-lo do último para o primeiro. Um passo que não consegue desfazer, como uma queda mais funda
  do que o seu salto, deixa-o nesse chão (ver "Posto e regresso"). Ao procurar a personagem, sobe e
  desce até ao chão onde a viu pela última vez.

Ao descolar, o retângulo provisório estica (0,8 × 1,25) e, ao aterrar, encolhe (1,25 × 0,75),
voltando ao tamanho em 0,2 s. Ao descolar, e também ao atirar-se à personagem, ouve-se um salto
provisório; os bips de descolar e de aterrar estão desligados.

Os valores são os do demónio da luxúria, num ficheiro de dados (`scenes/characters/demon/lust_demon_stats.tres`);
mudam sem alterar código e são provisórios. O aviso é, por agora, um retângulo que muda de forma e
de cor, com uma forma para cada ataque, à espera da arte e do som; a mordida precisa de uma animação
e de um som próprios. O demónio do tutorial, que fala e não persegue, terá uma cena própria
(ver "Demónio: estados, dados e famílias de personagens").

### Pancada e agarrão

Um demónio nunca mata com uma pancada: a morte vem sempre de um agarrão, a que o jogador pode
resistir. Com o SP acima do baixo, a mordida tira 10 SP e o salto 20, e a pancada atira a
personagem para trás e para cima (150 px e 40 px de altura na mordida, 250 px e 70 px no salto), sem
controlo até aterrar. A seguir, a personagem fica 1 s invulnerável, a piscar, mas os ataques dos
demónios do nível 1 acertam na mesma (ADR 0055).

Com o SP baixo (25 SP ou menos), ou quando a pancada a deixaria a 0, o demónio agarra-a em vez de
lhe tirar SP, se houver chão por perto (ver abaixo). Agarrada, a personagem para logo, não corre nem salta, e o crucifixo baixa; se for
agarrada no ar, mesmo encostada a uma parede, cai a direito até ao chão. Solta-se premindo o salto
repetidamente: 8 vezes, com um demónio. A animação de fuga corre durante todo o agarrão, e cada
toque troca a mão que a personagem tem levantada, para que cada toque se veja. Um segundo demónio
pode juntar-se a meio, e pede mais 6. Com dois, o agarrão fica cheio: nenhuma pancada entra, e os
outros demónios esperam a cerca de 130 px. Se o jogador parar de premir, o progresso desce: ao fim de 0,25 s sem premir, perde metade
da barra por segundo, pelo que quem prime 4 vezes por segundo não perde nada. Se não se soltar em
3 s, a personagem morre, o aviso sai com a névoa, o ecrã escurece e o nível recomeça 0,7 s depois. Se
morrer por outra causa enquanto está agarrada, como nos picos letais, o agarrão acaba da mesma forma:
os toques deixam de contar e o aviso sai. A morte não leva texto: a animação e o escurecer dizem-no.

O demónio só agarra com chão por perto: até 64 px por baixo dele e com a personagem sobre o mesmo
chão (até 48 px de diferença). O salto do ataque cumpre isto; uma queda de uma plataforma não. A
cair, a mordida que a agarraria tira-lhe SP e atira-a, mas deixa-a sempre com 1 SP pelo menos. O
tempo do agarrão só conta, e o desenho só se afunda, com a personagem e os demónios que a agarram
pousados no chão; os toques para se soltar contam sempre. Um demónio que agarra fica parado, e
só um agarra de cada lado: um segundo do mesmo lado não ataca e espera à distância; do outro lado,
junta-se (`test_grab_escape.gd`).

Durante o agarrão, a personagem e os demónios que a agarram afundam-se no chão, até 96 px, ao ritmo
do tempo que passa: o jogador vê quanto tempo lhe resta sem olhar para um número. O afundar é só
desenho, porque os corpos não se enterram, e por isso funciona em qualquer chão, mesmo numa
plataforma fina. Por agora não tem som.

Ao soltar-se, a personagem atira os demónios que a agarravam para longe (200 px, com 40 px de
altura), e cada um fica 1,2 s atordoado no chão. É a janela para fugir, e vê-se no ecrã. A
personagem fica ainda 1 s invulnerável a todas as pancadas, também às dos demónios do nível 1,
para não ser agarrada de novo logo a seguir.

A personagem e os demónios não se atravessam: param encostados, também a meio de um salto. A
personagem nunca fica de pé em cima de um demónio: é empurrada para o lado a 600 px/s, sem correr
nem saltar até pisar outra coisa. Assim, a cabeça de um demónio, onde a mordida não chega, nunca é
um sítio seguro. O mesmo vale ao contrário: um demónio nunca fica de pé em cima da personagem, e é
empurrado para o lado a 600 px/s. Se os dois ficarem presos, porque o empurrão bate em paredes dos
dois lados, como num buraco da largura de um corpo, atravessam-se ao fim de 0,1 s até se
separarem; enquanto se sobrepõem, o demónio não ataca.

Os valores estão em `scenes/characters/player/grab_stats.tres` (o agarrão), no ficheiro de dados dos demónios (o dano
e os arremessos) e na cena da personagem (a invulnerabilidade), e são provisórios.

Para quem não consegue premir depressa, a opção Hold to escape (separador Controls, por baixo de
Crucifix) troca os toques por manter o salto premido: 1,2 s com um demónio, mais 0,9 s com o
segundo, o que cabe nos 3 s do agarrão. Só conta a partir de um toque dado já durante o agarrão,
para que um salto que vinha premido de antes não solte a personagem sozinho, e o texto passa de
"Break free" a "Hold to break free". O aviso tem as medidas de antes da #380 (texto de 42 px com
contorno preto de 8 px, tecla de 56 px e barra de 16 px), nas cores atuais da interface (creme), sem
caixa e sobre a névoa da faixa do tutorial (MistPlate, com os mesmos valores e as mesmas margens;
#395, `test_prompt_look.gd`). A #380 tinha posto o aviso em maiúsculas, numa caixa, com
letra sem contorno e barra de 3 px; no playtest de 12/12 decidiu-se voltar ao tamanho de antes
dela, com a névoa das falas por trás. A névoa passa 56 px para fora do aviso e cresce com o tamanho do
texto, por isso o aviso fica 150 px acima dos pés do homem, e não 120: a 120 px, sobre um fundo
branco, a zona da cabeça escurecia 15 % (28 % com o texto a 140 %); a 150 px escurece menos de
0,5 %. O teste exige que a névoa chegue a metade do seu alcance antes do topo do corpo, em todos os
tamanhos de texto. Medido em capturas do nível com luz, junto a uma fogueira e junto a um cão
(`tests/measures/shoot_grab_prompt.gd`): em duas corridas, a legenda dá 11,1 a 14,0:1 contra a névoa
(12,7 a 14,4:1 com a caixa) e a barra 12,0 a 14,7:1 (10,9 a 13,2:1 com a caixa). Com o homem sozinho numa janela de 1920 × 1080 sem vsync
(`tests/measures/measure_grab_prompt.gd`), o aviso passa de 5 para 7 draw calls, o desenho na CPU
de 0,072 a 0,078 ms para 0,077 a 0,082 ms (0,062 a 0,065 ms sem aviso) e na GPU de 0,049 a 0,061 ms
para 0,053 a 0,062 ms. O texto não escreve o nome da ação: ao lado aparece a tecla do
salto no aparelho usado por último, como na faixa do tutorial (`PromptGlyph`, #284,
`test_grab_prompt_glyph.gd`). O texto desenha-se por cima da rocha (z 10), embora a
personagem fique atrás dela, para se ver sempre (#284, `test_grab_prompt_over_rock.gd`). Junto a uma
borda do ecrã, o aviso desvia-se do homem o suficiente para se ver inteiro, com 16 px de folga (Screen
Margin, no `GrabPrompt`; `test_grab_prompt_in_screen.gd`). Calcula o lugar depois de a câmara se mover
(Process Priority 100), para não tremer com ela. Sem o desvio, saía pelos lados em 8 dos 3229 sítios do
nível 1 em que o homem pode estar de pé, e em 16 dos 1892 do nível 2; com o texto a 140 % e a opção
«Hold to escape» ligada, em 22 e em 49 (contagem com a câmara `Fixed`, a que os dois níveis usam, a
1920 × 1080). Por cima, nunca saía com o homem de pé, mas sairia cerca de 90 px numa queda longa, em que
a câmara põe o homem 30 % acima do centro. Aí o aviso desce e pode tapar-lhe a cabeça: preferiu-se
tapá-la a esconder a tecla que o liberta. O desvio não conta com a barra da alma: a 140 % e com a mesma
opção, a névoa do aviso fica por baixo dela em 43 sítios do nível 1 e em 195 do nível 2. Largar o salto
esvazia a barra como parar de premir: ao fim de 0,25 s, metade da barra por segundo. Com a opção ligada,
os toques deixam de contar; aceitar as duas formas faria da opção um atalho para todos, porque cada
toque somaria também o tempo premido. A opção vem desligada, porque os toques são o agarrão tal como
foi desenhado, e guarda-se com as outras. O agarrão lê-a em cada frame:
ligada ou desligada na pausa a meio de um agarrão, vale assim que o jogo continua, e o texto muda com
ela, como acontece com as opções do tremor e da vibração. Mudar de modo a meio não perde o progresso,
porque os toques e o tempo premido enchem a mesma barra.

### Portões, picos letais e plataformas que desabam

Cinco elementos para qualquer nível, cada um numa cena própria, que se coloca na cena do nível e se
ajusta no Inspector. Por agora são formas provisórias, até chegar a arte, exceto os picos, que já
são silvas.

| Elemento | Cena | Comportamento | Medida |
|---|---|---|---|
| Portão | `scenes/objects/gates/gate.tscn` | barra uma passagem à personagem, aos demónios e à visão destes; desbloqueado, sobe a sua própria altura, por trás da rocha; com Slide Way em Left ou Right, é um alçapão e desliza para esse lado a sua própria largura; pode também ser posto aberto de imediato e trancado outra vez, deslizando de volta ao seu lugar, para uma cena de câmara o mostrar a fechar; desenha-se como uma porta de blocos de pedra num caixilho, com um poste atrás e um pilar à frente (`GateArt`, #284): ao abrir, a arte fica no seu lugar e a porta tomba durante o deslize, enquanto o corpo sobe por trás da rocha, e desaparece quando o portão dá a passagem por livre; ao fechar, volta a erguer-se; num alçapão, a porta aparece deitada, com o topo onde a personagem pisa, e desliza com ele, sem caixilho; o poste de trás desenha-se atrás da personagem e dos cães, como o portão, e a porta e o pilar da frente à frente deles, para a personagem passar entre o poste e o pilar (no jogo, passam para o nó `GateFronts` do próprio nível, depois dos cães e antes da rocha, e seguem a arte por um `RemoteTransform2D`; saem com o portão quando ele é libertado; `test_gate_fronts.gd`); tudo fica atrás da rocha | desliza em 0,8 s (48 passos de física), para abrir e para fechar, e em 1,25 s (75 passos), a duração do som, quando um desbloqueador o abre à vista, com ou sem corte, ou quando uma cena de câmara o mostra: a abrir, a de um desbloqueador; a fechar, a da entrada da fase 2 dos níveis 1 e 2 e a lição depois da primeira morte com um portão aberto; a porta tomba em 10 imagens e volta em 9, repartidas pelo tempo do deslize; tem a largura do portão (96 px com 2 tiles), à mesma escala nos dois eixos, e o que passa do topo fica escondido pela rocha |
| Desbloqueador | `scenes/objects/gates/gate_unlocker.tscn` | ativa-se uma vez, com a ação de interagir (E, ou X no comando) ao pé dele, e abre os portões da lista Gates; enquanto a personagem está perto e ele ainda não foi usado, mostra por cima a tecla e a palavra "Unlock", como a Velvet mostra "Talk", desenhadas por cima da rocha (Z Index 10, como o aviso do agarrão), porque numa sala baixa ficam dentro do teto; o crucifixo já não o abre; quando é usado, a câmara corta para o portão, com o nível parado, e ele abre 0,6 s depois do corte (ver «Cenas de câmara»); se todos os portões da lista já estiverem inteiros no ecrã, abrem logo, sem corte nem paragem, porque o corte não mostraria nada de novo, como nas três portagens do nível 3 (`test_gate_cutscene.gd`); desenha-se como uma estátua de demónio, apagada até ser usada e com uma chama acesa depois (#284), para que usado e por usar se distingam pela forma e pela luz, e não só pela cor; acesa, ilumina a sala à volta como um fogo mais fraco, com a cor dos fogos e metade da energia e do alcance (luz do `LightingRig`, só no modo de luz do nível) | área de uso de 400 × 192 px, 200 px para cada lado, o alcance que tinha o crucifixo; a chama tem 9 imagens de 0,11 s (Flame Frame Time); a estátua, a 0,6 da escala do desenho, tem cerca de 215 px de altura com a chama e 163 px apagada; a tecla fica 19 px acima da cabeça da estátua apagada, a única que a mostra (estava a 99 px e parecia solta da estátua, #352; `test_unlocker_statue_layout.gd`, no máximo 32 px) |
| Anel de proximidade | `scenes/objects/gates/proximity_unlocker.tscn` | ativa-se uma vez, na primeira vez que a personagem entra no círculo, sem crucifixo, e abre os portões da lista Gates | alcance (Reach) de 288 px por omissão |
| Picos letais | `scenes/objects/traps/lethal_spikes.tscn` | um toque mata a personagem de imediato, com qualquer valor de SP, e as silvas puxam-na para dentro (por baixo da tabela). Com Catches ligado (desligado por defeito, ADR 0067), prendem-na em vez disso: corre a 10 % da velocidade, não salta, afunda e perde 150 SP por segundo, e morre se o SP acabar lá dentro (valores no nó `Snag` do `player.tscn`, `test_snag.gd`); os demónios passam por cima sem efeito; desenham-se como silvas, um arbusto e meio por tile, em média (Brambles Per Tile; com um só, a sebe ficava rala), para formarem uma sebe contínua, com a altura e o espelho escolhidos ao acaso a partir da posição da faixa, que fica sempre igual; sem arte (Art), voltam aos dentes; uma faixa no chão nasce entre as pedras da rocha, e uma virada para uma parede ou um teto desenha-se por cima da rocha (Turned Z Index, 2), para as silvas se verem (#284, `test_drawn_over_the_rock.gd`) | a parte que mata tem 24 px de altura, com 4 px de folga em cada ponta, e 34 px a partir de 20 px de cada ponta (#445), para um salto que passe à vista passar mesmo; cada arbusto com 40 px de altura, mais ou menos 10 %, que cobre a parte que mata de ponta a ponta (`test_lethal_spikes_art.gd`) |
| Plataforma que desaba | `scenes/objects/platforms/collapsing_platform.tscn` | usa o mesmo tile das plataformas de sentido único; pousar nela faz com que estale e desapareça; saltar através dela, de baixo, não a ativa; volta ao fim de Come Back Time, com 0 fica desaparecida até o nível recomeçar; desenha-se como uma laje fina, mais fina do que a das plataformas que aguentam (`CollapsingPlatformArt`, #284), que racha enquanto aguenta e se parte quando desaparece; os tiles continuam a piscar por baixo, invisíveis no nível iluminado | desaparece em 0,6 s (36 passos) e volta ao fim de 3 s; racha em 5 imagens repartidas pelos 0,6 s, parte-se em 2 de 0,11 s e esbate-se em 0,2 s; volta inteira em 0,25 s; acima de 4 tiles leva uma laje por cada 4, a segunda espelhada |

A largura e a altura destes elementos definem-se em tiles, no Inspector. A morte imediata é o método
`die()` da personagem, que a imobiliza enquanto o nível recomeça.

Os picos não detetam o corpo da personagem, mas uma caixa de dano só deles, a `BrambleHurtbox`
(#368, ADR 0085). O corpo era um retângulo de 48 × 96 px (47 desde a #443), cujos cantos de baixo ficam vazios no
desenho, e no playtest de 1/12 a personagem morria nas pontas das faixas sem tocar na silva que se
vê. A `BrambleHurtbox` tem a largura do corpo até 60 px acima dos pés e estreita daí para baixo até
28 px nos pés, 14 px para cada lado do meio; a andar, o pé desenhado chega a 11,9 px do meio à
frente e a 16,2 px atrás. Um primeiro corte, a 24 px dos pés, não mudava nada a andar, porque a parte
que mata tem 24 px de altura e o canto do corte tocava o canto dela. Os cães continuam a morder a
caixa do corpo: com o primeiro corte também nas mordidas, os cães, que mordem baixo, falhavam os
cantos cortados (no `test_demon.gd`, um cão ficou 269 frames sem avisar, quando o limite é 240).
Medido nas 46 faixas no chão do nível 1 (`tests/measures/measure_hazard_hitboxes.gd`), com as silvas
paradas, nos dois sentidos: o ar entre o desenho da personagem e a silva que se vê no primeiro toque
(morre sem lhe tocar) e quanto o desenho entra na silva enquanto a forma ainda está fora da parte que
mata (toca-lhe e não morre):

| Situação | Caixa do corpo | `BrambleHurtbox` |
|---|---|---|
| A cair de cima, ar | 0 px | 0 px |
| A andar contra uma ponta, ar | até 7,5 px; 73 % dos casos com ar | até 2 px; 1 % dos casos com ar |
| No ar, junto a uma ponta, ar | até 17,4 px; 41 % dos casos com ar | até 9 px; 6 % dos casos com ar |
| A cair de cima, desenho dentro da silva | até 9,5 px | até 9,5 px |
| A andar contra uma ponta, desenho dentro da silva | até 2 px; 9 % dos casos | até 3,6 px; 87 % dos casos, 90 % até 2,2 px |

No ar, as percentagens vêm de conjuntos diferentes, 4276 posições com a caixa e 3860 com a
`BrambleHurtbox`, porque os sítios do primeiro toque dependem da forma. A cair de cima, o desenho
entra até 9,5 px com as duas formas, porque a parte que mata tem 24 px de altura e cada arbusto 40 px.
A andar contra uma ponta, outros cortes dão, no pior caso, este ar e este desenho dentro da silva:
a 36 px, 4 e 2,2 px; a 48 px, 3 e 3,6 px; a 72 px, 1 e 4,2 px. O de 60 px tem menos ar do que o de
48 px com o mesmo pior caso de desenho dentro da silva, embora mais casos com o desenho dentro
(87 % contra 73 %). Nas 29 faixas das paredes, no ar junto a uma ponta,
o pior caso continua em 18 px. A deteção chega com até um passo de física de atraso: a andar, a
personagem entra até mais 10 px antes de morrer; a cair depressa, até mais 23 px.

No playtest de 18/12 a personagem atravessou silvas sem morrer (#445). Medidas uma a uma, com as silvas
paradas, as 480 faixas dos três níveis tinham todas a mesma causa: um arbusto desenha-se com 36 a 44 px
de altura e só matavam os 24 px de baixo, pelo que o pé entrava nas pontas e ela sobrevivia. Subir a
parte que mata por igual para 34 px faria morrer sem tocar junto às pontas da faixa, onde os arbustos
são redondos. Por isso a parte que mata tem agora duas zonas: a de 24 px (`Shape`) e uma segunda de
34 px (`Tips`, com os valores Tips Height e Tips Inset), que começa 20 px para dentro de cada ponta. O
topo da `BrambleHurtbox` desceu de 96 para 86 px e perdeu os cantos, porque ao lado da cabeça não há
desenho e a personagem morria nas silvas das paredes até 17,6 px antes de lhes tocar. Nos três níveis:

| Situação | Antes | Agora |
|---|---|---|
| A cair de cima, desenho dentro da silva | mediana 6 px, até 11,2 px | mediana 1 px, até 5,1 px |
| A cair de cima, ar | 0 px | até 2,2 px no chão, 1 % dos casos com ar; até 5,3 px nas paredes |
| No ar, junto a uma ponta de uma faixa no chão, ar | até 9,6 px | até 8,4 px |
| No ar, junto a uma ponta de uma faixa na parede, ar | até 17,6 px | até 10,2 px |
| A deslizar na parede contra uma ponta, desenho dentro da silva | até 4,5 px | até 8 px |
| Num teto | ar até 6,6 px, dentro até 10 px | igual |

O `test_bramble_fair_touch.gd` verifica que o canto vazio da caixa do corpo, 2 × 2 px dentro da
parte que mata, não mata; que a base estreita da forma, lida da cena, 2 px dentro mata; que, de pé no
chão, uma parte que mata a 19 px do meio da personagem não mata e a 17 px mata (falha com a caixa e
com o corte a 24 px); que uma queda a meio da faixa mata; que duas áreas da personagem na mesma faixa
contam como uma, para a faixa só a soltar quando sai a última; e que nenhuma faixa dos níveis da
lista do `Main` tem a parte que mata mais alta do que o corte. Verifica ainda (#445) que os pés 32 px
acima da base matam a meio da faixa e não matam junto à ponta redonda, que a 37 px, acima do desenho,
não matam, e que os cantos ao lado da cabeça ficam fora da forma.

Quando as silvas a matam, o jogo congela 0,1 s, a única paragem do jogo, com a personagem desenhada
a branco. Durante o congelamento, o jogo corre a 2 % da velocidade e não a zero: com o tempo parado,
cada script receberia um intervalo de 0 s entre frames, e a câmara e os cães dividem por ele
(`test_bramble_death.gd` verifica que nunca chega a 0). Depois, as silvas puxam-na para dentro em 0,6 s, cada vez mais depressa. Num chão de
silvas, afunda-se cortada à altura do chão, como quando os cães a agarram, e o que desce fica atrás
da rocha: ainda se vê quase inteira 0,2 s depois do congelamento e desaparece aos 0,5 s, quando o
ecrã já escurece. Numa parede ou num teto, é puxada 10 px para dentro da sebe. A curva acelera para
que o corpo se veja até ao escuro: com o puxão mais forte no início, desaparecia em 0,3 s e ficava
meio segundo de silvas vazias. As silvas a menos de três tiles agitam-se com força desde o primeiro
instante, 16 px no topo, e a agitação cai para cerca de um terço em 0,45 s; ao mesmo tempo,
inclinam-se para o sítio da morte. Fora da morte, cada arbusto balança devagar, com fase própria
(2 px, uma oscilação em 2,5 a 4 s), e estremece quando a personagem avança para ele a menos de um
tile. Os desenhos mudam 20 vezes por segundo, como os outros efeitos. Os valores estão em
`scenes/characters/player/bramble_death_stats.tres` (a morte) e em
`scenes/objects/traps/bramble_motion_stats.tres` (o movimento das silvas). O movimento de todas as
silvas do nível 1 (72 faixas, 465 arbustos) custa 71,9 µs em cada frame dos efeitos, cerca de 24 µs
por frame a 60 fps; o tempo de frame com as silvas paradas e a mexer fica dentro do ruído (4,1 a
4,3 ms, `tests/measures/measure_brambles.gd`). Ficam no código, desligadas por omissão, duas versões
experimentadas e recusadas: a personagem cortada pelos espinhos (Cut Apart) e ramos que a enrolam
(Vines). Testes: `test_bramble_motion.gd`, `test_bramble_death.gd`, `test_bramble_pull.gd` e
`test_bramble_cut.gd`.

O cão
grande (`scenes/characters/demon/big_demon.tscn`), na fase 2 do nível 1, é o demónio normal 1,25 vezes maior: o corpo
(140 × 70 px), a caixa de ataque, a arte e as verificações aos pés. No ecrã, distingue-se do cão
normal pelo tamanho e pela arte, num tom verde pálido próprio (Self Modulate do `Sprite`, 0,8; 1;
0,85), para que a diferença se leia de relance e não dependa só do tamanho; os avisos de ataque
clareiam-na na mesma proporção que no cão normal. O tom tem 95 % do brilho do cão normal e fica longe
do amarelo dos avisos, para que o cão grande parado não pareça um cão a avisar. Antes, a arte estava
escurecida a 60 % do brilho, e na gruta, onde o mais escuro se desenha mais longe, o cão grande
parecia estar atrás dos outros, entalado entre eles (#271). Tem valores próprios (`scenes/characters/demon/big_demon_stats.tres`), iguais aos do cão normal
exceto no dano: 30 SP no salto e 15 SP na mordida, contra 20 e 10, ou seja, metade a mais. Com os
25 e 12,5 SP de antes, a diferença não se notava a jogar (#352). Com 100 SP e sem tempo para
regenerar, e sabendo que o demónio agarra em vez de morder com 25 SP ou menos: depois de três saltos
do cão grande sobram 10 SP (25 com os valores antigos, 40 com o cão normal), e o quarto já agarra
(o quinto no cão normal); só com mordidas, agarra à sexta (à sétima com os valores antigos, à nona
no cão normal). O `test_big_dog.gd` falha se os valores dos dois cães diferirem em algo além do
dano, para que nenhuma afinação do cão normal fique por passar para o grande. Falha também se a arte
do cão grande, parado, a avisar ou atordoado, perder o tom próprio (saturação abaixo de 0,15), se o
tom ficar a menos de 60° do matiz de um aviso ou se descer abaixo de 90 % do brilho do cão normal.
O maior cão
(`scenes/characters/demon/biggest_demon.tscn`), no fim da fase 3 do nível 1, é o demónio normal 1,5
vezes maior (corpo de 168 × 84 px, caixa de ataque, arte e verificações aos pés), um pouco maior do
que o cão grande, com um anel de proximidade de 736 px de alcance à volta do meio do corpo: chegar
perto dele abre os portões da sua lista Opens. É o cão que persegue a personagem até ao fim (#271):
depois de a notar no ecrã, nunca desiste dela (Never Gives Up), esteja ela escondida, fora do ecrã ou
longe; só o ataque depende de a ver. Não vai direito a ela: segue-lhe o rasto (Follows Trail), como
um cão pelo cheiro. A classe pura `DemonTrail` guarda um passo cada vez que a personagem aterra num
chão a outra altura, com o sítio onde ela deixou o chão anterior e o sítio onde aterrou, até 32
passos. O cão percorre-os pela ordem: sobe com um salto calculado para aterrar onde ela aterrou, que
o motor de física simula contra o nível antes de o cão saltar, e desce onde ela desceu. Na descida, a
simulação ignora a personagem, para que o corpo dela no caminho não anule a descida (o cão é empurrado
para o lado dela). Na subida conta com ela: um salto que toque nela falha. Se ela estiver parada onde
o cão aterraria, ele aponta para o lado dela, do seu próprio lado, e só salta se houver chão debaixo
do meio do corpo nesse sítio. Numa plataforma larga, sobe e aterra ao lado dela. Numa plataforma mais
estreita do que os dois, venha o cão de baixo ou de lado, não sobe e ladra-lhe de baixo até ela sair
dali. Numa plataforma de sentido único, acaba por passar por baixo dela para o outro lado e sobe por
aí. Num chão largo, com ela parada perto da beira do lado do cão, o teste
de espaço para o salto ignora o corpo dela desde a #352; antes, contava como obstáculo e deixava o
cão a ladrar por baixo (no caminho de fuga, ficava até 14 s parado ao pé do degrau de 192 px,
medido a 4/12/2026 com sondas que não ficaram no repositório). Quem decide se ela está no caminho é
a simulação do arco, como no salto do rasto: se o arco tocar nela, o cão não salta, porque o salto
lhe bateria nas pernas e o faria cair. Nesse caso, o cão maior investe contra ela com o seu salto de
ataque, e os cães sem esse ataque ladram-lhe de baixo. No ar, a investida mantém a velocidade
horizontal com que saltou, como o salto com que o cão sobe um degrau: antes, ao roçar a parede do
degrau, perdia essa velocidade e caía ao pé dele, e com ela a 40, 60 e 90 px da beira só a apanhava,
em 10 s, em 1 ou 2 de 5 sementes do sorteio. Medido num degrau de 192 px, de 10 em 10 px, com 5
sementes, a 4/12/2026, com uma sonda que não ficou no repositório (os casos de 0, 20, 40, 60 e 90 px
estão no `test_dog_trail.gd`): com 90 px ou menos entre o lado dela e a beira, o cão maior investe
sem saltar antes, e a primeira investida apanha-a entre 1,2 e 4,6 s depois de ela parar; com 100 a
120 px, sobe com um salto em 4 das 5 sementes e investe na outra, e apanha-a em menos de 2,1 s. Nem
a beira nem a plataforma estreita são, por isso, refúgios do cão maior: a investida apanha-a também
numa plataforma de 144 px de largura a 192 px de altura (5 sementes, no mesmo teste), e ela só está
a salvo dele acima da altura do salto. Dos cães sem esse ataque, as duas continuam a ser refúgios.
As costas de um cão não contam como chão do rasto. Se o cão cair ou for atirado para um chão por onde já passou, retoma o
rasto a partir daí. Enquanto a vê ao seu alcance, persegue-a como os outros cães e esquece o rasto.
Um passo que não consegue dar (mais alto do que o salto, um fosso largo demais para o saltar, ou uma
descida sem chão onde aterrar) faz-lhe largar o rasto durante o Trail Retry Time (1,5 s): persegue-a
como os outros cães, e ladra quando ela está fora do seu alcance, e depois tenta outra vez. Se ela
aterrar noutro chão antes disso, o cão tenta logo, sem esperar o resto do tempo. A caminho
de um salto, nunca sai do seu chão para um fosso mais largo do que o corpo. O salto dele vai até à
altura do salto dela (Jump Height de 240 px;
medido: sobe um degrau de 224 px e não um de 280 px, e sobe para uma plataforma de sentido único de
144 px, mais estreita do que o corpo), e o Max Drop de 1536 px cobre a descida mais funda do caminho
de fuga, a chaminé atrás do portão 3 (1488 px), com um tile de folga (medido: desce 700 px de uma
beira em campo aberto). Com Drops Down Shafts, uma descida que bate numa parede escorrega por ela
abaixo, como o corpo faz, e o cão desce poços mais estreitos do que o seu salto (medido: um poço de
192 px de largura e 1488 px de fundo); só o maior cão o tem. O rasto tem três limites conhecidos:
um salto da personagem por cima de um buraco mais largo do que o cão, sem mudar de altura, não fica
no rasto; um salto dela de parede em parede não se repete; e dois chãos à mesma altura contam como
um só. Custo medido (`tests/measures/measure_dog_trail.gd`, três execuções alternadas de 300
frames): o frame inteiro leva em média 213 a 214 µs com o rasto ligado e 200 a 215 µs sem ele, uma
diferença dentro do ruído da medição. A fuga pensada é esse caminho: a
personagem encontra-o no salão do fundo, volta para oeste, sobe a coluna até ao portão 3, que o anel
dele abriu, segue o corredor e cai pela chaminé no salão, com ele atrás. A saída fica fechada pelo
portão 4, na passagem por baixo do pilar entre o posto do cão e o F, até a personagem usar o mecanismo
a meio do corredor, entre o poço e a chaminé; saltar por cima do cão no salão não leva a lado nenhum.
Para que ele a possa seguir, o fundo oeste do salão sobe em quatro degraus de 192, 192, 144 e 96 px
(antes, dois de 384 e 240 px), as plataformas da coluna deixaram de cair e a chaminé passou de 3 para
4 tiles de largura (192 px, para um corpo de 168 px). O `test_level1_escape_loop.gd` verifica estas
medidas na cena; o `test_dog_trail.gd` verifica que o cão faz o caminho todo atrás dela, no nível 1,
até voltar ao salão pela chaminé; o `test_dog_shafts.gd`, que desce o degrau, o poço e a chaminé do
corredor; e o `test_level1_exit_gate.gd`, que não há outra passagem para o F. Antes era oito vezes
maior (896 × 448 px) e tapava o salão. Os
valores dos cães medem a distância à personagem a partir do meio do
corpo, o que num corpo maior deixa os ataques curtos: a 1,5 vezes, encosta-se a ela a 108 px, e a
mordida do cão normal só chega a 100. Tem por isso valores próprios
(`scenes/characters/demon/biggest_demon_stats.tres`), os do cão normal com cada distância à
personagem medida a partir da cara, 28 px mais longe do meio, arredondados à dezena: vê-a até 1130 px, perde-a a 1630 px,
morde a 130 px, salta a 390 px e recua para 160 px; a variação da matilha (Pack Variation) desce para
0,08, para que o recuo varie os mesmos 13 px que no cão normal. A área da mordida nas costas tem as
medidas dele (168 × 72 px). O `test_biggest_dog.gd` falha se os valores dele diferirem dos do cão
normal em algo além destas distâncias, da perseguição sem fim, do salto, da descida e do que faz fora
de alcance (pausas mais curtas do que as do cão normal e um afastamento que o deixa sempre ao lado
dela e ao alcance do seu salto), ou se estas
distâncias deixarem de ser as do cão medidas a partir da cara, a visão incluída; falha também se não
notar, morder ou perseguir a personagem como descrito, se as costas dele não morderem, se a atacar
escondida atrás de uma parede ou se, com ela numa plataforma 96 px acima sem degrau por onde subir,
não a apanhar com uma só investida, lançada a 160 px dela ou mais, sem nunca ficar parado mais de
meio segundo (com 7 sementes do sorteio).

Desde a #284, a pedido do grupo depois do playtest, em que se lia como fraco, o cão maior é a ameaça
final da perseguição, de que a personagem só pode fugir:

- As mordidas dele matam de um golpe, com qualquer valor de SP (Kills, no ataque). É a única
  exceção à regra de que um demónio agarra em vez de matar (ADR 0021). Avisa 0,35 s antes, em vez
  de 0,1 s, para que o golpe se possa ler.
- Persegue a 550 px/s em vez de 510. Com a variação da matilha fica entre 506 e 594 px/s, sempre
  abaixo dos 600 px/s da personagem, para que a fuga continue possível.
- O crucifixo não o afeta (Ignores Crucifix): o Repellable dele não fica em nenhuma camada, e por
  isso o crucifixo nem o empurra nem conta um toque nele.
- Com a personagem noutra plataforma, até à altura do salto dele (240 px) e a menos de 390 px, salta
  para ela (Leaps To Other Floors, no ataque de salto), num arco do seu salto que passa pelos pés
  dela. Mira onde ela está quando começa o aviso, e quem sair dali escapa: nos testes, a
  personagem parada que começa a correr quando o aviso começa, ou que dá 220 px pela plataforma,
  já não está onde ele aterra. Se nenhum arco chegar a ela quando o aviso começa, o aviso acaba
  sem ataque. Prefere o arco mais baixo que não passe da velocidade de perseguição, depois o mais
  alto; só se nenhum chegar vai mais depressa, até à velocidade do seu salto em frente. Antes
  ficava a ladrar por baixo dela (o refúgio da #271).
- A mordida nas costas continua a não matar, para que saltar-lhe por cima continue a ser um caminho
  (ADR 0073).

O `test_biggest_dog_threat.gd` joga estes casos: a mordida mata (a de um cão normal não), o
crucifixo não lhe chega, salta para a personagem numa plataforma 192 px acima, e falha quem saiu
durante o aviso.

### Vento: respiradouros

O nível 2 (gula) traz o vento. A fonte é um respiradouro em forma de pequeno vulcão
(`scenes/objects/wind/wind_vent.tscn`) que só deita ar. Sopra para onde aponta a sua boca, por isso
basta rodá-lo no editor para mudar a direção.

- **No ar**, o sopro leva a personagem à velocidade do vento. A direção contrária equilibra-o:
  contra um vento tão rápido como a corrida (600 px/s), cai a direito. No comando, o analógico
  doseia a força com que se inclina contra o vento. Fora do vento, a corrida mantém uma só
  velocidade (ADR 0003).
- **No chão**, o atrito segura 450 px/s do vento. Só o que passa disso a empurra, parada ou a
  correr: um vento de 450 px/s não a mexe, um de 900 empurra-a a 450 px/s. Uma corrida contra o
  vento perde ainda velocidade: um vento de 600 px/s deixa 52 % (nunca menos de 35 %), menos o
  empurrão. Ao saltar, deixa de ter o atrito do chão, e o mesmo vento passa a levá-la por inteiro.
- **Para cima**, o sopro luta contra o peso do corpo (400 px/s), com ou sem salto. Um vento mais
  forte do que o peso levanta-a, também do chão, à velocidade que lhe sobra: 900 px/s fazem-na
  subir a 500. Um vento mais fraco só abranda a queda: 300 px/s deixam-na cair a 100. Nunca trava
  um salto mais rápido do que ele.
- **A força depende da largura.** Um respiradouro largo dá uma coluna larga e fraca, e um estreito
  uma coluna fina e forte: com 128 px de largura sopra a 600 px/s, com 64 px a 1200 e com 256 px a
  300, entre 150 e 1500 px/s.
- **O alcance não tem fim** (até 8000 px), mas a coluna divide-se em faixas de cerca de 16 px, e
  cada uma para na primeira parede, plataforma ou demónio. Uma plataforma mais estreita do que a
  coluna só tapa a parte de trás dela, e o vento passa pelos lados. Uma personagem só em parte na
  coluna recebe só parte do sopro.
- **O sopro é intermitente:** 2,5 s parado, 1 s de aviso e 2 s de sopro, que sobe e desce em
  0,25 s. O aviso é de ambiente. Poeira e cinza são sugadas ao longo de toda a coluna, cada vez mais
  depressa, e por isso veem-se em qualquer ponto dela, mesmo com o vulcão fora do ecrã. À volta da
  boca, pedras saltitam e o cone treme. O início no ciclo (Start Offset) desfasa respiradouros
  vizinhos, e Random Rest torna as pausas irregulares.

Um respiradouro só trabalha quando faz falta (#484). Mede uma faixa quando a personagem está nela ou
quando a coluna se pode ver, no máximo uma vez por passo, e fora do ecrã não mexe nem desenha
partículas. Antes, os 31 do nível 2 faziam as duas coisas em todos os passos, em qualquer sítio do mapa.

A personagem não sabe que os respiradouros existem. Aceita ventos (`set_wind`), guardados pelo nome
de quem os colocou e somados, como os modificadores de movimento do crucifixo. Os valores afinam-se
no grupo Wind das Stats da personagem e no Inspector de cada respiradouro. O `test_wind.gd` verifica
o comportamento da personagem e o `test_wind_vent.gd` o do respiradouro. A sala de testes tem quatro,
para comparar as larguras:

| Respiradouro | Largura | Força | Onde e para onde |
|---|---|---|---|
| SideVent | 192 px | 400 px/s (o chão segura) | na coluna da chaminé, para a direita |
| UpVent | 160 px | 480 px/s (sobe a 80) | no chão, para cima, meio tapado pela plataforma de sentido único |
| NarrowUpVent | 64 px | 1200 px/s (sobe a 800) | no chão em x = 2000, para cima |
| NarrowSideVent | 64 px | 1200 px/s (empurra a 750 no chão) | no primeiro degrau, para a esquerda, rente ao chão |

### Linha de vista

Os cães (o demónio normal, o grande e o maior) e os picos letais só se veem quando a personagem os
vê. A Asmodeu e a Velvet veem-se sempre. A partir dos olhos da personagem, a 84 px dos pés, o jogo
verifica se algum corpo na camada world (o chão, as paredes e o que mais lá estiver) se interpõe
entre ela e três filas de pontos de cada um destes elementos, do topo à base; nos picos, a fila de
cima fica à altura dos dentes desenhados. Se a personagem vir pelo menos metade dos pontos, o
elemento desenha-se por inteiro; se vir menos, desenha-se em parte, na proporção dessa metade (um
ponto visto em seis dá um terço da opacidade), para que uma aresta de rocha o esbata em vez de o
cortar. Os picos vistos em parte desenham-se por inteiro, porque ficam na memória. O que está a
menos de 96 px dos olhos vê-se através de tudo. As plataformas de sentido único não tapam a vista,
tal como na visão dos cães, nem o corpo de uma personagem que esteja na camada world, como o da
Velvet. A personagem não vê para lá do ecrã, com 192 px de margem. As plataformas, as paredes e o
fundo veem-se sempre.

| Elemento | Aparece | Desaparece |
|---|---|---|
| Cão | quando a personagem o vê, ou quando ele vê a personagem | 0,3 s depois de deixar de ser visto, ao longo de 0,4 s |
| Picos letais | da primeira vez que a personagem os vê | só quando o nível recomeça |

Um cão que vê a personagem está sempre visível, e fica desenhado por inteiro no instante em que
começa o aviso de um ataque, pelo que nenhum ataca sem ser visto. Aparecer demora 0,15 s, e um
elemento na borda da vista mantém-se desenhado durante 0,3 s, para que nada pisque mais de três
vezes por segundo (critério 2.3.1 da WCAG 2.2); o Inspector não deixa baixar este tempo de 0,3 s. Os
sons dos cães continuam a ouvir-se fora da vista. Quando a personagem morre, o nível recomeça e os
picos voltam a ficar escondidos até serem vistos, de acordo com a regra de que a morte repõe a fase
tal como estava na última gravação. A opção de acessibilidade Show hidden dangers, desligada por
omissão, mostra tudo. Os valores estão no nó `SightReveal` de `demon.tscn` e de `lethal_spikes.tscn`
(Fade In Time, Fade Out Time, Linger Time e Spot Rise) e no nó `Eyes` da personagem (Screen
Margin), e afinam-se no Inspector, também durante o jogo, no separador Remote.

## Medidas para o desenho de níveis

| Medida | Valor | Em dimensões da personagem |
|---|---|---|
| Altura do salto completo (altura máxima dos pés) | 240 px | 2,5 alturas |
| Altura do salto com o botão premido durante 0,1 s | 139 px | 1,4 alturas |
| Altura do salto mínimo, com o botão largado logo | 86 px | menos de 1 altura |
| Vão mais largo que um salto em corrida atravessa, de borda a borda | 488 a 497 px | 10 larguras |
| Vão mais largo, com o salto dado no último instante da tolerância de borda | 538 a 547 px | 11 larguras |
| Altura máxima, acima da borda, do salto dado no último instante da tolerância de borda | 212,5 px | 2,2 alturas |
| Tempo no ar num salto completo | 0,72 s | |
| Distância de travagem no chão | 40 px | 0,8 larguras |
| Distância de travagem no ar | 59 px | 1,2 larguras |
| Queda até à velocidade máxima | 166 px | 1,7 alturas |
| Altura máxima de um salto completo junto a uma parede seguido de um salto da parede | 477 px | 5 alturas |
| Distância à parede no ponto mais alto desse salto, com a direção para fora | 270 px | 5,6 larguras |
| Distância de um salto da parede, com a direção para fora, até voltar à altura de partida | 440 px | 9,2 larguras |
| Chaminé mais larga que se sobe premindo apenas a tecla de saltar ao tocar na parede | 211 px | 4,4 larguras |
| Chaminé mais larga que se sobe premindo a tecla 0,1 s depois de tocar na parede | 200 px | 4,2 larguras |
| Chaminé mais larga que se sobe com a melhor combinação de teclas | 478 px | 10 larguras |
| Subida por salto numa chaminé de 120 px, premindo apenas a tecla de saltar | 87 px | quase 1 altura |
| Descida por salto numa parede isolada, com a melhor combinação de teclas | 234 px | 2,4 alturas |
| Tempo de deslize por cada altura do corpo | 0,28 s | |
| Subida máxima da ajuda nos degraus | 16 px | um sexto de altura |

- Os vãos máximos variam alguns píxeis com o ponto de onde a corrida começa, porque a física avança
  em passos de 1/60 s; foram medidos a partir de 10 pontos de partida, e a tabela dá o menor e o
  maior valor. Já contam com a ajuda nos degraus, que apanha os saltos que chegam à borda oposta um
  pouco abaixo do topo.
- Longe de paredes, uma plataforma a 240 px só é alcançável com um salto completo. A ajuda nos
  degraus estende esse alcance em até 16 px, se o salto acabar contra a parede da plataforma. Os
  níveis devem deixar margem.
- A personagem ainda consegue saltar com parte do corpo fora da plataforma, e os vãos medidos já
  contam com isso.
- A tolerância de borda é uma margem para o jogador, e não alcance para o nível. Um vão que deva ser
  sempre transponível não deve passar de 440 px: o menor vão máximo medido (488 px) menos uma
  largura do corpo, para que o salto ainda passe se for dado até uma largura antes da borda. Um vão
  que deva ser intransponível deve medir pelo menos 595 px: o maior vão medido com a tolerância
  (547 px) mais uma largura do corpo.
- Se uma opção de acessibilidade vier a alargar a tolerância de borda, o limite dos vãos
  intransponíveis terá de subir, e o vão volta a ser medido com o novo tempo.
- As medidas das paredes não dependem do ponto de partida, porque cada salto da parede define as
  duas velocidades da personagem.
- Uma parede que a personagem consiga tocar durante um salto aumenta a altura alcançável. Uma
  plataforma que deva ser sempre alcançável com a ajuda de uma parede não deve ficar a mais de
  381 px acima do ponto de partida: a altura medida (477 px) menos uma altura do corpo. Uma
  plataforma que deva ser inalcançável, havendo uma parede ao alcance de um salto, deve ficar a pelo
  menos 573 px: a altura medida mais uma altura do corpo.
- A altura medida junto a uma parede supõe que o jogador larga a tecla de saltar durante um só passo
  de física (1/60 s) antes de a premir para o salto da parede. Nesse passo, a personagem ainda sobe
  sem o botão premido e fica sujeita à gravidade do salto curto, razão pela qual a altura não chega
  ao dobro de um salto completo (480 px). Largar a tecla durante mais passos baixa a altura máxima.
  Com o salto da parede dado até 0,1 s fora do melhor momento, e a tecla largada durante um só
  passo, a personagem chega aos 461 px. Os dois valores medidos ficam entre os dois limites
  anteriores (381 e 573 px).
- Uma chaminé que deva ser sempre subida não deve passar de 163 px de largura: a maior largura
  medida premindo apenas a tecla de saltar (211 px) menos uma largura do corpo. Premir a tecla
  0,1 s depois de tocar na parede reduz essa largura para 200 px, valor que a margem cobre. Uma
  chaminé que não deva ser subida deve medir pelo menos 526 px: a maior largura medida com a melhor
  combinação de teclas (478 px) mais uma largura do corpo. Entre 163 e 526 px, a subida depende da
  perícia do jogador, pelo que estas larguras devem ficar fora do caminho obrigatório, reservadas a
  desafios opcionais.
- Uma parede isolada não se sobe por saltos da parede, qualquer que seja a sua altura: cada
  salto devolve a personagem à parede 234 px mais abaixo. O topo dessa parede alcança-se como o de
  uma plataforma, com um salto normal; uma parede de 200 px, por exemplo, sobe-se assim.
- Os valores podem ainda ser afinados nos níveis. Após cada afinação, as medidas voltam a ser
  obtidas com o `measure_movement.gd` (ver "Testes e medidas").
- Os níveis podem vir a ser construídos com tiles ou com cenário pintado. Quando o tamanho do tile
  for definido, estas medidas serão convertidas em tiles.

## Câmara

A câmara segue a personagem com técnicas descritas por Keren (2015), escolhidas para as situações
deste jogo: a corrida, as chaminés, as subidas e as quedas. As medidas foram obtidas nos testes, a
60 passos de física por segundo, num ecrã de 1920×1080.

Para comparar em playtest, a câmara tem também uma forma de zoom fixo, que se escolhe com a tecla F10
nos builds de depuração (ver "Câmara" em "Para quem programa"). Depois do playtest de 22/11, em que
alguns jogadores tiveram dores de cabeça e enjoo com a câmara das zonas, o nível 1 começa com a de
zoom fixo (`Fixed`, Start Framing do `GameCamera` do nível; #284), mais suave do que no #282: zona
morta de 96 px para cada lado em vez de 28, mola a 6 /s em vez de 8, antecipação de 3 % da largura
em vez de 5 %, trocada mais devagar (1,5 /s em vez de 3), o homem 12 % abaixo do centro em vez de
25 % e, numa queda, 30 % acima do centro em vez de 15 %, para se ver mais do que está por baixo
(valores no `fixed_framing_stats.tres`). Com a zona morta maior do que a antecipação (3 % da largura
são 41 px do mundo), a correr o homem fica 55 px do mundo à frente do centro do ecrã, cerca de 77 px
no ecrã: vê-se um pouco mais do caminho que fica para trás, de onde vêm os cães, do que do que está
à frente. É uma troca escolhida para o ecrã se mexer menos; para o ecrã antecipar de facto, o Look
Ahead teria de subir para perto de 0,1, com mais movimento. Ficaram as regras do #282, que o `test_fixed_framing.gd`
verifica: um salto completo não mexe o ecrã, e um segundo de queda mostra pelo menos mais 200 px
por baixo dos pés (com Fall Delay a 0,25 s a descida de um salto contava como queda, e com Max
Speed a 1200 px/s a câmara não acompanhava a queda, por isso ficaram em 0,35 s e 2000 px/s). A
tabela seguinte descreve a forma com as zonas.

| Técnica | Comportamento | Medida |
|---|---|---|
| Janela | a câmara só se desloca quando a personagem sai de um retângulo à volta do ponto que segue: 64 px para cada lado, 250 px acima e 80 px abaixo | um salto completo (240 px) e o balanço numa chaminé de 120 px (72 px) não movem a câmara |
| Suavização | em cada passo, a câmara percorre uma fração da distância que falta, independente da frequência de imagem | 95 % da distância em 1,0 s |
| Antecipação | a câmara mostra 300 px a mais do lado para onde a personagem corre e só troca de lado depois de a personagem recuar 180 px a partir do ponto mais afastado | em corrida, 1,67 s de percurso visível à frente; a troca de lado conclui-se em cerca de 1,2 s, sem ultrapassar a posição final |
| Reenquadramento | ao pousar num chão mais alto, a câmara centra-se nesse chão | numa escada de degraus de 200 px, a câmara sobe um degrau de cada vez |
| Olhar para baixo | numa queda superior a um salto completo, a câmara mostra 400 px a mais abaixo da personagem | à velocidade máxima de queda, 405 px visíveis abaixo dos pés, ou 0,29 s de queda |
| Zonas | enquanto a personagem está numa zona de câmara, o ecrã não mostra nada acima nem abaixo dela e, com o limite horizontal ligado, nada para os lados | a correr para uma borda de uma zona com o limite horizontal ligado ou a cair para o fundo de uma zona, o ecrã para na borda; junto a uma parede, depois de uma inversão de sentido, o ecrã só se desloca quando a personagem se afasta o suficiente para precisar da antecipação (a partir de 200 px da parede, 1,1 s depois da inversão) |
| Passagem entre zonas | ao mudar de zona, a câmara desloca-se como uma mola criticamente amortecida: parte da velocidade que já tinha e, a partir do repouso, começa devagar, acelera e para sem ultrapassar o destino, no máximo a 2000 px/s | uma passagem lateral de 300 px fica 95 % concluída em 1,2 s, e uma vertical em cerca de 0,45 s, porque a Margem das bordas a apressa; numa passagem de 1920 px, o primeiro passo é de 4 px, e não de 33 px, a velocidade máxima, como acontecia antes da mola |
| Margem inferior | a margem inferior de uma zona (Bottom Margin) deixa o ecrã mostrar mais abaixo dela, sem alterar o espaço que a zona ocupa | com 96 px, o fundo do ecrã fica 96 px abaixo do fundo da zona |
| Zoom ao parar | parada no chão, sem pedir corrida, durante 1,5 s, a câmara fixa-se na personagem (a antecipação volta a zero) e aproxima-se para um zoom de 1,25; ao voltar a andar, regressa ao zoom normal e à antecipação, sempre como uma mola | 1 s depois de parar, zoom 1,000 e antecipação de 298 px; depois de assentar, zoom 1,246 e antecipação de 0 px; a andar de novo, zoom 1,005 e antecipação de 297 px |
| Zoom por zona | cada zona pode ter o seu zoom (Zoom, no Inspector da zona), para um túnel ou um corredor encher mais o ecrã; a câmara passa para ele como uma mola, e a antecipação encolhe na mesma proporção, para a personagem ficar à mesma distância da borda do ecrã | numa zona com zoom 1,4, o zoom chega a 1,3965 com passos de 0,0042, no máximo, por frame, e a antecipação passa de 300 px para 214 px; parada nessa zona, o zoom fica em 1,744 (1,4 × 1,25 = 1,75) |
| Zoom à altura da zona | com a opção Fit Height ligada, numa zona mais baixa do que o ecrã, a câmara aproxima-se até a zona, a sua margem inferior e uma folga de 96 px por cima (a altura da personagem, para a cabeça não sair do ecrã num salto) encherem a altura do ecrã, no máximo até ao zoom 2 | numa zona de 400 px de altura com margem de 96 px, o zoom fica em 1,824 e o ecrã mostra exatamente da folga acima da zona até ao fim da margem; numa zona de 200 px, o zoom para em 2,0, com o fundo do ecrã no mesmo sítio |
| Zoom automático | com a opção Auto Zoom ligada (por omissão) e a câmara a conhecer os tiles do nível (Level Tiles, ou, se ficar vazio, a primeira camada de tiles com colisão do nível), numa zona com outra passagem por cima, separada por rocha, a câmara aproxima-se só o necessário para essa passagem deixar de se ver; uma abertura para fora da zona, como um poço que sobe do corredor, continua visível; no máximo até ao zoom 2; o zoom da própria zona funciona como mínimo | num corredor com outra passagem por cima, atrás de quatro filas de rocha, o zoom fica em 1,607 e o topo do ecrã coincide com o fundo da passagem; com o ar a subir diretamente do corredor, o zoom fica em 1 |
| Âncora horizontal | com o limite horizontal ligado, numa zona mais estreita do que o ecrã, a âncora horizontal (Horizontal Anchor) escolhe onde fica o ecrã: com 1, a borda direita do ecrã coincide com a borda direita da zona e o excesso aparece à esquerda; com 0, o contrário; com 0,5 (por omissão), divide-se pelos dois lados | numa zona de 600 px de largura, com a âncora a 1, a borda direita do ecrã fica exatamente na borda direita da zona; com 0, a borda esquerda na borda esquerda |
| Margem das bordas | se o corpo da personagem chegar a menos de 10 % do tamanho do ecrã de uma borda (108 px em cima e em baixo, 192 px dos lados), a câmara acompanha-o de imediato, sem esperar pela suavização, dentro dos limites da zona; durante a passagem entre zonas vale só na vertical, para a passagem lateral continuar suave | numa subida súbita de 600 px, logo no passo seguinte a cabeça está a 108,0 px do topo do ecrã |
| Corpo sempre no ecrã | na vertical, a câmara desloca-se sempre o necessário para o corpo inteiro da personagem ficar no ecrã, mesmo que isso passe o limite de uma zona: uma câmara atrasada numa subida rápida, ou uma zona com o topo baixo demais, nunca cortam a cabeça. Na horizontal, o mesmo acontece enquanto a câmara muda de zona, se a personagem estava no ecrã e se deslocou, mas não ao entrar num miradouro, cuja Vista pode ficar ao lado da personagem; uma personagem que avança mais de 200 px num só passo foi colocada, não se deslocou, e a câmara continua a chegar até ela de forma suave. Dentro de uma zona, o lado da zona pode cortar até metade do corpo, antes de a personagem passar para a zona seguinte | com os pés 20 px abaixo do topo de uma zona ancorada em cima, a cabeça fica 76 px acima da zona, e o topo do ecrã sobe exatamente até ela; a correr a 720 px/s para um poço com zoom 2 e a parar a 120 px do lado oposto, o corpo chegava a ficar 205 px fora do ecrã e passou a ficar sempre dentro |
| Limite horizontal | com a opção Limit Horizontally desligada (por omissão), a zona limita o ecrã só em cima e em baixo, e na horizontal a câmara segue a personagem como fora das zonas; ligada, limita-o dos quatro lados, para uma sala em que a câmara deve ficar parada | numa zona de 1200 px de largura, com a personagem a 1100 px da borda esquerda, a câmara fica no centro da zona (x 600) com a opção ligada e acompanha a personagem (x 1036) com a opção desligada, com o mesmo enquadramento vertical |
| Âncora vertical | numa zona mais baixa do que o ecrã, a âncora da zona escolhe onde fica o ecrã: em baixo (1), o fundo do ecrã coincide com o fundo da zona; em cima (0), o topo do ecrã coincide com o topo da zona; ao centro (0,5, o valor por omissão), o excesso divide-se pelos dois lados | numa zona de 400 px de altura, o ecrã mostra 680 px acima da zona com a âncora em baixo e 340 px de cada lado com a âncora ao centro; numa zona mais alta do que o ecrã, a âncora não altera a posição da câmara |
| Cenas de câmara | uma cena de câmara (`CameraCutscene`) mostra, por ordem, os enquadramentos (`CameraShot`) que tem como filhos, cada um com uma Vista (um `ReferenceRect` filho), e volta depois à personagem; por omissão (Cuts To The Shots), fá-lo com cortes: a câmara fica 0,2 s parada na personagem (Lean Time), corta para a Vista com o zoom a 0,9 do que tinha sobre a personagem, ou menos se a Vista não couber (Cut Zoom), aproxima-se 1,3 vezes em 3 s, a começar e a acabar devagar (Close In e Close In Time), e corta de volta para onde a câmara da personagem pára, com o zoom e a descida de quem está à beira de um buraco já feitos e sem tremor, também quando é saltada; com um enquadramento, são 3,2 s; com Lean Distance acima de 0 (0 por omissão), a câmara arranca antes do corte para o lado do enquadramento, a acelerar, essa distância em Lean Time; começa quando a personagem entra pela primeira vez na sua zona de câmara (Trigger Zone), quando outro elemento a pede, como um desbloqueador, ou quando acaba uma conversa com a deixa escolhida (Talk Cue), como a oferta da Asmodeu; o mundo continua a correr, mas a personagem fica parada, sem crucifixo e sem receber golpes; o que a câmara vai mostrar acorda antes de ela lá chegar (ver "Atividade fora do ecrã"); com Cuts To The Shots desligado, a câmara viaja até cada enquadramento e de volta, com um tempo de viagem e um tempo de paragem em cada um, com aceleração e travagem suaves, e muda o zoom em proporção constante; nesse modo, um enquadramento com Keep Zoom mantém o zoom que a câmara tinha e só a centra na Vista; entre dois sítios que não cabem no mesmo ecrã, pode afastar-se a meio caminho até os dois caberem (Zoom Out To Travel); com Motion Blur, a imagem arrasta-se na direção da deslocação, tanto mais quanto mais depressa, até Max Blur, num ecrã por cima do nível e por baixo dos menus (`MotionBlur`, na câmara); cada enquadramento avisa (arrived) quando a câmara lá chega, ou 0,6 s depois do corte (Settle Time), para um portão fechar ou abrir à vista, em 1,25 s; depois de um corte, o ecrã treme ao de leve enquanto um portão da Vista se mexe (Gate Shake, 0,3, no `CameraShake`, com a força da opção Screen shake); com um evento (Event), só se vê uma vez em todo o jogo, e o jogo grava nesse momento, como com um upgrade aceite, para uma morte não a repetir; sem evento, vê-se sempre que é pedida, como a do desbloqueador B do nível 1, também depois de cada morte; com uma fase de repetição (Replay Phase) e um evento de repetição (Replay Event), uma cena já vista volta a ver-se uma única vez, quando o nível recomeça nessa fase depois da primeira morte nela, passado o tempo de Replay Delay (0,8 s, para o ecrã já ter voltado do negro); as mortes contam-se nas estatísticas da partida (`RunStats`), que uma morte não desfaz, e o evento de repetição grava-se no momento, para a segunda morte não a repetir; nenhum nível a usa: a cena da fase 2 do nível 1, que mostra o portão B a fechar, já se repetiu assim, e o grupo decidiu que passa a ver-se só depois da conversa da oferta; o salto termina-a, passado meio segundo; com a opção Reduce motion do jogador, ficam só os cortes, sem arranque, aproximação, tremor, viagem nem rasto, e cada plano fica o mesmo tempo; mudada a meio de um plano, este acaba parado | com os valores por omissão, a câmara não se mexeu antes do corte nem nos 60 frames depois da volta (0,00 px, com o tremor incluído, e 0,0000 de zoom), com a cena vista até ao fim ou saltada aos 0,6 s e aos 1,2 s; nos seis desbloqueadores do nível 1 e nos dois do nível 2, medidos com uma sonda temporária, com a personagem no chão a 60 px do centro da zona morta, a volta moveu o ecrã no máximo 0,07 px (antes, 59,7 px), e com o desbloqueador usado a meio de um salto, até 240 px do chão, a câmara voltou à altura que tinha e moveu-se no máximo 0,1 px; na estátua do cão da fase 3 o ecrã só treme 0,7 s depois, com o golpe do cão que ela acorda, se a personagem ficar parada; com o arranque ligado no teste (220 px em 0,5 s), a câmara arrancou 220 px, não passou por nenhum sítio intermédio (0 frames), foi do zoom 0,900 ao 1,170 sem recuar, o enquadramento avisou aos 1,10 s e a cena acabou aos 3,52 s (3,50 previstos), com o tremor a 0,30 enquanto o portão se mexeu; logo a seguir a uma conversa, o arranque partiu do plano da conversa, com 13,4 px no maior passo de um frame; com viagens, uma viagem de 1 s chegou ao enquadramento em 59 passos de física (60 previstos); entre duas Vistas a 24 000 px uma da outra, com zooms de 1,2 e 0,6 nos extremos, a câmara afastou-se até ao zoom 0,070 a meio; com Keep Zoom, o zoom não mudou (diferença abaixo de 0,0001); com Motion Blur 0,5 e Max Blur 30 px, o arrastamento chegou a 30 px durante a viagem e foi 0 na paragem e no fim; um elemento adormecido junto da Vista acordou dois frames depois do início, antes de a câmara chegar; a cena da fase 2 do nível 1, com cortes, durou 3,23 s, com o portão B a fechar em 74 passos de física (75 previstos), e devolveu o zoom de antes; com o nível recomeçado na fase 2, tal como é entregue, não se repetiu depois da primeira morte nessa fase; com a repetição ligada no teste, não se repetiu sem mortes nessa fase, repetiu-se depois da primeira, 47 passos de física após o recomeço (48 previstos), e não se repetiu depois da segunda; a cena do desbloqueador B, de 3,2 s, viu-se nas quatro cópias seguidas do nível e devolveu o zoom de antes (diferença abaixo de 0,001) |
| Conversas em cena | quando um balão de diálogo começa (#284), entram barras pretas em cima e em baixo, por cima do nível e por baixo da interface e do balão (camada 4, abaixo da 5 da barra de alma e da faixa dos avisos, para a faixa se ver sobre as barras quando um momento as segura sem balão, como a espera da lição do crucifixo), com a proporção dos filmes em ecrã largo, 2,39:1 (cada barra com 12,8 % da altura): deslizam com travagem ao entrar (0,8 s) e com aceleração ao sair (0,6 s); a barra de alma esconde-se, como já acontecia; a câmara deixa a personagem e enquadra-a com quem lhe fala (`TalkFraming`, na câmara), num movimento de 1,4 s que começa e acaba devagar, com os pés logo acima da barra de baixo e as cabeças abaixo da roda das respostas, até ao zoom 2,0; o zoom pára onde as cabeças passariam para trás da roda, medido a partir das figuras desenhadas das duas personagens (o retângulo de cada imagem); com as barras de 2,39:1 e as respostas no tamanho que se lê (ver «Legibilidade das respostas»), há 221 px livres entre a roda e a barra de baixo: a conversa com a Velvet fica no zoom 2,0 e a da Asmodeu, mais alta, abaixo dele; quem fala pode pedir um plano mais perto para uma conversa (`get_talk_zoom()`), como a Asmodeu no primeiro encontro com a personagem (Close Cues, com a deixa `asmodeus_offer`, e Close Zoom, 2,2, no Inspector da Asmodeu): aí o zoom é o maior, até ao Close Zoom, em que as duas figuras cabem inteiras entre as barras, com os pés logo acima da barra de baixo e as cabeças livres para subir acima do fundo da roda; como as cabeças ficam então à altura da fila de baixo das respostas, nesse plano as respostas esperam que a câmara acabe de se inclinar para a personagem, o que começa logo que a fala com respostas acaba de se escrever e leva 0,7 s (Lean Time), para, com o texto a 100 %, nunca aparecerem por cima das figuras (no `level1.tscn`, a terceira resposta tapava os cornos da Asmodeu durante a primeira metade da inclinação); com o Reduce Motion, a câmara não se inclina e as respostas aparecem logo; as outras conversas dela continuam no plano que as mostra inteiras; a Asmodeu aparece a 300 px da personagem, para as duas figuras se lerem como duas, à direita ou, se aí a figura dela ficar dentro da rocha, como no fundo do poço da fase 2, à esquerda e espelhada para olhar para a personagem (`appear_clear_of`); uma conversa que comece enquanto a câmara volta de outra parte de onde a câmara está e, no fim, volta à posição de antes da primeira, contando com o que a personagem andou entretanto; o primeiro plano mantém-se parado 2 s; depois, a câmara desvia-se 10 % da largura do ecrã para quem tem a vez, e de novo logo que a vez muda, depois de pelo menos 0,5 s no lado onde está (o demónio enquanto fala, também numa fala que acaba em respostas, enquanto está a ser escrita; a personagem quando fala e quando aparecem as respostas); durante a conversa a personagem não recebe golpes e nenhum cão começa um ataque; ao fechar o balão, as barras saem e a câmara volta em 1,2 s, com a mesma suavização, à posição e ao zoom que tinha sobre a personagem, contando com o que ela se tenha mexido, e só então é devolvida; uma cena de câmara que comece durante esse regresso toma a câmara no sítio onde está; uma cena de câmara que comece no fim da conversa, como a da fase 2 depois da oferta da Asmodeu, parte do plano da conversa e volta à posição e ao zoom que a câmara tinha sobre a personagem antes da conversa; com Reduce Motion a conversa não muda a câmara, que continua a seguir a personagem como fora dela, e as barras aparecem por fade (0,2 s), com a altura toda; com Show Bars desligado não há barras; os dois valores ficam no Inspector do nó `TalkFraming`, e as opções Reduce motion e Cinematic bars do jogador (separador Accessibility) ligam o primeiro e tiram as barras, também as que um momento segura sem conversa; numa conversa durante uma cena de câmara, a câmara e a proteção ficam com a cena, e uma proteção que já estava ligada antes da conversa (por exemplo, a personagem agarrada) continua ligada depois | barras de 138,2 px a 1080 px (12,8 % da altura); conversa com a Velvet ao zoom 2,0, com as duas figuras entre a roda e a barra; a câmara não se mexeu (0,000 px) nos primeiros 1,8 s do plano e depois desviou-se 96,0 px do nível para cada lado (192 px do ecrã ao zoom 2,0); no fim, 1,2 s depois de fechar o balão, a câmara estava a 0,002 px da posição de antes e no zoom 1,000 de antes; fundo da roda, as plataformas de baixo, em y 696,8; com o zoom máximo subido para 4,0, o plano da Asmodeu parou em 1,432, os 221 px livres a dividir pelos 154 px das duas figuras (era 1,971 com as respostas pequenas); no primeiro encontro com a Asmodeu, medido no nível 1 com os limites da câmara (`tests/measures/shoot_asmodeus_close.gd`), ao zoom 2,0, as duas figuras ficaram inteiras, de y 617,2 a 925,8, com os pés 16 px acima da barra de baixo, que começa em y 941,8 (antes, as cabeças ficavam em y 704,8 e os pés em y 1013,4, atrás da barra); a cabeça da personagem fica em y 719,8, abaixo do fundo da roda, e a da Asmodeu, mais alta, sobe à altura da roda ao lado das respostas, sem lhes tocar; noutra conversa dela, o zoom ficou em 1,432, com os pés em y 925,8; uma cena de câmara no fim da conversa terminou no zoom 1,249, o de antes da conversa (1,432 durante a conversa), e a 0,002 px da posição de antes; com Reduce Motion, a meio do fade as barras tinham a altura toda e opacidade 0,50, e a câmara nunca saiu da personagem; no primeiro encontro com a Asmodeu, as respostas apareceram 42 a 44 frames depois de devidas (uma inclinação são 42), tanto a meio da entrada como durante o primeiro plano ou a meio da inclinação para ela, sem nenhuma figura sobre uma resposta à vista; com Reduce Motion, no Inspector ou na opção do jogador, e nas outras conversas dela, apareceram no próprio frame (`test_talk_close_shot.gd`) |
| Miradouros | antes de uma queda, de uma subida ou de um entroncamento, um miradouro (`CameraLookout`) afasta a câmara para mostrar esse troço: enquanto a personagem estiver no retângulo do miradouro, e depois durante o salto ou a queda até aterrar, o ecrã enche a Vista (um `ReferenceRect` filho) e nunca mostra nada fora dela, pelo que a Vista se desenha só sobre esse troço do caminho; tem prioridade sobre as zonas; no chão, deixa de valer quando o corpo fica a mais de um tile (48 px) do retângulo | numa Vista de 2400 × 1350 px, o zoom fica em 0,8 e o ecrã coincide com a Vista; numa Vista de 6000 × 5000 px, o zoom para em 0,7 e o ecrã segue a personagem sem sair dela; ao sair de um rebordo, o miradouro mantém-se durante toda a queda e acaba na aterragem |

As zonas de câmara definem-se na cena de cada nível (ver "Câmara" em "Para quem programa"). Cada
zona é formada por um ou mais retângulos, e enquanto a personagem estiver dentro de um deles o ecrã
fica limitado, em cima e em baixo, à caixa que os envolve, e também dos lados se a zona tiver o
limite horizontal ligado. As zonas podem sobrepor-se: onde se sobrepõem, conta aquela em que a
personagem entrou por último, como nas zonas de bloqueio do Hollow Knight, pelo que a câmara muda
logo à entrada da zona nova; ao sair dela, volta à que ainda contém a personagem. Se entrar em duas
ao mesmo tempo, conta a de menor área, pelo que duas zonas sobrepostas não devem ter a mesma área. Fora de
todas as zonas, a câmara usa os seus próprios limites, os do nível inteiro, e segue a personagem
livremente. Uma zona do tamanho do ecrã, com o limite horizontal ligado, fixa a câmara. A sala de
teste tem uma única zona, do tamanho da sala, para que a câmara siga a personagem em todo o lado.

Numa sala mais alta do que o ecrã, uma zona que termina no chão da sala impede a câmara de mostrar a
rocha por baixo do chão: com a personagem no chão, o fundo do ecrã fica no limite da zona e o resto
do ecrã mostra a sala por cima. Numa sala ou num túnel mais baixo do que o ecrã, o ecrã mostra
sempre algo fora da zona, e a âncora vertical (Vertical Anchor, no Inspector da zona) escolhe de que
lado: com a âncora em baixo e o fundo da zona um tile (48 px) abaixo do chão, vê-se esse tile de
chão e o restante espaço fica acima.

Na caverna do nível 1 (`LustLevel_Phase1_Cave`), as 27 zonas estão no nó `CameraZones`. Seis
(1, 4, 8, 10, 16 e 30) foram afinadas à mão e serviram de modelo às restantes, com três tipos:

| Tipo | Retângulo | Valores |
|---|---|---|
| Sala | o ar da sala, um tile de rocha por cima e o fundo um tile abaixo do chão | âncora em baixo, margem inferior de 96 px, Zoom 1,3 e Auto Zoom |
| Túnel baixo | o mesmo | como a sala, com Fit Height e Zoom 1,45 |
| Poço vertical | o poço com dois tiles de rocha de cada lado, a entrar pouco na sala de baixo, sem que um salto a partir do chão dela a alcance | limite horizontal ligado, âncora horizontal com a borda do ecrã do lado de dentro do nível, para o excesso do ecrã mostrar a parede, Zoom 2, sem Auto Zoom e margem inferior de 200 px |

Com a personagem parada num chão, ficam três tiles de chão à vista no fundo do ecrã. O
`test_lust_phase1_zones.gd` verifica que duas zonas sobrepostas nunca têm a mesma área, que todos os
647 tiles onde a personagem pode estar de pé ficam dentro de uma zona e que, no início, o fundo do
ecrã fica três tiles abaixo do chão.

As fases 2 e 3 seguem as mesmas regras, com 14 zonas cada, numeradas pela ordem do caminho, e 5 e 6
miradouros. Cada sala, túnel ou poço tem a sua zona, com os valores da tabela. Numa sala, o limite
horizontal só se liga quando, sem ele, o ecrã mostraria outro caminho do outro lado de uma parede.
Numa sala ou num poço mais estreito do que o ecrã, a âncora horizontal põe a borda do ecrã do lado de
dentro do nível, e o excesso do ecrã mostra a parede, que pode ver-se: no poço que sobe da sala
inicial da fase 3, o ecrã mostrava 431 tiles de ar das salas ao lado e, com a âncora trocada, deixou
de mostrar algum. Num poço encostado à borda do nível, a câmara não passa a borda, pelo que o ecrã
ainda mostra parte do interior: no poço da fase 2 junto à borda esquerda, 90 tiles de ar em vez de
144. Na fase 2, os dois poços paralelos que descem da sala da saída têm âncoras opostas (1 e 0), para
cada um esconder o outro. Um
poço que se abre a meio de uma passagem começa um tile abaixo do chão dela, para a câmara mudar quando
a personagem cai nele, e não quando salta por cima. Os miradouros ficam antes dos buracos, das
travessias, das subidas e dos cruzamentos e mostram esse troço, mas não o que vem a seguir: antes das
pedras sobre o vão do meio da fase 2, por exemplo, o ecrã afasta-se para o zoom 0,91 e mostra as
pedras, o outro lado e o começo do vão, sem o fundo. Em cima de uma plataforma em movimento, a câmara
trata a personagem como se estivesse no ar, pelo que um miradouro dura a viagem toda. Duas zonas da
fase 3 fogem aos valores da tabela para não mostrarem outro caminho através de um chão fino: o túnel
por cima da sala inicial, cujo chão tem dois tiles, tem margem inferior de 48 px, e o corredor do fim,
encostado ao topo do nível, tem zoom 2,05, porque a 2 o ecrã mostraria uma faixa de 12 px do corredor
de baixo. O `test_lust_phase2_3_zones.gd` aplica às duas fases as verificações comuns e confirma que
nenhuma zona mostra outro caminho, com a personagem em qualquer ponto da zona e a câmara a antecipar
para os dois lados, nem o nível de baixo através do chão, que nenhuma zona com o limite horizontal
ligado mostra mais ar para lá dos seus lados do que mostraria com a âncora trocada, e que a
personagem começa numa zona ancorada em baixo.

A nova fase 2 do nível 1 (`scenes/levels/lust/lust_phase_2.tscn`, 142 × 257 tiles) é construída a partir do
texto `scenes/levels/lust/builders/lust_phase_2.txt` por `scenes/levels/lust/builders/build_lust_phase_2.gd`, que também coloca as 77
zonas de câmara. Todas têm o limite horizontal ligado, para que o ecrã só mostre outra passagem através
da rocha, que tem pelo menos 9 tiles entre passagens lado a lado e 6 entre passagens sobrepostas. O
`test_lust_phase_2.gd` aplica as mesmas verificações de câmara e confirma que cada portão só se alcança
depois do seu desbloqueador. O `test_lust_phase_2_route.gd` joga o nível do início ao fim, sem os cães,
com a personagem real: 107 movimentos, os dois desbloqueadores e a saída.

O nível 1 completo (`scenes/levels/lust/level1.tscn`, 371 × 379 tiles) junta numa só cena o tutorial, a nova fase 1 e a
fase 2, sem carregamentos entre elas. A primeira versão foi construída a partir do texto `scenes/levels/lust/builders/level1.txt`
por `scenes/levels/lust/builders/build_level1.gd`, que acrescenta as 124 zonas de câmara e copia os avisos, a Velvet e o demónio do
corredor da cena onde o tutorial foi feito, que fica como estava. Desde então, a cena é o nível: os tiles, os cães,
os espigões, as plataformas e as zonas editam-se à mão no editor do Godot, tile a tile e peça a peça. O construtor
recusa-se a escrever por cima de uma cena que já existe; só o faz com a opção `-- --force`, que descarta as
edições feitas à mão (a arte e o fundo são preservados mesmo nesse caso). O contorno de pedras não está
gravado na cena: o nó `StoneRim` dispõe-no a partir dos tiles sempre que o nível abre (uma faixa por cada troço reto de
chão, teto ou parede e uma peça por cada canto), pelo que acompanha sozinho qualquer mudança nos tiles. Para retocar as
pedras uma a uma, o botão Bake do nó ou o script `scenes/levels/lust/builders/build_stone_rim.gd` gravam-nas na cena e
desligam a disposição automática (`auto_build`); a partir daí, o script só as refaz com `-- --force`, o que descarta os
retoques. O tutorial liga à fase 1 por um corredor de 12
tiles, e a fase 1 liga à fase 2 por uma chaminé de 8 tiles de altura e 3 de largura. Dois pontos de gravação
definem onde a morte recomeça: depois do tutorial, no início da fase 1; dentro da fase 2, no início da fase 2. A
cópia da fase 2 tem três plataformas deslocadas um tile, porque deixavam exatamente a altura da personagem por
baixo da rocha e a podiam prender. O `test_level1.gd` aplica as verificações de câmara às 151 zonas (38 da fase 3), confirma as
ligações e os pontos de gravação e deixa os 99 cães (13 da fase 3) a patrulhar durante 5 s, sem que nenhum caia do seu chão. O
`test_level1_route.gd` joga, sem os cães, o caminho curto do início ao fim e depois o caminho longo da fase 1: 187
movimentos com a personagem real.

A sala 1.1, onde o homem acorda, foi refeita no mesmo corredor, sem alargar o mapa (#393, do playtest de 3/12). O nível exige o salto quase completo, com 46 subidas de 192 px nas fases 1 e 2, e o salto completo, com duas
subidas de 240 px na fase 3, mas o primeiro salto do tutorial era o bloco de 4 tiles (192 px), depois da Velvet. Agora,
antes da Velvet, há no chão do corredor três blocos de 3 tiles de largura, por ordem de altura: 1 tile (colunas 10 a
12), 3 tiles (colunas 19 a 21) e 5 tiles, ou 240 px (colunas 28 a 30). O aviso de andar passou de x = 420 para x = 120
e o de saltar de x = 1656 para x = 552, no primeiro bloco. O aviso novo, «Hold to jump higher» (nó `Tutorial/HoldJump`,
em x = 1524), vem a seguir ao de saltar. Cada aviso sai da faixa 300 px depois do seu sítio (`hide_margin` do nó
Tutorial), mas fica pelo menos 0,5 s (`min_show_time`). Com 2 s, a correr desde onde acorda, a faixa falhava de duas
maneiras (medido a 13/12). Sem a abertura, como depois de um Continue, o homem passava o aviso de saltar antes de o de
andar sair da faixa: a faixa ia de «Move» para «Hold to jump higher» (x = 947, 1,53 s) e o «Jump» nunca aparecia. Num
jogo novo, a abertura segura a faixa e o tempo dela continua a contar; com a faixa segura 5 s antes da corrida, o
«Jump» aparecia em x = 427, mas ficava 2 s, e o «Hold to jump higher» só chegava em x = 1320, depois do salto ao bloco
de 5 tiles. Com 0,5 s, nos dois casos: «Move» em x = 217, «Jump» em x = 427 (0,42 s) e «Hold to jump higher» em
x = 888 (1,22 s). A correr a fundo, o «Jump» aparece
0,05 s antes de o homem chegar ao bloco de 1 tile; quem pára diante do bloco tem-no à frente. O bloco de 5 tiles não
tem aviso próprio. A Velvet passou de x = 1272 para x = 1672, depois dos três blocos: na ponta esquerda do passeio, o
corpo dela fica 11 px à direita do sítio onde o homem cai ao descer do bloco de 5 tiles a correr (x = 1541). O bloco
de 4 tiles (colunas 38 a 40) ficou onde estava, depois dela e sem aviso. O salto na parede e a lição do crucifixo não mudaram. O fundo foi acertado
à volta dos blocos: o `CaveMap` e o `Shade` foram repintados e uma rocha do plano próximo passou de x = 671 para x =
768. A altura livre do corredor continua a ser 19 tiles.

O `tests/measures/measure_tutorial_jumps.gd` mede, para cada bloco, o menor tempo de botão com que o homem chega ao
topo, parado e a correr a 600 px/s, partindo de várias distâncias do bloco. Medido a 12/12: o salto completo chega ao
ponto mais alto com o botão premido 28 frames (0,47 s); o bloco de 1 tile sobe-se com 1 frame, o de 3 tiles com 5
frames (0,08 s), o de 5 tiles com 19 frames (0,32 s) e o de 4 tiles com 11 frames (0,18 s), parado ou a correr. O bloco
de 5 tiles só se sobe com o botão premido durante pelo menos dois terços da subida do salto completo. A rota do
`test_level1_route.gd` passa pelos três blocos novos, o `test_level1.gd` conta 7 teclas de aviso (`KeyPrompt`) no tutorial
(eram 6) e o `test_tutorial_hints.gd` verifica que os cinco avisos da faixa existem e que, numa corrida desde onde o
homem acorda, com e sem a faixa segura antes, como na abertura, a faixa mostra «Move», «Jump» e «Hold to jump higher»
por esta ordem, com o «Jump» antes do salto ao
bloco de 3 tiles e o «Hold to jump higher» antes do salto ao de 5. O `test_level1_route.gd` confirma também que nenhum
movimento da rota começa onde o tronco da Velvet pode estar, em todo o passeio dela: a física empurrava o homem para
fora do corpo dela, e o movimento começava noutro sítio. O salto ao bloco de 4 tiles parte de x = 1536, perto de onde
a primeira conversa deixa o homem.

A fase 3 do nível 1 foi acrescentada à mesma cena, a partir do desenho do grupo no Miro, por
`scenes/levels/lust/builders/add_level1_phase3.gd`, que lê o texto `scenes/levels/lust/builders/level1_phase3.txt` (154 × 158 tiles) e o junta ao
nível tal como está, sem o reconstruir, para não perder as edições feitas à mão. Escava o ar e coloca 12 cães, o maior
cão, 181 tiles de picos (25 faixas nas paredes, rodadas 90°), 52 tiles de plataformas que desabam, três portões, dois
desbloqueadores, 38 zonas de câmara e um ponto de gravação no início da fase. Recusa-se a correr duas vezes e a
escavar um tile que não seja rocha. No fim da fase 2, uma porta leva a uma sala pequena e a um corredor até ao início
da fase 3; a saída do nível passou para o F da fase 3, com espaço de rocha guardado para a sala do chefe. Os portões 1
e 2 são alçapões, que deslizam para o lado; o desbloqueador 1 abre o portão 2, o desbloqueador 2 abre o portão 1, e o
maior cão abre o portão 3 quando a personagem se aproxima. O `test_level1_phase3.gd` confirma o conteúdo, quem abre
cada portão, que nenhum portão se salta, que cada alçapão desliza para dentro da rocha e que a saída está no F. O
`test_level1_phase3_route.gd` joga a fase sem os cães, com a personagem real: 84 movimentos, os dois desbloqueadores,
os dois alçapões e a saída.

Numa revisão contra o desenho, a sala do bloco suspenso, por cima da subida ao lado da sala verde, estava diferente.
O traçado do desenho tinha ligado o bloco ao degrau da esquerda, o que fechava a passagem desenhada por baixo do canto
do bloco, e tinha perdido a parede fina que desce do bloco até ao chão dos cães: o traçado só regista retângulos de
ar, e uma parede desenhada com um só traço não deixa nenhum. A subida dava assim diretamente para os cães, e o poço com
picos à esquerda do bloco não levava a lado nenhum. A correção muda 20 tiles: 12 de rocha passam a ar, abrindo a
passagem, e 8 de ar passam a rocha, formando a parede. O caminho passa a ser o desenhado: sobe-se, passa-se por baixo
do bloco para a esquerda, sobe-se o poço, com 3 tiles de largura, e desce-se do outro lado do bloco. Os picos no fundo
do poço ficaram com 1 tile em vez dos 2 desenhados: com 2, sobravam menos de 3 px entre os picos e a esquina do bloco
para saltar, e a verificação em papel não encontrava caminho. A zona de câmara da subida foi também corrigida: por um
erro de coordenadas, estendia-se 50 tiles para a esquerda, por cima da coluna da esquerda. A cena foi alterada com a
opção `-- --reshape`, que compara o texto da fase 3 de antes e de depois e só muda o que difere entre os dois (tiles,
picos de chão e zonas de câmara), e só onde a cena ainda está como o texto antigo a deixou, para não desfazer edições
feitas à mão. O contorno de pedras (10 pedras trocadas por 14), as rochas soltas (5 trocadas por 7) e as imagens do
fundo (12 123 píxeis) foram refeitos só em volta dos tiles alterados.

A fase 3 foi depois afinada à mão, no editor: 10 plataformas novas (38 tiles), uma das quais substitui uma que já
existia, 16 faixas de picos deslocadas, cinco delas encurtadas, uma faixa retirada e uma plataforma que desaba descida
um tile. A fase tem agora 165 tiles de picos, 24 faixas nas paredes. O texto da fase 3 passou a acompanhar a cena,
com estas alterações incluídas, para que o `test_level1_phase3.gd` compare a cena com ele; 13 faixas de picos ficaram
deslocadas por parte de um tile, e o texto põe-nas nos tiles mais próximos. O caminho do teste foi encontrado de novo
pela verificação em papel, que, para essas faixas, conta como pico cada tile em que tocam, e a personagem real
percorre-o. Duas zonas de câmara passaram a mostrar menos por baixo, para não deixarem ver o nível de baixo entre as
plataformas novas: a do salão desce 48 px em vez de 96, e a de cima do T não desce.

Para a fuga ao maior cão (#271), o caminho de volta do salão do fundo até ao portão 3 passou a servir também ao cão,
que tem de o seguir. A cena foi alterada com a opção `-- --reshape`, que agora troca também plataformas que desabam:
68 tiles mudaram. As 8 plataformas que desabam da coluna, entre o salão e o portão 3, passaram a fixas (28 tiles), para
que as que a personagem pisa ao subir continuem lá para o cão. A chaminé atrás do portão 3 passou de 3 para 4 tiles de
largura (12 tiles), para caber o corpo do cão (168 px). Dois blocos de 4 tiles de largura (28 tiles) dividem o fundo
oeste do salão em quatro degraus de 192, 192, 144 e 96 px, que a personagem alcança sempre sem parede e o cão salta;
antes eram dois, de 384 e 240 px. O contorno de pedras (8 pedras trocadas por 19) e as rochas soltas (33 trocadas por
71) foram refeitos à volta dos tiles alterados; uma pedra que o `--reshape` não reconheceu, e que ficou a flutuar
dentro da chaminé alargada, foi retirada à mão. Uma das plataformas tinha sido deslocada 1 px no editor; o
`--reshape` reconhece agora cada plataforma pelo tile em que está. O `test_level1_escape_loop.gd` verifica os
degraus, as plataformas e a chaminé na cena. Para obrigar a este caminho, a passagem por baixo do pilar, entre o
posto do cão e o F, ganhou o portão 4 (2 × 6 tiles, sobe para dentro do pilar), aberto pelo mecanismo 3, a meio do
corredor entre o poço e a chaminé. O `--reshape` não acrescenta portões, por isso os dois nós foram acrescentados à
mão na cena, e o mapa e o construtor passaram a ter o portão 4 e o mecanismo `w`. No topo da coluna, a plataforma
de sentido único à altura do corredor ganhou um tile e passou a encostar à rocha, porque o vão de 1 tile entre as duas
parava o cão maior (a perseguição de um cão pára onde o seu chão acaba), e o teto sobe um tile por cima dela, para a
arte do cão não roçar na rocha (de 144 para 192 px de vão). A verificação das zonas de câmara
que mostram o nível de baixo, no `test_level1.gd`, contava como rocha as plataformas de sentido único e o espaço por
baixo delas como nível de baixo; conta-as agora como ar, porque o ecrã vê através delas e o espaço por baixo é a
mesma sala. Deixou assim de apontar a zona da coluna, e baixou ou deixou de apontar cinco zonas das fases 1 e 2 pelo
mesmo motivo.

O caminho que este teste repete foi encontrado por uma verificação em papel, fora do repositório, que simula o
movimento da personagem fotograma a fotograma. A primeira versão divergia do jogo: aplicava a gravidade no fotograma
do salto, pelo que a personagem subia 218 px no papel e 240 px no jogo, e aceitava movimentos decididos por menos de
um pixel. A versão corrigida reproduz o jogo fotograma a fotograma e recusa uma aterragem com menos de 4 px do corpo
sobre o chão, a passagem a menos de 3 px de um pico, de 1 px de um teto ou de 0,1 px da esquina de uma rocha, e
admite que a personagem escorregue até 144 px por uma parede antes de saltar dela, como um jogador faz para acertar o
ritmo.

A arte da fase 3 segue a das fases 1 e 2 e entra só onde a fase 3 abriu a rocha, para não tocar nos retoques feitos à
mão no resto do nível. O mesmo script gera o contorno de pedras a partir dos tiles de antes e de depois da fase 3 e
acrescenta só as peças que diferem: 311 pedras novas; das antigas sai apenas uma faixa de chão, que agora continua
pela porta. Coloca também 334 rochas soltas nas três camadas do fundo, nos chãos e tetos que a fase 3 abriu, com as
regras medidas nas 850 rochas das fases 1 e 2: o tamanho das rochas de cada camada, uma rocha por cada 7 a 18 tiles
de chão ou de teto, consoante a camada, o quanto cada rocha se enterra no chão ou no teto e, para as mais distantes,
uma sala com pelo menos 7 tiles de altura. Uma semente fixa dá sempre as mesmas rochas. Numa cena que já tem a fase
3, como a atual, só a arte se acrescenta, com a opção `-- --art`; as duas formas dão as mesmas 645 peças. As duas
imagens do fundo foram repintadas na zona da fase 3 e mantêm todos os outros píxeis (ver Créditos). A luz de cada
ponto segue a quantidade de ar à sua volta, por uma curva ajustada à imagem da fase 2, que essa curva reproduz com um
erro médio de 7 em 255 níveis de cinzento. Nas fases 1 e 2, 99 das 113 zonas de câmara têm uma só das três cores do
fundo; na fase 3, as zonas foram agrupadas em blocos do tamanho das áreas de cor da fase 2, e cada bloco recebeu uma
dessas cores, diferente da dos blocos vizinhos.

Os dois poços por onde se desce do início da fase 3 foram depois alongados para o dobro: o poço ao lado do bloco
passou de 8 para 16 tiles de altura, e o poço com picos que se lhe segue, de 22 para 44. Em cada um, o troço entre as
duas paredes foi copiado por baixo de si mesmo, com as mesmas faixas de picos, que passaram de 2 para 4 e de 4 para 8.
Para que cada poço continue a acabar na mesma sala, a sala inicial, o bloco e o corredor para a fase 2 ficaram onde
estavam, e todo o resto da fase 3 desceu 30 tiles (1440 px) sem mudar de forma; por baixo da fase havia mais de 90
linhas de rocha livre. O texto da fase 3 tem agora 154 × 188 tiles, 178 tiles de picos e 30 faixas nas paredes. A cena
foi alterada por um script fora do repositório, que move cada peça com a parte do mapa a que pertence (tiles, cães,
picos, plataformas, portões, desbloqueadores, pedras do contorno, rochas do fundo, zonas de câmara e saída), estica as
quatro faixas de pedra das paredes dos poços e copia as seis faixas de picos; as imagens do fundo foram deslocadas da
mesma forma, píxel a píxel, com uma transição de 24 px onde começa cada troço copiado, para a luz não mudar de golpe.
Na verificação em papel, com o movimento atual da personagem, o poço grande mantém a margem que tinha: 9 fotogramas
para sair vivo para o fosso, contra 8. O poço do bloco ficou mais exigente: passam 16% das combinações testadas de
largar e voltar a carregar na direção, contra 67% antes, porque a última faixa de picos fica na parede onde se
aterra. A verificação passou também a contar como dúvida um toque numa parede a 19 px ou menos do seu topo, porque o
jogo levanta a personagem para cima de uma saliência que falha por até 16 px. O caminho do
`test_level1_phase3_route.gd` até aos dois desbloqueadores foi encontrado de novo, e a personagem real percorre-o. O
último troço, até à saída, é ainda o que foi gravado antes de o salto ficar mais pesado, e falha, como já falhava antes
desta alteração; a verificação em papel também não sobe, com o movimento atual, a chaminé da esquerda que leva ao F.

O poço ao lado do bloco foi depois alongado outra vez, para o triplo do que tinha: de 16 para 48 tiles. O troço novo,
de 32 tiles, entra entre o fundo do poço e a passagem por baixo dele, as únicas duas linhas do mapa por onde a parte de
cima da fase 3 toca no resto; a sala inicial, o bloco e o corredor para a fase 2 ficam onde estavam, e tudo o resto da
fase 3, incluindo a sala da Asmodeu, desceu 32 tiles (1536 px) sem mudar de forma. Uma primeira versão, uma queda
única com dentes de rocha com picos alternados de cada lado, não se passava na verificação em papel: à velocidade
máxima de queda, a personagem não tem tempo de atravessar o poço de um lado para o outro. A versão final divide a
queda em duas. Na primeira, um dente de rocha com picos encostado à parede esquerda obriga a cair pela direita, sobre
uma plataforma que desaba 0,6 s depois de a personagem lhe tocar; na segunda, uma estaca de rocha com picos junto à
parede esquerda obriga a contorná-la pela direita e a puxar depois para a esquerda, para aterrar antes do fosso com
picos que já existia. Duas faixas de picos na parede direita castigam quem se encosta a ela. Na verificação em papel,
a primeira queda passa para quem salta do bloco e larga a direção entre 64 e 168 px depois, e a segunda para quem larga
até 80 px depois da borda e volta a carregar na esquerda a qualquer momento durante cerca de 1 s; quem fica parado na
plataforma cai pela direita, contra os picos. A personagem real percorre o poço novo e chega aos dois desbloqueadores no
`test_level1_phase3_route.gd`. As pedras do contorno do dente e da estaca foram dispostas pelo próprio `StoneRim`, a
partir dos tiles novos, e a parede esquerda do poço passou a ter três faixas de pedra em vez de uma. O texto da fase 3
tem agora 182 × 220 tiles e 181 tiles de picos; ficou também sem o cão que tinha sido retirado da cena à mão.

Na fase 1, o poço com cães a meio do caminho passou de paredes irregulares a um poço de paredes direitas, com a
largura da boca (13 tiles), que se alarga no fundo numa câmara de 21 × 4 tiles; ficou com 78 tiles de rocha a mais e 74
a menos. No fim do corredor que acaba na subida para a parte de cima da fase, foi escavada uma cova de 5 tiles de
largura e 4 de fundo, onde se pode atirar com o crucifixo os cães que esperam ao pé da subida. As duas zonas de câmara
foram ajustadas para cobrir o que foi escavado, e a do poço passou a fixar o ecrã entre os seus lados, para não deixar
ver, do fundo, a sala ao lado. As pedras do contorno (50 retiradas e 22 novas) foram dispostas pelo próprio `StoneRim`
a partir dos tiles novos, e o fundo foi repintado só à volta das duas alterações, com a cor da zona onde ficam. O nível
tem duas cenas de câmara, de 3,2 s cada: na fase 2, quando acaba a primeira conversa com a Asmodeu, a câmara corta
para o primeiro portão, que se vê fechar, e corta de volta; ao usar o desbloqueador desse portão, faz o mesmo, e ele
abre à vista. A primeira só se vê uma vez, a segunda sempre que o desbloqueador é usado, e o
salto termina-as. Antes, a câmara deslizava até ao portão e de volta, em 3 s. Uma primeira versão afastava a câmara sobre a fase inteira, durava 13,5 e 16 s e começava a
de fase 2 ao entrar na sala, ao mesmo tempo que a conversa, que imobiliza os cães: no caminho, viam-se cães parados.

Na fase 2, o poço que desce de trás do portão B até à sala inicial foi alargado para servir só para descer (#473). Com
as paredes irregulares que tinha, subia-se de parede em parede e passava-se o portão sem o abrir. Tem agora paredes
direitas, sempre com 11 tiles (528 px) ou mais entre elas: abriram-se as colunas 350 a 360, das linhas 168 a 200, de
onde saíram 59 tiles de rocha e a plataforma de sentido único da linha 192, que apanhava quem caía. Um salto de parede podia ganhar 239 px de altura; com
a largura nova, qualquer salto chega à parede seguinte pelo menos 102 px abaixo do sítio de onde partiu, e nenhuma
sequência de saltos sobe. Quem cai sem premir nada chega à sala inicial ou, pelo buraco do chão dela, que ficou aberto,
ao fim da fase 1; a carregar para a esquerda, sai para o corredor ao lado, na linha 201. O `test_gate_b_shaft.gd`
verifica-o com a personagem real e sem cães: 153 quedas e 504 saltos de parede. A sombra do fundo foi redesenhada só à
volta do poço, com o desfoque que a imagem já tinha, e a tabela dos troços do nível foi gravada de novo.

O fundo da caverna (`level1_cave_map.png` e `level1_cave_shade.png`, um píxel por 8 px do mundo) estava desalinhado com
a rocha no tutorial e em quase toda a fase 1. Quando o poço S da fase 3 passou para o triplo, a imagem foi esticada 32
tiles (1 536 px) para baixo a partir do corte, mas até ao fundo da imagem e não só até ao fim da fase 3, nas colunas da
fase 3 (x de 2 400 a 11 136 px). Por isso, por baixo da fase 3, o ar aparecia escuro e a rocha iluminada, e via-se
uma costura vertical a x = 2 400 px, no tutorial. O fundo foi refeito a partir da versão anterior ao poço triplo, com o
esticão limitado às linhas da fase 3, e o repintado do poço da fase 1 foi aplicado outra vez por cima. Para o medir, a
diferença entre o brilho médio do fundo no ar e na rocha, numa escala de 0 a 255, no tutorial e na fase 1 (x até
11 000 px, y de 12 000 px até ao fundo): era 18 e passou a 116. Na fase 3 e na fase 2 o fundo ficou igual.

A mesma medida mostrou que a sombra (`Backdrop/Shade`, a imagem que multiplica o fundo) estava 183 px abaixo do sítio
onde a sua luz coincide com a rocha: tinha passado de y = −11 px para (−3, 172) num commit de 15 de novembro, sem razão
registada. Voltou a (0, −11). Com ela no sítio, a diferença entre ar e rocha passou de 55 para 96 na fase 2, de 84 para
107 na fase 3 e de 85 para 116 no tutorial e na fase 1: a luz fica no ar e a sombra junto às paredes.

| Medida em headless, sem o custo de desenhar | Fase 2 sozinha (33 cães) | Nível 1 antes da fase 3 (88 cães) |
|---|---|---|
| Recomeçar depois de uma morte (instanciar e entrar na árvore) | cerca de 25 ms | cerca de 90 ms |
| Física por fotograma, de 16,7 ms disponíveis | 2,6 ms | 4,8 ms |
| Restante processamento por fotograma | 2,0 ms | 3,3 ms |

Para afinar uma zona não é preciso mexer em código: no editor, selecionar a zona (ou um dos seus
retângulos) mostra a azul o que o ecrã pode mostrar nela e a branco um ecrã ao zoom dessa zona,
calculados pela câmara do nível. O desenho atualiza-se ao mudar os valores no Inspector ou ao
arrastar os retângulos.

O desenho dos níveis deve ter em conta quatro consequências deste comportamento:

- A fronteira entre uma zona fixa e uma zona em que a câmara segue a personagem deve ficar numa
  porta, num poço ou numa queda, e não no chão onde se anda. A passagem desloca a câmara até 900 px,
  e uma personagem que andasse para trás e para a frente sobre a fronteira faria a câmara ir e vir.
- Uma zona mais estreita do que o ecrã deixa ver a zona vizinha. Com zoom 1, todos os ecrãs mostram
  1920 px na horizontal, porque os mais largos do que 16:9 ficam com barras pretas dos lados (secção
  «Resolução»). Os mais altos mostram mais na vertical: 1200 px em 16:10, contra 1080 px em 16:9. Na
  vertical, a âncora da zona escolhe se o que fica à vista é o que está por cima ou por baixo; na
  horizontal, o excesso divide-se sempre pelos dois lados.
- Em chaminés com mais de 228 px, a antecipação muda de lado a cada salto da parede, porque o
  balanço da personagem ultrapassa os 180 px do limiar. Estas chaminés já ficam fora do caminho
  obrigatório (ver "Medidas para o desenho de níveis").
- A zona escolhe-se pela posição dos pés da personagem. Até isso ser corrigido, a fronteira entre
  duas zonas empilhadas deve ficar pelo menos uma altura da personagem (96 px) acima de qualquer chão:
  com os pés logo abaixo da fronteira e a zona de baixo do tamanho do ecrã, a cabeça fica fora do
  ecrã, até 86 px.

Os valores da câmara estão no ficheiro `camera_stats.tres`, em `Projeto/scenes/others/camera/`, e editam-se no
Inspector do Godot, como os do movimento.

| Campo no Inspector | Valor atual | O que controla |
|---|---|---|
| Window Half Width | 64 px | a largura da janela para cada lado do ponto seguido |
| Window Up | 250 px | a altura da janela acima do ponto seguido; o salto completo e 10 px de margem |
| Edge Margin | 0,1 | a distância mínima do corpo da personagem às bordas do ecrã, em fração do ecrã, antes de a câmara a acompanhar de imediato; com 0, só fica a regra do corpo inteiro no ecrã |
| Window Down | 80 px | a altura da janela abaixo do ponto seguido; com 0, a câmara acompanha logo qualquer descida |
| Follow Sharpness | 3 /s | a rapidez da suavização |
| Look Ahead Distance | 300 px | a distância da antecipação |
| Turn Threshold | 180 px | o recuo necessário para a antecipação trocar de lado; acima dos 163 px de balanço na chaminé mais larga que se sobe apenas com o salto |
| Look Ahead Sharpness | 4 /s | a rapidez da troca de lado |
| Look Down Threshold | 250 px | a queda, abaixo do último chão, a partir da qual a câmara olha para baixo |
| Look Down Distance | 400 px | a distância do olhar para baixo |
| Look Down Sharpness | 10 /s | a rapidez com que a câmara olha para baixo e regressa |
| Zone Change Speed | 2000 px/s | a velocidade máxima da câmara ao passar para outra zona; acima da velocidade máxima de queda (1400 px/s), para nunca perder a personagem |
| Zone Change Sharpness | 4 /s | a rapidez da mola na passagem entre zonas; uma passagem lateral de 300 px fica 95 % concluída em 1,2 s (com o valor de referência de 6 /s, em 0,80 s) |
| Idle Delay | 1,5 s | quanto tempo a personagem tem de estar parada para a câmara se fixar nela e se aproximar |
| Idle Zoom | 1,25 | quanto a câmara se aproxima com a personagem parada (o ecrã passa a mostrar 1536 × 864 px); multiplica o zoom da zona; com 1, nunca se aproxima |
| Zoom Sharpness | 1,7 /s | a rapidez da mola do zoom; uma mudança fica 95 % concluída em 2,8 s |
| Fit Headroom | 96 px | o espaço que o ecrã ainda mostra acima de uma zona com Fit Height |
| Max Zone Zoom | 2 | o zoom máximo a que o Fit Height ou o Auto Zoom de uma zona podem levar a câmara; a 2, o ecrã mostra 960 × 540 px; o zoom definido à mão numa zona não tem este limite |
| Min Lookout Zoom | 0,7 | o máximo que um miradouro pode afastar a câmara; a 0,7, o ecrã mostra 2743 × 1543 px; uma Vista maior é seguida por dentro |
| Lookout Zoom Sharpness | 2,5 /s | a rapidez com que a câmara se afasta ao entrar num miradouro |
| Lookout Change Sharpness | 3 /s | a rapidez com que a câmara se desloca para a Vista de um miradouro |
| Lookout Change Speed | 2500 px/s | a velocidade máxima dessa deslocação; com os três valores, ao fim de 2 s a câmara está 96 % afastada e 96 % deslocada, para a entrada se ler como um recuo e não como um salto, e quem passa depressa ainda vê o caminho |

### Tremor do ecrã

Nos momentos em que a personagem corre perigo, o ecrã treme por instantes: um golpe de um demónio ou
de um perigo (espinhos, uma pedra que lhe cai em cima), um agarrão, cada toque no Salto para se
soltar e a libertação, a morte, uma aterragem depois de uma queda longa, erguer e perder o
crucifixo, e uma pedra que se parte perto dela. Os toques para se soltar levam o tremor a um nível
fixo, sem o somar, para que carregar depressa dê um abanão por toque em vez de o acumular;
soltar-se mantendo o Salto premido (a opção Hold to escape) não faz tremer.
A libertação também leva o tremor a um nível fixo, o mais alto do agarrão, quer a personagem se
solte com toques quer mantendo o Salto; só a morte treme mais. Os
movimentos de todos os dias, como um salto ou uma aterragem normais, não fazem tremer o ecrã, nem o
crucifixo que o nível tira, ao começar, a quem já o perdeu. Cada momento acrescenta um
trauma entre 0 e 1, que desce sozinho; o tremor é o trauma elevado a 1,5, pelo que os momentos fracos
se notam menos do que os fortes, e momentos seguidos somam-se até ao máximo. Nenhum tremor dura mais de meio
segundo depois do último impacto. O ecrã desloca-se segundo um ruído contínuo, sem saltos ao acaso,
e nunca roda, para mexer o ecrã o menos possível. Junto à borda de um nível, um tremor forte mostra
até 48 px de fora do nível. No playtest de 22/11 os tremores não se sentiam (um golpe mexia o ecrã
8 px), e por isso subiram (#284): um golpe mexe-o 17 px e uma morte 48 px. Nas opções, Screen shake regula a força de 0 a 100 %, e 0 desliga o
tremor.

Os valores do tremor estão em `camera_shake_stats.tres` (`Projeto/scenes/others/camera/`) e os de
cada momento em `impact_stats.tres` (`Projeto/scenes/others/feedback/`):

| Campo no Inspector | Valor atual | O que controla |
|---|---|---|
| Max Offset | 48 px | o maior desvio do ecrã para cada lado, com trauma 1, em píxeis do ecrã |
| Decay | 2 /s | o trauma que desaparece por segundo; com 2, o trauma máximo acaba em 0,5 s, e o Inspector não aceita menos |
| Exponent | 1,5 | a potência do trauma; com 1,5, metade do trauma produz 35 % do tremor |
| Speed | 10 | a rapidez do tremor; cada unidade faz o ecrã passar pelo centro cerca de 1,35 vezes por segundo, ou seja, cerca de 13 com 10 (medido a 60 FPS) |
| Hit Trauma | 0,5 | um golpe de um demónio ou de um perigo |
| Grab Trauma | 0,2 | um agarrão, somado ao golpe que o inicia |
| Struggle Trauma | 0,45 | o nível a que cada toque no Salto para se soltar leva o trauma, sem o somar; abaixo do golpe, para que o golpe pese mais |
| Break Free Trauma | 0,9 | o nível a que a libertação de um agarrão leva o trauma, sem o somar; acima do golpe e do agarrão juntos (0,7) |
| Death Trauma | 1 | a morte, o momento mais forte, acima da libertação |
| Hard Landing Trauma | 0,45 | a aterragem depois de uma queda de 480 px ou mais, a mesma que tem o som forte |
| Crucifix Raised Trauma | 0,35 | erguer o crucifixo, uma vez, e nada enquanto está erguido |
| Crucifix Lost Trauma | 0,5 | perder o crucifixo |
| Rock Trauma | 0,55 | uma pedra que se parte junto à personagem |
| Rock Reach | 900 px | a distância a partir da qual uma pedra já não faz tremer o ecrã nem vibrar o comando; até lá, o trauma e a vibração descem em linha reta com a distância |

### Vibração do comando

Com comando, a vibração responde ao que o corpo da personagem sente: golpes, peso, esforço e medo.
Não responde à interface nem ao registo moral, que o jogo esconde do jogador. O comando tem dois
motores: o fraco, pequeno e rápido, dá um zumbido seco; o forte, grande e lento, dá um baque. Em cada
motor, a força e a rapidez da vibração andam juntas, e um motor pedido muito baixo roda devagar ou
nem arranca. Num comando real, um tique só no motor fraco, perto do mínimo que se sente, parecia
cócegas e, ao fim de algum tempo a jogar, deixava de se sentir. Por isso, os tiques do movimento dão
um baque curto no motor forte, abaixo do golpe de um demónio ou de um perigo, com um pouco do fraco
por cima.

Os momentos estão organizados numa escada de quatro degraus, pela frequência e pela importância de
cada um. Assim, os mais frequentes ficam leves e os raros e graves destacam-se:

| Degrau | Frequência | Como vibra | Momentos |
|---|---|---|---|
| Tique | muitas vezes por minuto | curto, até 0,1 s; os do movimento com um baque no motor forte, abaixo do golpe de um demónio ou de um perigo | salto, aterragem curta, cabeça no teto, encostar a uma parede, cada toque para se soltar, algo que entra na luz do crucifixo |
| Golpe | algumas vezes por minuto | os dois motores, o forte abaixo de meio, e desce depressa | golpe de um demónio ou de um perigo, agarrão, libertação, aterragem depois de uma queda longa, erguer o crucifixo, o crucifixo a esgotar-se |
| Grave | raro, com consequências | o motor forte a meio ou mais, e desce devagar | morte, perder o crucifixo, pedra que se parte junto à personagem; nos picos letais, a morte começa com uma picada |
| Contínuo | enquanto dura um estado | baixo, até 0,4 em cada motor, a pulsar | agarrado, enquanto a personagem afunda; o crucifixo erguido |

Só os momentos graves usam o motor forte a meio ou mais, e a morte é o mais forte nos dois motores e
o mais longo. Nos picos letais, a morte começa com uma picada curta e seca no motor fraco, acima da
da morte, que se sente antes de o motor forte, mais lento, encher. É o único impulso acima da morte,
porque faz parte dela. A aterragem cresce com a altura da queda, desde o tique da aterragem mais
curta que se ouve até ao golpe de uma queda longa: é a mesma altura que escolhe o som. Cresce
devagar nas quedas curtas dos saltos de todos os dias e depressa perto da queda longa, para que só
esta chegue ao motor forte. Cada toque para se soltar começa a 80 % e fica mais firme à medida que a
personagem se aproxima de se soltar. É o tique mais forte, porque vem por cima da vibração contínua
do agarrão, que esconde um tique leve, e não passa da morte no motor fraco. A dez toques por
segundo, cada toque acaba antes do seguinte, pelo que os toques se sentem separados. Os golpes e os
momentos graves descem até zero na parte final da sua duração, como uma pancada que se apaga, em
vez de pararem de repente.

A vibração contínua pulsa, para não se tornar um zumbido liso. Começa num nível que ainda se sente,
porque um motor pedido muito baixo mal roda. A do agarrão corre sobretudo no motor forte e cresce
enquanto a personagem afunda. A do crucifixo corre no motor fraco e cresce durante o aviso de que o
crucifixo vai baixar, ao mesmo tempo que a luz pulsa. Se a carga se esgotar, a vibração do
crucifixo dá lugar a um impulso que desce até zero ao longo de meio segundo, em vez de parar de
repente, e assim o bloqueio sente-se sempre; largado antes, o crucifixo baixa sem impulso. Cada vez
que algo que o crucifixo empurra entra na luz dele, como um cão que corre para a personagem, vibra uma pancada curta no motor
fraco, por cima da vibração contínua. Vários a entrar no mesmo instante dão uma só pancada, e o
desbloqueador de um portão, que já não responde ao crucifixo, não dá nenhuma. A
morte baixa o crucifixo, e o que ele faz já não vibra. Um impulso faz
a vibração contínua descer a 30 % só nos motores que ele usa, para que se sinta por cima dela, e ela
volta a subir à medida que o impulso desce. Assim, os toques para se soltar, só no motor fraco, não
escondem o afundar. Quando dois impulsos se juntam, cada motor fica no mais forte, sem os somar. A
libertação e a morte acabam a vibração contínua do agarrão; o crucifixo baixado e a morte acabam a
do crucifixo.

Só vibra o último comando usado, e nenhum enquanto se joga com o teclado. O comando em uso passa de
um nível para o seguinte. A pausa e sair da janela do jogo param a vibração de imediato e descartam os
impulsos. A vibração contínua volta quando o jogo continua, porque o estado continua. Sair do nível
para tudo.

Nas opções, Vibration regula a força de 0 a 100 %, e 0 desliga-a. Cada mudança do slider toca a
vibração de um golpe no último comando usado, mesmo que o slider se mude com o rato, para o jogador
sentir a força que escolhe. Se o slider for arrastado com o rato, toca uma vez, quando é largado.
Constant vibration desliga só a vibração contínua, para quem aceita os impulsos mas não um zumbido
prolongado. Os momentos têm também imagem ou som. O aviso de que o crucifixo vai baixar vê-se na luz
dele, que pulsa, e ouve-se no som, que treme com ela (ver "Crucifixo").

No jogo exportado, a vibração depende de uma definição do projeto: Project Settings › Editor ›
Export › Convert Text Resources To Binary está desligada (#284, `test_export_settings.gd`). A 20/11,
com ela ligada, o `.exe` só vibrava nos menus: os 18 impulsos que o `rumble_stats.gd` cria como
valores por defeito chegavam vazios ao jogo exportado (o salto, o golpe e a morte saíam `null` num
build de diagnóstico), e com ela desligada chegaram. O motivo exato da perda na conversão é uma
inferência nossa. O custo é o jogo exportado levar as cenas e os recursos em texto, maiores e mais
lentos de carregar, ainda por medir. A alternativa, que não mexe no projeto todo, é gravar os 18
impulsos no próprio `rumble_stats.tres`. Fica a decisão do grupo.

Os valores estão em `rumble_stats.tres` (`Projeto/scenes/others/feedback/`), agrupados no Inspector
pelos degraus. Cada impulso tem o motor fraco e o forte, de 0 a 1, a duração e a parte final em que
desce até zero (Fade, de 0 a 1). São valores de referência, a afinar com um comando com motores:

| Campo no Inspector | Fraco | Forte | Duração | Fade | O momento |
|---|---|---|---|---|---|
| Jump | 0,2 | 0,4 | 0,1 s | 0,5 | um salto, do chão ou de uma parede: um baque curto, que desce na segunda metade |
| Landing | 0,15 | 0,3 | 0,08 s | 0,5 | a aterragem mais curta que se ouve, um baque mais leve do que o salto; uma queda mais longa aterra mais forte, até Hard Landing, ao longo de Landing Growth |
| Head Bump | 0,4 | 0,3 | 0,08 s | 0,5 | a cabeça no teto |
| On Wall | 0,25 | 0,25 | 0,07 s | 0,5 | encostar a uma parede |
| Struggle | 0,7 | 0 | 0,08 s | 0 | cada toque no Salto para se soltar: 80 % sem progresso (Struggle Start Share), 100 % perto de se soltar |
| Crucifix Struck | 0,5 | 0 | 0,08 s | 0 | algo que o crucifixo empurra entra na luz dele, como um cão; vem por cima da vibração contínua, por isso fica acima dos tiques do movimento |
| Hit | 0,5 | 0,45 | 0,16 s | 0,8 | um golpe de um demónio ou de um perigo; é também a amostra das opções; nenhum tique chega ao seu motor forte, nem na força nem no total ao longo do impulso, para o golpe de um demónio ou de um perigo pesar sempre mais do que um movimento |
| Grab | 0,3 | 0,35 | 0,2 s | 0,7 | o agarrão, logo a seguir ao golpe que o inicia |
| Break Free | 0,45 | 0,15 | 0,12 s | 0,6 | a libertação |
| Hard Landing | 0,35 | 0,45 | 0,16 s | 0,8 | a aterragem depois de uma queda longa, o topo das aterragens |
| Crucifix Raised | 0,4 | 0,1 | 0,12 s | 0,6 | erguer o crucifixo |
| Crucifix Ran Out | 0,5 | 0,15 | 0,5 s | 1 | o uso do crucifixo esgota-se com o botão premido: desce até zero ao longo de todo o meio segundo, no lugar da vibração contínua |
| Death | 0,7 | 1 | 0,6 s | 0,9 | a morte, o mais forte nos dois motores e o mais longo |
| Spike Death | 1 | 0 | 0,06 s | 0 | a morte nos picos letais, por cima da Death: uma picada curta no motor fraco, que se sente antes de o motor forte encher |
| Crucifix Lost | 0,35 | 0,75 | 0,45 s | 0,85 | perder o crucifixo, de vez |
| Rock | 0,3 | 0,7 | 0,3 s | 0,8 | uma pedra que se parte junto à personagem; mais longe, enfraquece na mesma proporção do trauma do tremor, até ao Rock Reach |

Landing Growth (2, de 1 a 4) diz como a aterragem cresce de Landing para Hard Landing com a altura
da queda: a 1, em linha reta; acima de 1, devagar nas quedas curtas e depressa perto da queda longa.

A vibração contínua tem os níveis completos, a parte com que começa e a pulsação:

| Campo no Inspector | Fraco | Forte | Começa em | Pulsação | O estado |
|---|---|---|---|---|---|
| Grab Sink | 0,2 | 0,4 | 60 % | 2 por segundo, desce 50 % | agarrado: 60 % no agarrão, 100 % à beira da morte |
| Crucifix Held | 0,35 | 0 | 60 % | 3 por segundo, desce 40 % | o crucifixo erguido: cresce até 100 % durante o aviso de que vai baixar (Warning Time, no `crucifix_stats.tres`) |

A descida da vibração contínua sob um impulso (30 %) está no nó `ControllerRumble` da cena da
câmara, no campo Sustain Duck Share.

## Fundo em camadas

O fundo de cada nível é formado por camadas a distâncias diferentes da câmara. Quanto mais distante a
camada, mais devagar se desloca no ecrã (efeito de parallax), o que dá profundidade ao cenário sem
desenhos adicionais. Na sala de teste, a camada distante desloca-se 0,25 px por cada pixel que a
câmara percorre e cobre o ecrã em qualquer ponto da sala, tanto nos ecrãs 16:9 como nos mais altos
(16:10 e 4:3). Num ecrã mais largo, a imagem é a de 16:9.

O fundo de cada nível parte do modelo `scenes/levels/background/level_background.tscn`, que já contém as quatro
camadas previstas, da mais distante para a mais próxima:

| Camada | Scroll Scale | Conteúdo | Cobertura do ecrã (Cover) |
|---|---|---|---|
| Far | 0,25 | uma imagem: as paredes da gruta, o céu | FIT: a imagem é ampliada o necessário para cobrir o ecrã em todo o nível; REPEAT, se tiver sido pintada para se repetir sem costura |
| Middle | 0,5 | peças soltas: rochas, torres | NONE: cada peça fica onde for colocada |
| Near | 0,75 | peças soltas, entre a camada intermédia e o plano de jogo | NONE |
| Front | 1,2 | peças escuras e desfocadas, à frente da personagem | NONE; é desenhada por cima do plano de jogo |

A Scroll Scale é a fração do movimento da câmara que a camada acompanha: com 1, a camada move-se com
o plano de jogo; com 0, fica parada no ecrã; acima de 1, passa mais depressa, como o que está mais
perto da câmara. Muda-se no Inspector de cada camada, também com o jogo a correr, no separador
Remote.

As imagens do cenário pintam-se em cinzentos. Cada camada tem a sua rampa de cor (campo Ramp), que
substitui os cinzentos pelas cores do nível: o quase branco toma a cor da ponta esquerda da rampa e
o quase preto a da ponta direita. As camadas mais distantes levam rampas mais escuras e menos
saturadas. Uma rampa é uma faixa PNG de 256 × 1 px, clara à esquerda e preta à direita, como a arte
as pinta, ou um GradientTexture1D com as cores do nível; uma rampa desenhada ao contrário, preta à
esquerda, usa-se com a opção Reverse Ramp. O Modulate de uma camada
ou de uma peça continua a tingir o resultado, o que permite, por exemplo, escurecer uma camada
distante. Uma peça pintada a cores fica numa camada sem rampa, ou com um material próprio, que a
camada respeita.

Para acrescentar arte nova ao fundo:

1. Exportar o PNG em cinzentos, com fundo transparente, para `Projeto/assets/sprites/backgrounds/`.
2. Abrir o fundo do nível, na pasta do nível. Um nível novo cria o seu com Scene › New Inherited
   Scene a partir de `Projeto/scenes/levels/background/level_background.tscn`, guarda-o na sua pasta
   e coloca-o como primeiro nó da cena do nível, para ficar atrás de tudo; a sala de teste usa
   `test_room/test_room_background.tscn`.
3. Arrastar o PNG para a camada da sua distância, onde passa a ser um Sprite2D.
4. Escolher a rampa da camada no campo Ramp.
5. Correr a cena do nível com F6 e confirmar a posição e as cores.

Uma peça solta aparece no centro do ecrã, quando a câmara está centrada num ponto P do nível, se
estiver colocada na sua camada na posição P × s + meio ecrã × (1 − s), em que s é a Scroll Scale da
camada; no ecrã de 1920 × 1080, meio ecrã é (960, 540). Por exemplo, numa camada a 0,5, uma torre que
deva aparecer com a câmara centrada em x = 4000 coloca-se em x = 4000 × 0,5 + 960 × 0,5 = 2480. O
editor mostra as camadas sem este deslocamento, pelo que a posição final se confirma a jogar.

No nível 1 com iluminação, o fundo vivo desenha as rochas das camadas Far, Mid e Near (`Backdrop`
do `level1.tscn`) com materiais próprios, que trazem a luz e o fogo, em vez dos da camada. Uma rocha
nova nessas camadas recebe-os sozinha: nas camadas Far e Mid, uma rocha de pé que assente em rocha do nível ganha
chamas ao pé, e uma pendurada fica sem elas (ver "Fogos do nível 1 e fundo vivo").

## Afinação do movimento

Os valores do movimento estão reunidos no ficheiro `player_movement_stats.tres`, na pasta
`scenes/characters/player/` do projeto Godot (`Projeto/scenes/characters/player/` no repositório). Abre-se no painel FileSystem
do Godot e edita-se no Inspector. As alterações aplicam-se à personagem em todas as cenas.

| Campo no Inspector | Valor atual | O que controla |
|---|---|---|
| Max Run Speed | 600 px/s | a velocidade horizontal |
| Time To Max Speed | 0,18 s | o tempo de aceleração |
| Time To Stop | 0,15 s | o tempo de travagem e, por consequência, o deslize |
| Air Control | 0,7 | a fração da aceleração e da travagem do chão que se mantém no ar (1: igual ao chão; 0: nenhuma, e empurrar para o lado oposto deixa de soltar a personagem de uma parede) |
| Fall Gravity | 6600 px/s² | a aceleração da queda |
| Max Fall Speed | 1400 px/s | a velocidade máxima de queda |
| Jump Height | 240 px | a altura do salto completo |
| Time To Peak | 0,45 s | o tempo até ao ponto mais alto do salto |
| Min Jump Height | 80 px | a altura do salto mínimo; um toque sobe alguns px acima deste valor |
| Coyote Time | 0,1 s | o tempo, depois de sair de uma plataforma sem saltar ou de largar uma parede, durante o qual o salto ainda é aceite (0 desliga) |
| Jump Buffer Time | 0,1 s | o tempo durante o qual um salto pedido no ar fica guardado à espera de ser possível (0 desliga) |
| Ledge Assist Height | 16 px | quanto abaixo do topo de um degrau podem ficar os pés para a personagem subir para ele, ao cair contra a parede dele, a andar para ele ou só encostada; só nas paredes do nível, nunca num demónio nem numa plataforma de sentido único (0 desliga) |
| Wall Slide Speed | 350 px/s | a velocidade máxima de descida no deslize; a subida ao longo da parede não é travada |
| Wall Jump Lock Time | 0,2 s | o tempo, depois de um salto da parede, durante o qual a corrida não responde; com os valores antigos do movimento, 0,15 s ou menos deixava subir uma parede isolada, e com os atuais esse limite ainda não foi medido |

Os valores do crucifixo estão no ficheiro `crucifix_stats.tres`, na pasta `scenes/characters/crucifix/`, e editam-se
da mesma forma. O Speed Multiplier e o Repel Radius aplicam-se de imediato, também com o jogo a
correr, quando são mudados no separador Remote do editor; os restantes valores são lidos sempre que
são usados.

| Campo no Inspector | Valor atual | O que controla |
|---|---|---|
| Speed Multiplier | 0,25 | a fração da velocidade máxima que se mantém com o crucifixo erguido |
| Raise Buffer Time | 0,1 s | o tempo durante o qual um toque fica guardado enquanto o crucifixo não se pode erguer, como antes de aterrar ou no fim da espera (0 desliga) |
| Max Use Time | 5 s | a carga: o tempo máximo erguido a partir da carga cheia; cada segundo erguido gasta um segundo |
| Cooldown Time | 15 s | o tempo que a carga leva a encher de vazia a cheia com o crucifixo em baixo (cada segundo gasto volta em 3 s); se a carga acabar, o crucifixo fica bloqueado este tempo |
| Min Down Time | 0,35 s | o tempo mínimo em baixo depois de baixar com carga: toques rápidos erguem-no no máximo uma vez a cada 22 frames, menos de três vezes por segundo, o limite da WCAG 2.3.1 para a luz não piscar; um toque dado neste tempo fica guardado até ele acabar |
| Repel Radius | 200 px | a distância à qual os demónios, as almas perdidas e o vómito dos gulosos são afastados, e o alcance da luz |
| Repel Force | 15000 | a força com que são empurrados para fora desse raio: cada um vai a Repel Force ÷ o seu peso (Weight), em px/s; um cão normal, de peso 10, a 1500 px/s |
| Warning Time | 1,5 s | o fim de cada uso em que a luz, o som e a vibração avisam que o crucifixo vai baixar (0 desliga o aviso) |
| Warning Pulse Rate | 2 por segundo | quantas vezes por segundo a luz pulsa durante o aviso; no máximo 3, o limite para quem tem epilepsia fotossensível |
| Warning Dim Depth | 0,6 | quanto a luz desce no fundo da última pulsação, no instante em que o crucifixo baixa (a 0,6, fica com 40 % do brilho); as pulsações anteriores descem menos |

Os valores dos SP estão no ficheiro `soul_points_stats.tres`, na pasta `scenes/characters/player/`. O Max SP e o Low
Threshold aplicam-se de imediato, também com o jogo a correr, quando são mudados no separador
Remote; os restantes valores são lidos sempre que são usados.

| Campo no Inspector | Valor atual | O que controla |
|---|---|---|
| Max SP | 100 SP | o máximo; a cura e a regeneração param aqui |
| Low Threshold | 25 SP | o valor a partir do qual, inclusive, a personagem fica com o SP baixo |
| Regen Delay | 2 s | a pausa da regeneração depois de cada golpe (0: sem pausa) |
| Regen Start Per Second | 1,5 SP/s | a velocidade da regeneração quando recomeça |
| Regen Top Per Second | 6 SP/s | a velocidade que a regeneração atinge no fim da subida e mantém depois |
| Regen Ramp Time | 5 s | a duração da subida de uma velocidade à outra (0: começa logo na mais alta) |

## Referências

- Game Accessibility Guidelines. (s.d.-a). *Avoid / provide alternatives to requiring buttons to be
  held down*. https://gameaccessibilityguidelines.com/avoid-provide-alternatives-to-requiring-buttons-to-be-held-down/
- Game Accessibility Guidelines. (s.d.-b). *Ensure controls are as simple as possible, or provide a
  simpler alternative*. https://gameaccessibilityguidelines.com/ensure-controls-are-as-simple-as-possible-or-provide-a-simpler-alternative/
- Keren, I. (2015, 11 de maio). *Scroll Back: The Theory and Practice of Cameras in Side-Scrollers*.
  Game Developer. https://www.gamedeveloper.com/design/scroll-back-the-theory-and-practice-of-cameras-in-side-scrollers
- Nystrom, R. (2014). *Game Programming Patterns*. Edição de autor.
  https://gameprogrammingpatterns.com/
- Pittman, K. (2016). *Math for Game Programmers: Building A Better Jump*. Game Developers
  Conference. https://www.gdcvault.com/play/1023559/Math-for-Game-Programmers-Building
- Reynolds, C. W. (1987). Flocks, herds and schools: A distributed behavioral model. *ACM SIGGRAPH
  Computer Graphics*, *21*(4), 25–34. https://doi.org/10.1145/37402.37406

## Para quem programa

### Estrutura

```
.                      raiz do repositório
├── LICENSE
├── README.md
└── Projeto/           raiz do projeto Godot
    ├── project.godot
    ├── main.tscn      cena principal: menus, pausa e o nível em jogo (script main.gd)
    ├── default_bus_layout.tres   buses de áudio
    ├── addons/        plugins de terceiros: o Dialogue Manager, que dá as falas
    ├── assets/        arte e som
    │   ├── audio/       som, por tipo: os efeitos sonoros em sfx/ e os ambientes em ambience/
    │   ├── fonts/       tipos de letra: a Cinzel (menus e avisos), a Cinzel Decorative (título), a IM FELL English (falas), a Atkinson Hyperlegible Next (respostas das falas) e a Tinos (reserva), com as suas licenças
    │   ├── sprites/     uma pasta por grupo: player/, demon_lust/, environment/, backgrounds/, ramps/ e menu/ (a arte dos menus)
    │   └── ui/          imagens da interface: os ícones dos botões do comando nos avisos (prompts/)
    ├── dialogue/      as falas, um ficheiro .dialogue por nível
    ├── scenes/        cenas, scripts e ficheiros de dados, por tipo e, dentro de cada tipo, por sistema
    │   ├── autoload/    serviços globais: as opções do jogador (Settings), o registo moral (Moral), o progresso do jogo (GameState), as estatísticas da partida (RunStats), as tentações (Offers, em offers/, com o ritmo das ofertas por mortes), o último aparelho usado, teclado ou comando (LastDevice), a gravação e os perfis de controlos
    │   ├── characters/  a personagem (player/), o crucifixo (crucifix/), os demónios (demon/, com os estados em states/, e os que falam, Velvet e Asmodeu) e os componentes que mais de um sistema usa (components/)
    │   ├── levels/      uma pasta por nível: a sala de teste (test_room/), a sala de treino (gym/) e o nível 1 (lust/, com os construtores e os mapas em texto em builders/); na raiz, as peças e os scripts comuns, o fundo de que os níveis partem (background/), a abertura de um nível (opening/), a lição do crucifixo (crucifix_lesson/), a do mapa (map_lesson/) e o homem a falar sozinho, que as três usam (solo_talk/)
    │   ├── objects/     peças com comportamento: portões (gates/), plataformas (platforms/) e armadilhas (traps/)
    │   ├── others/      câmara (camera/), atividade fora do ecrã (activity/, o ActivityTracker, que adormece o que está parado longe do ecrã), som ambiente (ambience/, as camadas de sons soltos, os fundos e as brasas que o vento leva), depuração (debug/), resposta aos impactos (feedback/), o pré-aquecimento dos shaders (shader_warmup/), os fogos do nível 1 (fire_scatter/, a colocação; fire_field/, a luz no terreno, e backdrop_fires/, o fundo vivo, com os seus shaders), o preto que tapa os caminhos onde o homem não está (path_cover/, com o comando que divide os níveis em troços), os outros shaders (shaders/) e conjuntos de tiles (tilesets/)
    │   └── screens/     menus, ecrã das opções, o balão de diálogo, o ecrã do nome (name_entry/), indicador de gravação, a barra de alma (soul_hud/), o mapa do nível, o minimapa e o mapa grande (level_map/) e os créditos (credits/)
    ├── tests/         testes automáticos (test_*.gd), que correm sem janela
    │   ├── launchers/ abrem o jogo num ponto escolhido, para ver à mão (por agora, o fim da fase 2)
    │   ├── measures/  medições, que imprimem números em vez de verificar resultados
    │   ├── support/   preparação comum aos testes
    │   └── tools/     ferramentas que geram ficheiros a partir dos originais (células da personagem, LICENSES.txt)
    └── themes/        o tema comum da interface (ui_theme.tres)
```

O projeto segue a estrutura de pastas das aulas de Conceção e Desenvolvimento de Jogos (CDJ): a
arte e o som em `assets/`, as cenas e os scripts em `scenes/` e o tema da interface em `themes/`.
Dentro de `scenes/`, as pastas dividem-se por tipo e, em cada tipo, por sistema. Cada pasta de
sistema reúne a cena, os scripts e os ficheiros de dados (`.tres`) de uma parte do jogo, que se
encontram assim num único local, como recomenda a documentação do Godot
([Project organization](https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html)).
A arte é uma exceção: fica em `assets/`, separada das cenas que a usam, como pede a estrutura de CDJ.
Os shaders e os conjuntos de tiles são outra: ficam juntos em `scenes/others/`, por tipo, porque
servem várias partes do jogo e é por tipo que se procuram.

Para que a organização se mantenha à medida que o jogo cresce, seguem-se oito regras:

- Um sistema novo, como um demónio ou um menu, recebe a sua pasta dentro do tipo a que pertence, e
  um nível novo recebe a sua em `scenes/levels/`. As peças que qualquer nível pode usar ficam na
  raiz de `scenes/levels/`.
- `scenes/characters/components/` recebe apenas o que dois ou mais sistemas usam; o resto fica na
  pasta do sistema a que pertence.
- O que é global e não pertence a nenhum sistema, como o estado do jogo, as opções gravadas ou a
  gravação, fica em `scenes/autoload/`.
- Os shaders ficam em `scenes/others/shaders/` e os conjuntos de tiles em
  `scenes/others/tilesets/`, mesmo os que só um sistema usa. Os dos fogos do nível 1 são a exceção:
  ficam nas pastas `fire_field/` e `backdrop_fires/`, junto do componente que os afina.
- O som também se divide por tipo: os efeitos sonoros ficam em `assets/audio/sfx/`, os ambientes
  em `assets/audio/ambience/` (os sons soltos do vento em `wind/`, uma pasta por categoria) e os
  sons de coisas do mundo em `assets/audio/textures/`, uma pasta por coisa (o fogo em `fire/`, com
  o ciclo à raiz e os estalos em `crackles/`), e a música terá uma pasta sua ao lado destas.
- O que não faz parte do jogo fica em pastas à parte: os construtores de um nível, com os mapas em
  texto de que partem, em `builders/`, dentro da pasta do nível; em `tests/`, as medições em
  `measures/`, os lançadores em `launchers/` e as ferramentas que geram assets em `tools/`.
- Os nomes de pastas e de ficheiros usam minúsculas e `_` (snake_case). O sistema de ficheiros do
  jogo exportado (o PCK) distingue maiúsculas, mesmo num jogo exportado em Windows, cujo editor não
  as distingue: um caminho que só difere nelas funciona no editor e falha no jogo exportado (secção
  Case sensitivity da mesma página da documentação). Por agora há uma exceção, as cenas antigas
  do nível 1 (`LustLevel_*.tscn`).
- Um sistema não acede ao interior de outro: comunica por sinais ou por uma referência atribuída no
  Inspector, nunca por um caminho na árvore de nós.

Os ficheiros movem-se e renomeiam-se no painel FileSystem do editor, que atualiza as referências
entre cenas e recursos; no fim, uma pesquisa pelo caminho antigo em todo o projeto confirma que
nenhum script, incluindo os testes, ficou a apontar para ele.

A pasta `tests/` e as pastas `builders/` ficam à parte, e a exportação exclui-as com um filtro por
pasta (`tests/*` e `*/builders/*`). Os jogos exportados vão para `export/`, na raiz do repositório,
fora do projeto Godot e do git. Os ficheiros com `_prototype` no nome também ficam fora da
exportação (filtro `*_prototype*`): o nome marca um asset provisório, que se pode usar no editor e
não se publica. Nenhum ficheiro do repositório tem hoje esse nome; os assets que este README chama
provisórios, como as formas e os bips dos demónios, vão no jogo exportado. O
`test_build_settings.gd` verifica os filtros do preset «Windows Desktop», a feature tag da versão
do itch.io e que nenhum recurso de que o jogo depende (a cena principal, os autoloads e o que eles
carregam) cai num filtro de exclusão, o que deixaria o jogo exportado sem esse recurso.

A passagem para esta estrutura fez-se por script, em três commits. Em Windows, o git não distingue
maiúsculas (`core.ignorecase`), e o `git add` não vê uma mudança que só as troca. Por isso, o
primeiro commit tirou as cenas de `Lust/` antes de a pasta passar a `lust/`, e o nome antigo do
`Passadeira.png` saiu do índice (`git rm --cached`) antes de o ficheiro passar a `passadeira.png`.
O terceiro commit separou o que o segundo deixara misturado: os shaders, a sala de teste, os efeitos
sonoros, os construtores e as medições. Os dois primeiros mudaram de pasta 199 ficheiros, com os
seus `.import` e `.uid`, e passaram 415 referências para os caminhos novos; o terceiro passou 40
ficheiros para outra pasta, deu nome novo a um e atualizou 60 referências. Os testes deram os mesmos resultados antes e depois de cada mudança,
teste a teste, nenhuma cena ou recurso ficou a apontar para um caminho antigo, e o projeto importa
sem erros num clone novo.

Para um nível aparecer no New Game, acrescenta-se à lista Levels do Main, no Inspector do `main.tscn`
(Add Element › New LevelEntry, com o título e a cena). A ordem da lista é a dos botões. Um elemento
deixado vazio, ou sem cena, fica fora do menu, com um aviso no Output. Um elemento com In Menu
desligado também fica fora do menu, sem aviso, mas continua na lista, e voltar a ligá-lo devolve-lhe
o botão. É o caso das salas feitas para o desenvolvimento: a sala de teste, o blockout antigo do
nível 1 e a sala de treino. Assim, quem joga não as encontra, e o grupo continua a abri-las com F6.
O `test_main_flow.gd` verifica que as três continuam na lista, fora do menu, e que o nível 1 está nele.
Com um só nível no menu, como agora, o New Game começa-o logo, sem mostrar a lista; com dois ou
mais, mostra a lista. Os níveis 2 e 3 (Level 2: Gluttony e Level 3: Greed) estão na lista, fora do
menu e com Continues Run ligado: não se escolhem no New Game, chega-se a eles pelo fim do nível
anterior, e o título de cada um aparece nos slots do Load. Por agora são cenas provisórias, só com
chão, paredes, o nome do nível escrito, a personagem, a câmara e a saída
(`scenes/levels/gluttony/level2.tscn` e `scenes/levels/greed/level3.tscn`).

O nó raiz de cada nível tem o script `scenes/levels/level.gd` (`Level`), com a personagem do nível no campo
Player do Inspector. Quando a personagem morre, este script espera 0,7 s, para que a morte se veja,
escurece o ecrã até ao preto nos últimos 0,3 s e recomeça o nível: no jogo, o Main troca-o por uma cópia nova da
mesma cena; aberto com F6, o nível recarrega-se a si próprio. Uma cópia nova repõe a personagem, os
demónios e a câmara como no início, sem que cada sistema precise de código para se repor. Um nível
sem este script não recomeça. Nas silvas, a espera começa depois do congelamento de 0,1 s.

Passados 0,15 s, o salto encurta a espera: o ecrã escurece logo, em 0,3 s, pelo que a troca mais
cedo continua aos 0,45 s. O preto é puro, sem o tom do nível. O escurecer cresce com o quadrado do
tempo (Fade Ease = 2): começa ténue, enquanto a morte ainda se vê, e fecha com firmeza. A troca faz-se com o ecrã
já escuro, porque recomeçar o nível 1 custa cerca de 0,5 s: 41 ms a instanciar, 43 ms a juntar à
árvore e um frame de cerca de 410 ms a seguir, a maior parte nos tiles (5 rondas,
`tests/measures/measure_restart.gd`). A cópia nova abre com o ecrã escuro e clareia em 0,35 s, ao contrário do
escurecer: quase tudo de uma vez e o resto devagar. A personagem joga-se desde o primeiro frame, pelo
que o clarear não atrasa o regresso ao jogo. Avança no máximo 0,05 s por frame, para que esse primeiro frame longo não salte o clarear. Os
tempos estão no Inspector do nível (Restart Delay, Skip After) e em
`scenes/levels/death_iris_stats.tres` (o escurecer). Fica no código, desligada por omissão (Iris),
uma íris que fecha sobre o corpo e abre sobre a personagem. Testes: `test_level_restart.gd` e
`test_death_iris.gd`.

A entrada num nível a partir do menu (New Game, Continue ou Load) e cada troca de fase fazem-se
atrás do preto. O renderer Compatibility compila cada shader no primeiro frame em que o desenha, e
esse frame fica parado enquanto compila. Por isso, o ecrã escurece primeiro, e o nível só é criado
depois de um frame já desenhado a preto. A seguir, o nó `ShaderWarmup`
(`scenes/others/shader_warmup/`) desenha uma vez o nível inteiro, fora do ecrã e em ponto pequeno,
e, ao lado, os efeitos que só aparecem em certos momentos (o relâmpago, o pó onde a personagem e os
cães tocam no chão, a luz do crucifixo, a íris da morte, entre outros), cada um como o jogo o
desenha, com luz ou sem ela. A lista desses efeitos está em `effects.tres`. Durante a espera, o
nível fica parado, para que o frame longo não lhe chegue. Do clique até o nível aparecer, o menu
deixa de responder ao teclado, ao comando e ao rato, e um segundo pedido para entrar num nível é
ignorado. Se a janela perder o foco durante a espera, o jogo entra em pausa logo que o nível
aparece, como durante o jogo (opção Pause when unfocused, ver "Menus, pausa e opções"). Num jogo
novo, o save grava-se logo que o ecrã fica preto, com o nível já criado; se o jogador fechar a
janela antes disso, o save que ia ser substituído fica como estava.

Medido com o `measure_shader_warmup.gd` (nível 1, sem cache de shaders, uma execução antes e duas
depois, 2026-12-03), numa NVIDIA GeForce RTX 5090 Laptop (driver 621.14), em janela de 1280 × 720.
Os tempos de compilação dependem da placa gráfica e do driver. Antes, a entrada deixava à vista um
frame parado de 2,7 s, e a primeira volta ao percurso tinha 4 frames de 18 a 88 ms nos sítios onde
um efeito aparecia pela primeira vez. Agora, o frame longo (3,0 e 3,1 s) fica atrás do preto, e
nenhum frame do percurso compila um shader. O pior frame do percurso foi de 11 ms numa execução e
de 32 ms na outra, ambos sem compilar. O percurso medido não tem perseguições nem mortes: os efeitos
que só aparecem nesses momentos ficam fora desta medida. Do clique ao nível em movimento, à vista,
passavam cerca de 3,6 s, contra cerca de 2,7 s antes, quase todos de frame parado. Os 0,9 s a mais
vinham do escurecer e do clarear, de 0,25 s cada, e de compilar atrás do preto os shaders que antes
só compilavam no percurso. Na entrada, o pior frame à vista foi de 47 ms numa execução e de 24 ms na
outra, também sem compilar. Estes números são anteriores à passagem do menu de 1 s, 0,8 s e 1 s
(#354). Desde então, a montagem do nível e o pré-aquecimento correm durante o preto parado. Medida
de novo a 2026-12-05, pela passagem do menu (duas execuções, mesma máquina e mesmo método): o ecrã
fica preto, com o nível já criado, 1,6 e 1,7 s depois do clique; o preto parado dura 3,3 e 3,8 s,
mais do que os 0,8 s da espera, pelas razões dos dois parágrafos seguintes; o nível fica à vista e em
movimento 5,9 e 6,3 s depois do clique. O pior frame à vista na entrada foi de 23 e 16 ms, sem
compilar. Os frames do percurso dessas execuções não se comparam com os de 2026-12-03: tiveram
frames de 73 a 77 ms sem compilar nenhum shader, e outros processos do Godot podiam estar a correr na
máquina ao mesmo tempo.

Medida outra vez no mesmo dia, para saber quanto pesa a cache de shaders (uma execução sem cache e
três com ela; em duas destas correu outro processo do Godot, sem diferença na entrada). Sem cache,
o nível fica à vista 5,5 s depois do clique, com um frame parado de 2,9 s atrás do preto. Com cache,
nenhum shader é compilado: o nível fica à vista ao fim de 4,7 a 4,8 s, com um frame parado de 2,1 a
2,3 s. A cache poupa, portanto, 0,7 a 0,8 s, quase todos no desenho do frame parado, que leva
832 ms sem cache e 25 a 63 ms com ela. O resto do frame, 2,1 a 2,2 s antes do desenho, não vem dos
shaders: com o pré-aquecimento desligado, dura o mesmo. É o tempo de montar o nível, que a cache de
shaders não evita e que ainda não foi decomposto. Nas três execuções sem outros processos, o pior
frame do percurso ficou entre 23 e 38 ms, sem compilar, e os de 33 a 38 ms repetem-se no mesmo ponto
da segunda volta em duas delas; nas outras duas, foi de 50 e 63 ms.

Estas medidas mostraram também que o nível acordava cerca de 0,5 s depois de o frame parado acabar,
embora este durasse mais do que os 0,8 s da espera. A espera contava-se em tempo de jogo, e o motor
avança, em cada frame, 8 passos de física no máximo (`max_physics_steps_per_frame`, 8 neste
projeto): o `measure_shader_warmup.gd` mediu 126 a 142 ms de tempo de jogo no frame parado e no
seguinte, com 8 passos de física cada, num frame parado de 2,0 a 2,2 s reais. A espera passou a
contar-se em tempo real, desde o primeiro frame preto, antes de o nível ser criado, e só se lê
depois de um frame desenhado com o nível, para incluir o frame parado. O `test_wake_hold.gd`
verifica-o sem pré-aquecimento, que sem janela não corre; com ele, verificam-no as medidas
seguintes. Em quatro execuções depois da correção,
com cache e sem outros processos, o nível acorda logo a seguir ao frame parado e fica à vista 4,1 e
4,2 s depois do clique com o pré-aquecimento (antes da correção, 4,7 a 4,8 s), e 4,0 e 4,1 s sem
ele (antes, 4,7 s). O pior frame do percurso foi de 24 ms numa execução e de 61 a 66 ms nas outras
três: um só frame em cada, em pontos diferentes, sem compilar e quase todo antes do processamento
(43 a 48 ms). Os de 33 a 38 ms do ponto 20 da segunda volta não se repetiram. Uns e outros estão por
explicar.

O primeiro levantar do crucifixo compilava um shader a meio do jogo (#375). Medido a 2026-12-07 sem
cache de shaders, com o `measure_shader_warmup.gd`, que no fim emite o sinal de levantar o crucifixo e
tira 10 SP:
esse frame levou 13,7 ms à vista e compilou a variante das partículas sem luz com o material
predefinido (`Canvas/6bb7c9a2`), que o pré-aquecimento não cobria; os frames à volta levaram 1 a
2 ms. A lista do pré-aquecimento ganhou essas partículas (Unlit Particles, no `effects.tres`), e a
variante passou a compilar-se no arranque, atrás do preto. Na mesma medida, depois da correção, o
pior frame dessa fase foi de 11,7 ms, sem compilar nada; a medida ainda não dividia esse frame, e a
causa ficou por explicar. Numa repetição, já com a barra visível por inteiro antes de o crucifixo
subir, o pior frame da fase foi de 8,7 ms, também sem compilar: 4,3 ms a desenhar e 3,8 ms antes do
processamento (os eventos, o passo de física e as reações ao sinal de levantar, que a medida emite
durante o passo de física). Nesta máquina, os 13,7 ms ficavam abaixo dos
16,7 ms de um frame a 60 fps; numa máquina mais lenta, a mesma compilação pode passar desse limite.
O `test_shader_warmup.gd` verifica que a vista sem luz do pré-aquecimento desenha o material de cada
partícula da barra de alma; sem as partículas sem luz na lista, falha.

Sem janela, como nos testes, nada se desenha, e o nível
entra logo que o ecrã fica preto. O pré-aquecimento desliga-se no Inspector do Main (Warm Shaders). Testes: `test_shader_warmup.gd` e
`test_level_entry.gd`.

Cada shader novo tem de ficar classificado, ou o `test_shader_coverage.gd` falha. Dos 41 ficheiros
`.gdshader` (contados pelo teste a 15/12), 30 contam como aquecidos: estão na lista de efeitos ou são
desenhados pelo menu ou pelo nível 1. Dez ficam frios de propósito, cada um com o motivo escrito no
teste. O `stomach_vortex.gdshader`, do estômago, ainda não está em nenhum dos dois grupos, e por isso
o teste falha desde que o estômago entrou no `dev` (issue #391).
O `background_fire_blur` está desligado de vez. O `sink` é substituído pelo `proto_rim` no modo de
luz do jogo. Seis só ligam na página de iluminação da depuração, que não existe no jogo exportado
sem debug. O `bramble_cut_piece` só aparece se as silvas cortarem o homem (`cut_apart`), e no jogo
puxam-no. O `depth_fade` não é usado por nenhuma cena nem script. Se alguém ligar um destes, um teste
falha: este ou o `test_level1_lit.gd`, que fixa as opções da luz. O teste verifica cada ficheiro, mas não cada variante (com luz ou sem ela, retângulo
ou polígono); para as variantes, a prova continua a ser a medida. Também não verifica onde o nível
desenha cada shader: a vista do pré-aquecimento cobre o mundo dentro dos limites dos
`TileMapLayer`, e o que está numa `CanvasLayer`, ou fora desses limites, só compila atrás do preto
se estiver no ecrã à entrada.

Na primeira abertura, o Godot gera a pasta `Projeto/.godot/` com a cache de importação. Esta pasta
não é versionada e pode ser apagada sem perda de trabalho.

Um ficheiro `.dialogue` alterado com o editor fechado, ou trazido por um pull, só chega ao jogo
depois de o editor o importar outra vez: até lá, o jogo e os testes que o carregam leem as falas
antigas. O `test_dialogue_imported.gd` compila o texto de cada ficheiro e compara-o com a
importação, e falha com as linhas que diferem. Abrir o projeto no editor resolve, desde que o texto
compile: com erros, o editor mantém a importação antiga (o `test_dialogue_compiles.gd` indica onde).

### Exportação para Windows

O jogo publicado no itch.io sai do preset «Windows Desktop» (`export_presets.cfg`): x86_64, com o
`.pck` ao lado do executável, e o nome, a empresa e a descrição nos metadados do `.exe`. Exporta-se
para `export/windows/`; o zip publicado leva o `P2D.exe`, o `P2D.pck` e o `LICENSES.txt` (ver
"Testes e medidas").

- **Versão.** A versão do jogo (`application/config/version`, hoje 0.1.0) aparece no canto do menu
  principal e no registo de cada execução, logo no arranque (`O Deus! 0.1.0`), para que um registo
  enviado por um jogador diga de que versão é.
- **Pasta dos dados.** As opções, os saves e os registos ficam em `%APPDATA%\P2D\`, uma pasta de
  nome fixo (ver "Menus, pausa e opções"). Os saves feitos antes desta mudança, em
  `%APPDATA%\Godot\app_userdata\P2D\`, não passam para a pasta nova.
- **Registo.** O jogo exportado escreve o registo em `%APPDATA%\P2D\logs\godot.log`. É a opção do
  Godot ligada por omissão no PC (`debug/file_logging/enable_file_logging`); o
  `test_build_settings.gd` confirma que continua ligada e o caminho.
- **O que fica de fora.** Os testes, os construtores e os assets com `_prototype` no nome (ver
  "Estrutura"). O jogo exportado acaba no nível 1 (ver "Menus, pausa e opções").
- **Ícone.** O `.exe`, a janela e a barra de tarefas usam o ícone do grupo, `assets/icon/o_deus.ico`:
  o demónio e o homem frente a frente, recortados da capa e do banner da página do itch.io, em 7
  tamanhos (16, 24, 32, 48, 64, 128 e 256 px). Cada tamanho tem o seu recorte: até 32 px o recorte
  é mais apertado e os meios-tons mais escuros, para que os dois olhos se leiam a 16 px. A janela
  lê-o de `application/config/windows_native_icon`; o `.exe` também, porque o `application/icon`
  do preset fica vazio e o Godot recorre a essa definição. O `application/config/icon`
  (`o_deus_256.png`) serve o gestor de projetos e as outras plataformas. O Godot só grava no `.exe`
  os seus 6 tamanhos (o de 24 px fica de fora). O `test_windows_icon.gd` confirma os ficheiros e
  os tamanhos; o `test_credits.gd`, que cada ícone é do grupo ou tem crédito.

### Testes e medidas

Os scripts de `Projeto/tests/` correm a partir da raiz do repositório e, exceto os lançadores, sem
janela (`godot` designa o executável do Godot 4.7). Os testes terminam com o código 0 quando passam e 1 quando falham:

```
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_jump_height.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_air_control.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_player_movement_stats.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_coyote_time.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_jump_buffer.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_wall_slide.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_wall_jump.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_ledge_assist.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_gap_by_a_wall.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_fall_past_a_corner.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_jump_signals.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_debug_overlay.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_lighting_debug_page.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_demon_debug_view.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_game_camera.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_camera_window.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_camera_look_ahead.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_camera_vertical.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_landed_signal.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_camera_zones.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_player_input.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_camera_keeps_player_on_screen.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_camera_shake.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_controller_rumble.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_rumble_moments.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_crucifix_warning.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_reveal_rule.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_sight_reveal.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_main_flow.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_pause.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_phase_exit.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_lethal_spikes.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_snag.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_lethal_spikes_art.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_bramble_motion.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_bramble_death.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_bramble_pull.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_bramble_cut.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_death_iris.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_gate.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_camera_cutscene.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_talk_framing.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_talk_turns.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_scene_framing.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_phase2_save_entry.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_fires_seated.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_fire_scatter_rules.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_fire_scatter.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_fire_field.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_propagation_on_demand.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_backdrop_fires.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_backdrop_motion.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_fire_flicker.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_thunder_rooms.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_menu_music_fade.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_asmodeus_appears_in_the_open.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_collapsing_platform.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_platform_sounds.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_lust_phase_2.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_lust_phase_2_route.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_level1.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_level1_route.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_gate_b_shaft.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_big_dog.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_biggest_dog.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_level1_phase3.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_level1_phase3_route.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_level1_escape_loop.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_settings.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_options.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_crucifix.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_crucifix_menus.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_input_profiles.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_controls.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_input_map.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_background_layer.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_soul_points.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_demon.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_demon_target.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_demon_jump.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_demon_path.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_demon_mark.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_demon_sounds.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_ambience_layer.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_ambience_bed.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_ambience_ducking.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_wind_embers.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_sound_emitter.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_vomit_pour_sound.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_gate_sounds.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_glutton_sounds.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_rising_embers.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_hit_boxes.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_knockback.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_stacked_bodies.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_dog_back_bite.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_grab_rules.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_grab_escape.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_crucifix_block.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_sinking_drawing.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_level_restart.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_save_game.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_save_slots.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_save_slots_menu.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_level_chain.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_moral_record.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_run_record.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_deaths_log.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_level_run_stats.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_dialogue_skip.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_asmodeus_portrait.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_dialogue_imported.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_wheel_overflow.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_death_offer_pacer.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_asmodeus_deaths.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_asmodeus.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_velvet_walk.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_lust_asmodeus.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_moral_dialogue.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_gym_hint.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_gym_stations.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_gym.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_gym_dogs.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_activity_tracker.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_demon_activity.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_parallax_activity.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_resources_load.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_packed_array_defaults.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_soul_hud.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_soul_hud_reveal.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_soul_hud_reactions.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_soul_bar_ink.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_lesson_hides_hud.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_map_discovery.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_level_maps.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_level_map.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_minimap.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_map_icons.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_big_map.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_map_lesson.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_stretch_splitter.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_level_stretches.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_path_rule.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_path_cover.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_player_animation.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_player_cross_animations.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/test_footsteps.gd
```

O `test_input_profiles.gd` escreve seis ERROR, das tentativas de atribuir teclas inválidas, todos
esperados. O `test_soul_points.gd` escreve quatro ERROR, das quantidades de dano e de cura
inválidas, também esperados. O `test_moral_record.gd` escreve sete WARNING, de uma tentação
desconhecida (aceite e consultada), de um tom desconhecido, de três tempos de escuta inválidos e
de uma recusa sem proposta, igualmente esperados. O `test_run_record.gd` escreve três WARNING, de mortes sem nível, sem zona e
na fase 0, também esperados. O `test_save_game.gd`, o `test_save_slots.gd` e o
`test_save_slots_menu.gd` criam de propósito gravações danificadas, de uma versão futura e com
campos do tipo errado: cada leitura de um ficheiro danificado dá um ERROR de leitura do Godot, e
cada leitura de uma gravação que o jogo não pode usar dá um WARNING. O `test_save_slots.gd`
escreve ainda dois ERROR, de pedir os slots 0 e 4, que não existem. O `test_player_animation.gd` e o
`test_footsteps.gd` terminam com avisos de instâncias e recursos por libertar (`AudioStreamWAV` e as
suas reproduções): são sons da personagem que ainda tocam quando o teste termina, e não alteram o
resultado.

Todos os scripts de testes e de medidas estendem `tests/support/base_test.gd`, diretamente ou
através de outro ficheiro de suporte. Antes de o autoload `Settings` estar pronto, esse ficheiro
diz-lhe para guardar as opções só em memória, a partir dos valores predefinidos, sem ler nem
escrever o ficheiro de opções do jogador. Assim, os testes dão o mesmo resultado em qualquer
computador, quaisquer que sejam as opções e os controlos escolhidos nele, e nunca alteram as opções
do jogador.

Os testes da personagem estendem `tests/support/player_test.gd`, que reúne a preparação comum:
plataformas, uma personagem com uma cópia própria dos valores do `.tres`, um `PlayerInput` de
substituição que a conduz sem teclas (`tests/support/stand_in_input.gd`), as esperas (pelo chão,
por uma parede, por uma condição ou por um número de passos) e a escrita dos resultados. Esse
ficheiro não é um teste e não se corre sozinho.

Os testes dos menus estendem `tests/support/menu_test.gd`, que cria a cena principal e carrega em
teclas, botões do comando e botões do rato como o jogador, e reúne o acesso aos nós dos menus, ao
foco e à personagem do nível. Usam um ficheiro de opções próprio e terminam com duas verificações:
o botão Quit não foi carregado e o ficheiro de opções do jogador ficou igual (texto e data de
gravação). Um teste que termine antes dessas verificações, por exemplo porque o jogo fechou por si
em vez de usar o fecho substituto do teste, sai com código 1. Sem esta guarda, o Godot sairia com
código 0 e o teste passaria sem ter verificado nada. O caso do ficheiro estragado do `test_settings.gd` escreve um ERROR e um WARNING, ambos
esperados.

O `measure_movement.gd` não verifica resultados: imprime as medidas da secção "Medidas para o
desenho de níveis", com os valores que estiverem no `.tres`. As medidas junto das bordas correm a
partir de 10 pontos de partida, 1 px entre cada um, que cobrem um passo de física à velocidade
máxima, e imprimem o menor e o maior valor.

```
godot --headless --fixed-fps 60 --path Projeto --script res://tests/measures/measure_movement.gd
```

O `measure_crucifix_repel.gd` também não verifica resultados: mede quanto custa, num passo de
física, a lista do que está dentro do raio do crucifixo, com 10, 50 e 200 demónios de substituição,
em chamadas seguidas e no pior caso, e compara esse custo com o limite de 0,05 ms. Com cada número
de demónios, mede também o que somaria comparar essa lista com a do passo anterior, a forma de dizer
`struck` que ficou de fora. Com o crucifixo erguido, mede ainda o seu `_process`, antes do aviso e
durante ele. Os números e as decisões estão em "Crucifixo: componentes e modificadores de movimento".

```
godot --headless --fixed-fps 60 --path Projeto --script res://tests/measures/measure_crucifix_repel.gd
```

O `measure_tutorial_jumps.gd` também não verifica resultados: mede o menor tempo de botão que sobe cada bloco da sala
1.1, parado e a correr. Os números estão no parágrafo da sala 1.1, a seguir à descrição do `level1.tscn`.

```
godot --headless --fixed-fps 60 --path Projeto --script res://tests/measures/measure_tutorial_jumps.gd
```

O `measure_soul_points.gd` também não verifica resultados: aplica um golpe que deixa a personagem
com 20 SP e mede, com os valores do `soul_points_stats.tres` e com quatro regenerações de
comparação, o tempo até sair do SP baixo e até encher, e os SP recuperados nos 3 s a seguir à
pausa. Os números citados em "SP" vêm daqui.

```
godot --headless --fixed-fps 60 --path Projeto --script res://tests/measures/measure_soul_points.gd
```

O `measure_demon.gd` também não verifica resultados: mede quanto acrescentam a cada passo de física
10, 50 e 200 demónios a perseguir a personagem, em média e no pior passo, e compara o custo de 50 com
os limites de 1,5 ms em média e 2 ms no pior passo. Mede ainda 50 em ronda, 50 fora de alcance e 50
com o salto ligado, a subir um bloco ou ao pé de um bloco alto demais. Cada parte começa com uma personagem nova, porque
os demónios lhe gastam o SP e, sem um nível que recomece, uma personagem morta num agarrão ficava
presa até ao fim. Os números e a decisão estão em "Demónio: estados,
dados e famílias de personagens".

```
godot --headless --fixed-fps 60 --path Projeto --script res://tests/measures/measure_demon.gd
```

O `measure_level1.gd` também não verifica resultados: em cinco pontos do percurso do nível 1, mede
quanto custa cada frame com o `ActivityTracker` desligado e ligado, e com o processamento de todos
os cães e desenhos com paralaxe desligado, o mínimo que custariam. Em cada ponto, o rastreador é
medido primeiro desligado num e primeiro ligado no seguinte, para que nenhum dos dois seja sempre
o primeiro. Os números e a decisão estão em "Atividade fora do ecrã".

```
godot --headless --fixed-fps 60 --path Projeto --script res://tests/measures/measure_level1.gd
```

O `measure_camera_shake.gd` também não verifica resultados: mede quanto custa, num frame desenhado,
o nó que faz tremer o ecrã, sem tremor e com o trauma no máximo, em 100 000 chamadas seguidas. Os
números estão em "Câmara".

```
godot --headless --fixed-fps 60 --path Projeto --script res://tests/measures/measure_camera_shake.gd
```

O `measure_camera_space.gd` também não verifica resultados: no nível 1, mede quanto do ecrã cada forma
de enquadrar da câmara enche com rocha lisa e a que distância do centro deixa a personagem, e quanto
demora a primeira troca para cada forma. Compara ainda um ecrã de zoom fixo com vários zooms e
posições da personagem. Demora cerca de 4 minutos. Os números estão em "Câmara".

```
godot --headless --fixed-fps 60 --path Projeto --script res://tests/measures/measure_camera_space.gd
```

O `measure_controller_rumble.gd` também não verifica resultados: mede quanto custa o nó que faz
vibrar o comando num frame desenhado com três impulsos a descer e duas vibrações contínuas a pulsar,
o pior caso, em que pede ao comando em todos os frames; num evento de input; e num impulso iniciado e
parado. Cada medida faz 100 000 chamadas seguidas. Os números estão em "Câmara".

```
godot --headless --fixed-fps 60 --path Projeto --script res://tests/measures/measure_controller_rumble.gd
```

O `measure_sight_reveal.gd` também não verifica resultados: mede quanto acrescentam os componentes da
linha de vista no nível 1, com a personagem no início, e sem câmara, com elementos escondidos atrás
de uma parede, o pior caso, e com cães à vista, comparando a mesma sala com os componentes ligados e
desligados. Os números estão em "Linha de vista:
um componente por objeto".

```
godot --headless --fixed-fps 60 --path Projeto --script res://tests/measures/measure_sight_reveal.gd
```

O `measure_hazard_hitboxes.gd` corre sem janela e também não verifica resultados. Compara, em cada
faixa de silvas do nível 1, a parte que mata com as silvas que se veem, e mede o ar entre o desenho
da personagem e a silva que se vê no primeiro toque: a cair de cima, no ar junto às pontas e a andar
ou a deslizar na parede contra uma ponta. Mede também, nas mesmas posições, quanto o desenho entra
na silva enquanto a forma ainda está fora da parte que mata. Imprime ainda os pontos da `BrambleHurtbox` e a largura
do desenho da personagem a cada 12 px de altura. Com a variável de ambiente `PROBE_TOUCH` (pontos
`x,y` separados por espaços, a partir dos pés), mede outra forma sem mexer na cena. Os números
estão em "Portões, picos letais e plataformas que desabam". A `PROBE_LEVEL`, com o caminho de uma
cena, mede outro nível.

```
godot --headless --fixed-fps 60 --path Projeto --script res://tests/measures/measure_hazard_hitboxes.gd
```

O `measure_brambles.gd` e o `measure_restart.gd` correm com janela, porque sem ela nada se desenha,
e também não verificam resultados. O primeiro mede o tempo de frame no nível 1, com a câmara na
maior faixa de silvas, paradas e a mexer, e o trabalho das faixas num frame dos efeitos; o segundo
mede o custo de recomeçar o nível 1, em 5 rondas. Os números estão em "Portões, picos letais e
plataformas que desabam" e na descrição do `Level`.

```
godot --path Projeto --script res://tests/measures/measure_brambles.gd
godot --path Projeto --script res://tests/measures/measure_restart.gd
```

O `measure_charm.gd`, o `measure_charm_slots.gd` e o `measure_charm_level1.gd` também correm com
janela, mas verificam resultados. O primeiro mede o custo da onda e dos sete paralisados e confirma
o aquecimento dos shaders; o segundo conta os erros de encantar e soltar 60 cães; o terceiro mede o
frame das duas primeiras pressões no nível 1 iluminado. Os números e o que faz cada um falhar estão
em "Encanto: componente, regras puras e estado próprio nos demónios".

```
godot --path Projeto --script res://tests/measures/measure_charm.gd
godot --path Projeto --script res://tests/measures/measure_charm_slots.gd
godot --path Projeto --script res://tests/measures/measure_charm_level1.gd
```

O `measure_shader_warmup.gd` também corre com janela e não verifica resultados. Entra no nível 1
pelas mesmas funções do Main que o menu usa, mas sem gravar e sem a abertura do jogo novo. Depois
põe a personagem, duas vezes, em 71 pontos do percurso, afastados pelo menos 600 px, com os cães
parados, por isso não há perseguições nem mortes. Marca o encontro com a Velvet e a lição do
crucifixo como feitos, para nenhuma fala parar o percurso nem esconder a barra de alma. No fim, espera
que a barra se veja por inteiro, até 600 frames, e diz se ela chegou a ver-se. Emite o sinal de
levantar o crucifixo pela primeira vez (reagem o som, os estilhaços, o abanão e a vibração do comando;
a barra não, porque a lição marcada já revelou a cruz, e o crucifixo não muda de fase), depois o
sinal de o crucifixo estar pronto, que acende a luz da cruz, e diz se ela acendeu. Por fim tira
10 SP, para disparar as partículas e a queima da barra. Depois mostra e esconde o aviso do agarrão,
para ver se a névoa dele compila algum shader; `PROBE_MIST_LIGHT_MASK=1` põe essa névoa na máscara
de luz 1, como controlo. Nestas fases lê a cache em todos os frames. De cada fase mostra o pior
frame, dividido em tempo antes do processamento, processamento e desenho. Lista cada frame acima de 33,3 ms, ou em que se compilou um shader, e diz se
ficou atrás do preto ou à vista e que shaders compilou, lidos da cache de shaders do Godot. De cada
um mostra também o tempo de jogo que o motor contou (o delta do processo) e os passos de física,
nesse frame e no seguinte. Para
medir sem cache, a variável de ambiente `APPDATA` aponta para uma pasta vazia e `PROBE_NONCE` leva
um número ainda não usado, que altera o código de cada shader do projeto e obriga o driver da placa
gráfica a compilá-lo de novo. Os shaders internos do Godot não levam esse número, e o driver pode
tê-los guardados de execuções anteriores: a medida não conta o tempo de os compilar num computador
onde o jogo nunca correu. `PROBE_WARMUP=0` desliga o pré-aquecimento. Os números estão na descrição da entrada nos
níveis, a seguir à do `Level`.

```
godot --path Projeto --script res://tests/measures/measure_shader_warmup.gd
```

O `measure_options_highlight.gd` também corre com janela e não verifica resultados. Abre as opções
do menu principal e fotografa a seleção nos separadores Audio e Display, na primeira linha de cada
separador, no Reset e no Back, três vezes com um segundo de intervalo, em janelas de 1600 × 900 e
de 1280 × 720, e ainda a pergunta da reposição. Durante a medição ignora o rato real, para o
ponteiro não tirar a seleção às teclas. Em cada imagem, o traço de cada cruz são os píxeis cujo
centro cai num píxel quase opaco da imagem da cruz, e o fundo são os píxeis que a imagem deixa
limpos, cada um e os seus 8 vizinhos, para a borda suave da cruz não contar como fundo. A zona com
menos contraste é o menor dos contrastes contra os percentis 10 e 90 da luminância do fundo, o que
deixa de fora as faíscas soltas do fumo. Dá dois contrastes: o da cor da própria cruz, que é o que
o critério 1.4.11 mede, e o do traço tal como sai desenhado, a mediana dos seus píxeis. Para cada
cruz, escreve as luminâncias lidas e o número de píxeis do traço. Uma cruz em falta conta como
0:1. Com a linha ligada (`band_line_shown`), mede também a linha, coluna a coluna, contra a sombra
3 px abaixo dela, num valor à parte. Dá o pior de cada ronda e de cada janela, e corre-se três
vezes, para dar a variação entre corridas. As imagens vão para a pasta indicada depois do `--`. Os
números estão em "Aspeto dos menus".

```
godot --path Projeto --script res://tests/measures/measure_options_highlight.gd -- <pasta>
```

O `measure_credits.gd` também corre com janela e não verifica resultados. Durante a medição desliga
a sincronização vertical e ignora o rato real. Mede o tempo até o menu principal ficar à vista e
cada frame com o menu parado (300 frames). Abre os créditos no separador THIRD PARTY e mede cada
frame em que a lista se desloca com a seta para baixo premida. Mede a montagem do texto das licenças
à parte e abre as licenças cinco vezes: em cada uma, mede o tempo desde a seta para a direita, que
passa de THIRD PARTY para LICENSES, até ao fim do primeiro frame desenhado com o texto todo disposto
e o frame mais longo pelo meio; na primeira, mede também os frames a deslocar. Dá a mediana, o percentil 95 e o pior. Com `-- --unthreaded`, as licenças dispõem-se no
thread principal, para medir o que o thread próprio do campo de texto poupa. Os números estão em
"Ecrã dos créditos e licenças".

```
godot --path Projeto --script res://tests/measures/measure_credits.gd
godot --path Projeto --script res://tests/measures/measure_credits.gd -- --unthreaded
```

O `shoot_prompt_band.gd` também corre com janela e não verifica resultados. Abre o nível 1 com o
Reduce motion ligado, espera pelo primeiro aviso da faixa e fotografa o ecrã inteiro e a placa. Na
imagem, mede o contraste da legenda e do nome de cada tecla contra a placa, e o do contorno de cada
tecla contra a placa logo acima dela. Para o contorno, calcula também o contraste com um ecrã preto
e com um ecrã branco atrás da placa, que é semitransparente. Depois fotografa a placa com a névoa
à volta, sobre o nível e sobre um ecrã branco, onde volta a medir a legenda, e filma 150 frames de
cada, com o Reduce motion desligado, para se ver a névoa a mexer (`motion_over_level/` e
`motion_over_white/`). As imagens vão para a pasta indicada depois do `--`. Os números estão em
"Avisos do tutorial: faixa em baixo e último aparelho".

```
godot --path Projeto --script res://tests/measures/shoot_prompt_band.gd -- <pasta>
```

O `measure_prompt_band.gd` também corre com janela, a 1920 × 1080 e sem vsync. Mostra a faixa
sozinha, sem aviso, com um aviso e com o texto no maior tamanho, três rondas, e escreve o tempo de
frame, o tempo de desenho na CPU e na GPU e as draw calls. Espera que o desvanecimento da faixa
acabe antes de cada medida.

```
godot --path Projeto --script res://tests/measures/measure_prompt_band.gd
```

O `shoot_grab_prompt.gd` também corre com janela, a 1600 × 900, e não verifica resultados. Abre o
nível 1 iluminado, sem cães, e mostra o aviso do agarrão por cima do homem: com a primeira tecla,
sem tecla, com a barra de segurar, com a barra no maior tamanho de texto e depois da morte. De cada
um fotografa o ecrã inteiro e o aviso. Na imagem mede o contraste da legenda contra o que fica atrás
dela, o do contorno da tecla contra o píxel ao lado, o do nome da tecla e o da barra, cheia e vazia.
Mede também a luminância média da cabeça do homem, com e sem o aviso, para se ver se a névoa a
escurece. Filma 120 frames com a barra a encher (`motion_level/`) e repete as imagens sobre um ecrã
branco. Aceita os argumentos `--lighting-near-fire=N` e `--lighting-near-dog=N` do nível iluminado,
para pôr o homem junto a uma fogueira ou a um cão. As imagens vão para a pasta indicada depois do
`--`. Os números estão em "Pancada e agarrão".

```
godot --path Projeto --script res://tests/measures/shoot_grab_prompt.gd -- <pasta> --lighting-near-fire=20
```

O `measure_grab_prompt.gd` também corre com janela, a 1920 × 1080 e sem vsync. Põe o homem sozinho
numa plataforma e mede sem aviso, com o aviso e com o aviso no maior tamanho de texto, três rondas
de 3000 frames, e escreve o tempo de frame, o tempo de desenho na CPU e na GPU e as draw calls.

```
godot --path Projeto --script res://tests/measures/measure_grab_prompt.gd
```

O `shoot_dialog_plate.gd` também corre com janela e não verifica resultados. Mostra a pergunta dos
menus sobre um ecrã branco e depois sobre um preto, e fotografa cada um. Na imagem mede a placa por
dentro do esbatimento e junto à borda, contra o fundo, e o contraste do texto da pergunta contra a
placa. Sobre o branco, calcula também a opacidade com que a placa foi desenhada. Depois enche os três
slots de gravações numa pasta à parte, abre a pergunta do New Game sobre o slot 1 em janelas de
1600×900 e de 1280×720, e fotografa-a. Em cada caso mede a linha da moldura, pelo píxel mais claro de
cada lado, contra a placa logo ao lado. Os números estão em "Formato do ficheiro das opções", no
parágrafo do modo da janela no separador Display.

```
godot --path Projeto --script res://tests/measures/shoot_dialog_plate.gd -- <pasta>
```

O `shoot_menu_screens.gd` também corre com janela e não verifica resultados. Com um ficheiro de
opções à parte, fotografa o menu principal, as opções e os três separadores dos créditos, e junta
numa só imagem o THIRD PARTY ao lado das opções, para comparar o alinhamento. As imagens vão para a
pasta indicada depois do `--`. O contraste da barra de deslocação mediu-se nos píxeis destas
imagens; os números estão em "Ecrã dos créditos e licenças".

```
godot --path Projeto --script res://tests/measures/shoot_menu_screens.gd -- <pasta>
```

O `measure_credits_contrast.gd` também corre com janela e não verifica resultados. Abre os créditos
e, em cada separador, no início, a meio e no fim da página, fotografa o ecrã com o texto e depois
sem nenhuma letra, títulos incluídos, para ver o fundo que fica por trás. As letras escondem-se sem
o texto mudar de lugar, e o script confirma-o em cada posição. Divide a área de cada texto em
zonas de 120 × 60 px e, em dez amostras, uma a cada 30 frames, porque o fundo se move, compara a cor
do texto com o percentil 90 e o 99 da luminância do fundo em cada zona. Nas licenças, compara a cor
do corpo e a dos títulos, cada uma com toda a área do texto. Dá o pior contraste de cada cor de
texto e de cada
página nos dois percentis e, no percentil 90, quantas zonas ficam abaixo de 4,5:1 e de 3:1 e que
textos ficam abaixo de 4,5:1. As imagens
vão para a pasta indicada depois do `--`. Os números estão em "Ecrã dos créditos e licenças".

```
godot --path Projeto --script res://tests/measures/measure_credits_contrast.gd -- <pasta>
```

O `measure_soul_bar.gd` também corre com janela e não verifica resultados. Numa janela de
1920 × 1080, sem sincronização vertical, mostra só a barra de alma a 60 SP, com a personagem
escondida, e mede 600 frames em cada estado: a barra escondida, parada, a regenerar, com a barra
clara a arder, com a luz da cruz acesa e parada com o Reduce motion. Repete tudo três vezes. De cada
estado dá o tempo do frame, o tempo de render no CPU e no GPU e as draw calls, em média. Os números
estão em "Barra de alma: o que mostra e como reage".

```
godot --path Projeto --script res://tests/measures/measure_soul_bar.gd
```

O `shoot_soul_bar.gd` também corre com janela. Fotografa a barra em sequência e guarda duas folhas
de imagens na pasta da variável de ambiente `SHOOT_DIR` (sem ela, no `user://`); as variáveis
`SHOOT_LOW_COLOR` e `SHOOT_RIM_COLOR` trocam duas cores da barra. Sai com o código 1 se a borda
clara da queima tocar no enchimento. O que fotografa e o que conta está em "Barra de alma: o que
mostra e como reage".

```
SHOOT_DIR=<pasta> godot --path Projeto --script res://tests/measures/shoot_soul_bar.gd
```

O `measure_minimap.gd` também corre com janela e não verifica resultados. No nível 1, mede quanto
demoram a leitura das pedras, a textura do mapa, cada célula nova que o homem pisa e a gravação do
mapa; depois, numa janela de 1920 × 1080 e sem sincronização vertical, compara o frame sem minimapa,
com ele e com ele sem desfoque, em 25 rondas intercaladas de 100 frames cada. No fim, compara da mesma
forma o jogo parado, o mapa grande a abrir e o mapa grande aberto. Os números estão em "Minimapa e
mapa grande: o que mostram e como se descobrem".

```
godot --path Projeto --script res://tests/measures/measure_minimap.gd
```

O `measure_path_cover.gd` também corre com janela e não verifica resultados. Nos três níveis, mede quanto
demora o preto a abrir com o nível e a recomeçar, o script por frame e, em 15 rondas intercaladas de 40
frames cada, o frame sem preto, com ele, com a máscara a redesenhar-se sempre e com uma máscara vazia, que
diz que parte do tempo é só espera. Os números estão em "Só se vê o caminho onde o homem está".

```
godot --path Projeto --script res://tests/measures/measure_path_cover.gd
```

O `shoot_minimap.gd` também corre com janela. Percorre o nível 1 pelo espaço aberto, para o mapa se
descobrir como no jogo, e guarda seis fotografias do ecrã, cada uma também só com o canto do
minimapa, na pasta da variável de ambiente `SHOOT_DIR` (sem ela, no `user://`).

```
SHOOT_DIR=<pasta> godot --path Projeto --script res://tests/measures/shoot_minimap.gd
```

O `shoot_hud_motion.gd` também corre com janela e não verifica resultados. Mostra a barra num fundo
escuro durante 5 s e depois sobe o crucifixo pela primeira vez, o que revela a cruz com a luz. Serve
para gravar um vídeo com o Movie Maker do Godot (`--write-movie`), que escreve todos os frames a
60 fps, mesmo que a máquina não os consiga desenhar a tempo.

```
godot --path Projeto --write-movie <pasta>/hud.avi --script res://tests/measures/shoot_hud_motion.gd
```

O `shoot_soul_hud.gd` também corre com janela e não verifica resultados, além de a cruz subir e a
barra regenerar e encher. Fotografa a barra inteira com as peças do estômago e do encanto: o SP extra
depois de uma refeição, a luz da cruz no primeiro uso, com as setas e as teclas de troca, a regeneração
ao lado do SP extra e a barra a encher de novo. Guarda uma folha de 8 imagens na pasta de `SHOOT_DIR`
(sem ela, no `user://`).

```
SHOOT_DIR=<pasta> godot --path Projeto --script res://tests/measures/shoot_soul_hud.gd
```

O `measure_joypads.gd` precisa de um comando ligado e também corre sem `--headless`, porque
sem janela o Godot não lê comandos. Lista os comandos que o motor vê, faz vibrar cada motor e, durante
20 s, escreve cada ação e cada botão premidos, com a janela em foco. Sai com o código 1 se não houver
comando.

```
godot --path Projeto --script res://tests/measures/measure_joypads.gd
```

O `measure_cross_walk_phase.gd` também não verifica resultados: compara a abertura das pernas em
cada frame da animação de andar com a da animação de andar com o crucifixo, para alinhar as duas
quando o crucifixo sobe ou desce. Os números estão em "A personagem por dentro".

```
godot --headless --path Projeto --script res://tests/measures/measure_cross_walk_phase.gd
```

O `measure_contact_dust.gd` também não verifica resultados: no nível 1 iluminado, põe a personagem
diante do grupo de cães mais denso, a carregar no salto de 50 em 50 frames, e mede 600 frames com a
poeira de contacto ligada ou, com `--dust=off`, retirada. Com `--stress`, todos os cães desse grupo
ficam repelidos durante a medida e avisam de 50 em 50 frames, o pior caso. Cada modo corre num
processo à parte; os números estão em "Poeira de contacto: um componente que só ouve". Com janela,
mede também o GPU.

```
godot --headless --fixed-fps 60 --path Projeto --script res://tests/measures/measure_contact_dust.gd
godot --headless --fixed-fps 60 --path Projeto --script res://tests/measures/measure_contact_dust.gd -- --dust=off
godot --headless --fixed-fps 60 --path Projeto --script res://tests/measures/measure_contact_dust.gd -- --stress
```

As sondas seguintes servem os fogos e o fundo vivo do nível 1; os números estão em "Fogos do nível 1
e fundo vivo". Todas abrem o `level1_lit.tscn`, a cena que o jogo usa, e as que correm com janela
esperam que o fundo vivo esteja construído antes de medir.

O `shoot_living_backdrop.gd` corre com janela e não verifica resultados. Fotografa o nível com e sem
o fundo vivo, no arranque e em 20 pontos do percurso (`tests/support/level1_route.json`), com a
personagem parada e os relâmpagos suspensos, porque um clarão caído numa só das metades parecia uma
diferença. Em cada ponto guarda o par desligado e ligado, uma tira de frames e uma folha de
verificação a metade do tamanho, com a mudança marcada numa grelha de 32 × 32 zonas (média, máximo e
a zona que mais sobressai das vizinhas). Conta também as brasas do fundo e a sua velocidade, o pó do
nível, como referência, e os fogos desenhados (inteiros, em parte ou escondidos pela linha de vista,
no chão ou nas paredes), e acaba com uma folha de todos os pontos. A pasta de `--shots=` tem de
existir. Com `--measure=<pasta>`, só mede os pares `backdrop_*.png` já guardados; `--layers=` escolhe
as partes do fundo que se desenham (`glow`, `flames`, `smoke`, `embers` e `fade`), `--shares=` os
pontos do percurso, em frações de 0 a 1, e `--backdrop-script=` troca o script do fundo vivo por
outro, para comparar duas versões na mesma corrida.

```
godot --fixed-fps 60 --path Projeto --script res://tests/measures/shoot_living_backdrop.gd -- --shots=<pasta>
godot --fixed-fps 60 --path Projeto --script res://tests/measures/shoot_living_backdrop.gd -- --shots=<pasta> --shares=0.1,0.5 --layers=glow,flames
godot --path Projeto --script res://tests/measures/shoot_living_backdrop.gd -- --measure=<pasta>
```

O `measure_capture_diff.gd` não verifica resultados: compara, imagem a imagem, duas pastas de
capturas com os mesmos nomes (`--a=` e `--b=`) e dá, em luminância de 0 a 255 numa grelha de 32
zonas, a mudança média, a maior e a zona que mais sobressai, com uma folha de diferenças por imagem
na pasta de `--shots=`, que cria. Duas corridas do mesmo código dão o ruído contra o qual se lê a
diferença entre duas versões.

```
godot --headless --path Projeto --script res://tests/measures/measure_capture_diff.gd -- --a=<pasta> --b=<pasta> --shots=<pasta>
```

O `measure_living_backdrop_cost.gd` corre com janela de 1920 × 1080, sem sincronização vertical, e
não verifica resultados. Em quatro pontos do percurso (0,15, 0,4, 0,65 e 0,9), com a personagem
parada e a câmara a varrer 240 px, mede 240 frames com o fundo vivo ligado e outros tantos desligado,
em duas voltas, e dá o tempo do frame, o tempo de render no CPU e no GPU e as draw calls.
`--backdrop-script=` troca o script do fundo, como na sonda das capturas.

```
godot --path Projeto --script res://tests/measures/measure_living_backdrop_cost.gd
```

O `measure_lights_per_item.gd` corre com janela e não verifica resultados. Mede o limite de luzes do
renderer Compatibility: num desenho de teste, se um só item perde luzes além de 15, quais mantém e se
as luzes fora do ecrã contam; no nível 1, quantas luzes chegam ao `CaveMap` e à `Shade`, os dois
desenhos maiores do nível, em cada ecrã de uma varredura. Com `--shots=<pasta>`, guarda as imagens.

```
godot --path Projeto --script res://tests/measures/measure_lights_per_item.gd
```

O `measure_hazard_contrast.gd` corre com janela e não verifica resultados. Para cada pico e silva do
nível, põe a personagem perto, fotografa o perigo sozinho sobre um fundo de chave e depois a cena, e
compara a luminância do perigo com a de um anel de 24 px à volta. Dá a razão de cada um, um resumo
(mínimo, mediana, média e máximo) e quantos ficam abaixo de 3:1. `--first=N` mede só os N primeiros,
`--field-only` dá só o valor do campo de luz dos fogos em cada perigo, e `--crops=<pasta>`, que se
cria, guarda os recortes.

```
godot --path Projeto --script res://tests/measures/measure_hazard_contrast.gd -- --crops=<pasta>
```

O `dump_fire_looks.gd` não verifica resultados: escreve no ficheiro de `--out=` os materiais dos fogos
e do fundo vivo em uso, cada um com os seus parâmetros, sem os que mudam a cada frame. Duas listas,
antes e depois de uma alteração, mostram que parâmetros mudaram.

```
godot --headless --path Projeto --script res://tests/measures/dump_fire_looks.gd -- --out=<ficheiro>
```

O `measure_fire_flicker.gd` corre com janela e não verifica resultados. Em quatro pontos do percurso
(ou nos de `--shares=`), grava 360 frames em três modos (a jogar, com o Reduce motion e com o fundo
desligado) e, nas zonas onde o fundo se vê, mede a frequência a que a luz oscila, contra o limite de
3 Hz, e o que muda entre o frame antes e o frame depois de ligar o Reduce motion. Guarda tiras de
frames na pasta de `--out=`, que tem de ser dada.

```
godot --fixed-fps 60 --path Projeto --script res://tests/measures/measure_fire_flicker.gd -- --out=<pasta>
```

O `measure_thunder_rooms.gd` corre com janela e não verifica resultados. Para cada zona de câmara
do nível, põe a personagem em pontos da zona, até 12 ecrãs, com os fogos do fundo desligados e os
relâmpagos suspensos, e mede que parte do ecrã mostra fundo escuro (luminância abaixo de `--dark=`,
16 por omissão). Escreve a tabela de todas as zonas e uma folha das `--top=` mais escuras (24 por
omissão), sem fogos, com fogos e com a máscara, na pasta de `--out=`, que cria. Serve para escolher
salas para a opção `thunder_rooms`, hoje vazia.

```
godot --path Projeto --script res://tests/measures/measure_thunder_rooms.gd -- --out=<pasta>
```

O `tests/tools/make_player_cells.gd` faz as folhas de células de 384 × 384 px da personagem a
partir das folhas originais. Sem argumentos, só confere: refaz cada folha em memória, compara-a com
o ficheiro e sai com o código 1 se alguma faltar ou diferir. Com `-- --write <nome>`, escreve a
folha `<nome>_384.png` ao lado do original.

```
godot --headless --path Projeto --script res://tests/tools/make_player_cells.gd
```

O `tests/tools/make_licenses.gd` faz o `LICENSES.txt` que acompanha o jogo no zip publicado: os
créditos e as licenças, com o texto do ecrã dos créditos, mas com as linhas tal como os ficheiros
das licenças as trazem, sem a junção de linhas do ecrã. O ficheiro fica na pasta para onde o preset
de exportação «Windows Desktop» exporta o jogo (`export/windows/`). Sem argumentos, só confere:
monta o texto, compara-o com o ficheiro e sai com o código 1 se o ficheiro faltar ou diferir. Com
`-- --write`, escreve-o antes de conferir. Corre-se depois de cada exportação, antes de publicar; o
`test_make_licenses.gd` confirma que o texto não tem retornos de carro, abre com os créditos e traz
cada licença completa, com as suas quebras de linha.

```
godot --headless --path Projeto --script res://tests/tools/make_licenses.gd -- --write
```

### A personagem por dentro

A cena é `scenes/characters/player/player.tscn`, com o script `scenes/characters/player/player.gd`: um `CharacterBody2D` com uma
caixa de colisão de 47 × 96 px e a origem nos pés, pelo que, num nível, a origem fica na linha do
chão. Está na camada `player` e colide com `world`, `one_way_platform` e `enemy`. Os valores vêm de um
recurso `PlayerMovementStats` (`scenes/characters/player/player_movement_stats.gd`), guardado em
`scenes/characters/player/player_movement_stats.tres`.

O desenho é um `AnimatedSprite2D` com as animações da personagem: parada, a andar, no salto, a
deslizar na parede e a soltar-se de um demónio; atingida, ainda sem desenho próprio, mostra-se
parada. Todas usam folhas de células de 384 × 384 px, reduzidas das folhas originais, com os pés
na linha y = 368; o desvio do nó, (0, −176), põe essa linha na origem. O
`tests/tools/make_player_cells.gd` refaz as quatro folhas de parada e a andar, com e sem o
crucifixo, que diferem dele, em média, 0,00 a 0,64 no alfa (de 0 a 255), abaixo da tolerância de
0,9; cada frame é cortado à sua célula. As folhas estão desenhadas viradas para a esquerda, e o
`player.gd` vira o desenho quando a personagem anda para a direita, da mesma forma em todas as
animações; a exceção é o deslizar na parede, guardado já virado, que o `PlayerAnimation` orienta
pela parede. A folha original do homem a andar com o crucifixo está virada para a direita.
Preferiu-se espelhá-la no script, ao reduzi-la, a abrir no código uma segunda exceção como a do
deslizar: a convenção do desenho corrige-se onde a folha é feita, o original fica intacto e nenhum
outro sistema que vire a personagem precisa de saber dela.

Na horizontal, a folha espelhada alinha-se pelo corpo, e não pelos pés. As duas passadas são
diferentes: nos 18 pares de frames que a troca do crucifixo pode mostrar, com qualquer desvio
constante, o pior salto dos pés (média das 45 linhas acima da linha dos pés) é de 39 px ou mais.
Com a folha alinhada pelos pés, como estava, o corpo ficava 18 px atrás do da animação de andar e
saltava entre −27 e −5 px em cada troca. O script desloca-a agora 16 px para a esquerda da posição
da animação de andar, o desvio que mais sobrepõe as silhuetas nesses pares (menos 45 % de píxeis
diferentes): o corpo fica a 0,4 px do da animação de andar (média do ciclo, pesada por píxel) e
salta entre −10 e +13 px; ao arrancar a andar com o crucifixo, salta 2,6 px, contra 2,3 px sem
ele. O `test_player_cross_animations.gd` confirma o lado e o alinhamento. Compara a pose média de
cada folha com crucifixo com a da folha sem ele, tal como está e espelhada, e exige que a primeira
diferença fique abaixo de 0,9 da segunda (mede 0,76 a andar e 0,48 parada; com 2 das 9 células
viradas ao contrário, daria 0,91). E exige os corpos a menos de 2 px uns dos outros (0,4 px a
andar, 1,8 px parada).

O `PlayerAnimation` (`scenes/characters/player/player_animation.gd`) escolhe a animação a partir
do estado e da velocidade, e só mostra: o estado continua a ser da personagem. A animação de andar
dá uma volta a cada dois passos de 220 px, a qualquer velocidade, para os pés não escorregarem no
chão.

Com o crucifixo erguido, parada e a andar, a personagem segura-o: `cross_idle` (4 frames a 4 FPS)
e `cross_walk` (9 frames a 13,5 FPS, a mesma duração por volta que a animação de andar, de 12
frames a 18 FPS). Erguer ou baixar o crucifixo troca a animação no mesmo momento do passo, para as
pernas não recomeçarem. Como as duas folhas têm números de frames diferentes, a troca converte a
posição pela fração da volta e soma um desvio, o Cross Walk Lead, de 2 frames da animação de andar.
O desvio vem dos frames em que cada folha assenta um pé: 3 e 9 na de andar, 1 e 5 na do crucifixo,
que correspondem a 3,33 e 8,67 na de andar. A medição da abertura das pernas
(`measure_cross_walk_phase.gd`) ajusta melhor um desvio de 2,5 frames (erro 0,19) do que o de meia
volta depois, 8,5 (0,23). Pelos contactos, os desvios de 2 e de 8 dão o mesmo tempo, e a abertura
das pernas não diz qual delas vai à frente. Com a folha espelhada, as silhuetas dos pares da troca
diferem 3 % menos com o desvio de 2 do que com o de 8, o que favorece o 2 mas também não mostra
que perna vai à frente: a escolha confirma-se a olho, no jogo. Sem a folha do crucifixo, cada
animação cai para a equivalente sem ele. O
`test_player_animation.gd` verifica, na cena, que cada troca recomeça a menos de 0,01 frames da
posição certa.

Os passos (`Footsteps`) soam no frame em que o pé assenta, na animação que estiver a tocar. Como
as duas folhas assentam os pés com um terço de frame de diferença, uma troca logo a seguir a um
passo fazia soar o mesmo pé duas vezes: sem correção, houve um passo duplo, a 0,03 a 0,27
comprimentos de passo do anterior, em 8 de 24 percursos com uma subida e uma descida do crucifixo.
Por isso os pés alternam: um passo só soa se for do pé contrário ao último ouvido. Preferiu-se esta
regra a um intervalo mínimo entre passos, que teria de depender da velocidade, reduzida a um quarto
pelo crucifixo. O `test_footsteps.gd` ergue e baixa o crucifixo em 24 momentos que cobrem todos os
frames das duas folhas e verifica que cada passo fica entre metade e uma vez e meia o comprimento de
um passo do anterior; mediu-se de 0,82 a 1,12.

A personagem não lê o teclado diretamente. Um nó filho, `PlayerInput` (`scenes/characters/player/player_input.gd`), é
o único que lê as ações da personagem no Input Map, e responde em cada passo de física a cinco
perguntas: a direção da corrida e, para os botões de saltar e do crucifixo, se acabaram de ser
premidos e se continuam premidos. A personagem recebe
este nó pelo Inspector, no campo Input. Um controlador automático, uma cena animada ou um teste
controlam a personagem colocando nesse campo outro nó que estenda `PlayerInput`, sem alterar o
movimento. É o primeiro passo do padrão Component descrito por Nystrom (2014, capítulo
"Component"), que separa a entrada do resto do objeto. Quando existirem, a pausa, o diálogo e a
assistência de salto completo poderão atuar nesse único ponto. O `test_player_input.gd` verifica que, com um desses nós, a personagem corre,
salta, completa o salto e se encosta à parede sem nenhuma tecla premida, e que as teclas deixam de
ter efeito.

A lógica organiza-se numa máquina de estados com três estados, definida por um `enum` no
`player.gd`: no chão (`ON_FLOOR`), no ar (`IN_AIR`) e na parede (`ON_WALL`). Cada estado tem a sua
função de física, e o estado só muda em `_update_state()`, no início de cada passo de física, a
partir do resultado do último `move_and_slide()`. O chão tem prioridade. Fora do chão, tocar numa
parede do nível põe a personagem no estado da parede, a menos que o jogador empurre para o lado
oposto; no lado de um demónio, é preciso empurrar. O estado termina quando a personagem deixa de
tocar na parede, quando o jogador empurra para fora ou quando aterra. Uma parede do nível é um
corpo ou um tile fora das Knock Off Layers. A camada lê-se no servidor de física, que serve para
os dois, porque um `TileMapLayer` não é um `CollisionObject2D`. Preferiu-se o `enum` a um nó por
estado (padrão State) porque os três estados partilham a gravidade, a corrida e os contadores.
Segue-se a ordem proposta por Nystrom (2014, capítulo "State"): primeiro o `enum`, e o padrão State quando um estado
passar a ter dados que só nele fazem sentido, como agarrar bordas. As animações vão depender do
estado e da velocidade; as que tocam uma só vez (início do salto, aterragem, salto da parede) vão
ser disparadas por sinais. Os sinais do salto já existem; o da aterragem será acrescentado com o
primeiro sistema que precise dele.

- O salto define-se pelo Jump Height e pelo Time To Peak, as grandezas com que se afina, e a
  gravidade e a velocidade inicial calculam-se a partir delas (Pittman, 2016). O tempo arredonda-se
  a passos de física inteiros e a velocidade inicial leva uma correção de meio passo, para que o
  salto completo acabe exatamente na altura definida.
- O salto curto resulta de uma gravidade mais forte enquanto a personagem sobe sem o botão premido.
  Preferiu-se esta solução a cortar a velocidade de uma vez, porque a subida não trava de repente e
  a altura acompanha o tempo de botão durante a subida toda.
- No ar, a aceleração e a travagem do chão são multiplicadas pelo Air Control. Preferiu-se um
  multiplicador a dois tempos próprios para o ar: um valor chega até um playtest pedir dois, e um
  multiplicador combina com outros fatores, como um corte do controlo logo a seguir a um wall jump.
- As tolerâncias do salto são dois contadores de passos de física. O da tolerância de borda enche-se
  em cada passo no chão e esvazia-se no ar; o da tolerância de aterragem enche-se quando o botão é
  premido. O salto ocorre no passo em que há um pedido guardado e a personagem pode saltar, e
  esvazia os dois contadores, pelo que cada pedido produz um único salto. Os tempos convertem-se em
  passos inteiros, como o tempo até ao ponto mais alto, e os testes verificam os limites passo a
  passo. Preferiram-se contadores no script a nós `Timer` para que a contagem fique no mesmo código
  que decide o salto.
- O `is_on_floor()` reflete o último `move_and_slide()`. Por isso, o passo da descolagem ainda usa
  o controlo do chão, e o da aterragem ainda usa o do ar; o `test_air_control.gd` verifica-o.
- A parede deteta-se com `is_on_wall()` e `get_wall_normal()`, também a partir do último
  `move_and_slide()`. A normal indica o lado da parede e, por isso, a direção do salto da parede.
- O deslize não altera a gravidade: no estado da parede, a velocidade de descida é limitada ao Wall
  Slide Speed em cada passo, e a subida não é afetada.
- O salto da parede reutiliza o salto do chão, com a mesma altura, e acrescenta a velocidade máxima
  da corrida no sentido oposto à última parede tocada. Não é um estado: um contador de bloqueio
  anula o controlo da corrida durante o Wall Jump Lock Time, e é esse bloqueio que impede a subida
  de uma parede isolada. O `test_wall_jump.gd` verifica-o.
- A tolerância de parede é um contador como o da tolerância de borda, com o mesmo tempo (Coyote
  Time). Enche-se em cada passo no ar em que a personagem toca numa parede, guardando o lado dela,
  e esvazia-se nos passos seguintes. Quando as duas tolerâncias estão ativas, prevalece o salto da
  parede. Qualquer salto esvazia as tolerâncias e o pedido guardado, pelo que cada pedido continua
  a produzir um único salto.
- A ajuda nos degraus corre logo antes do `move_and_slide()`. Se o passo seguinte, no sentido em que
  a personagem se move ou, parada de lado, no da parede em que toca, bate numa parede do nível, o
  `test_move()` procura, de píxel em píxel até ao Ledge Assist Height, a menor subida a partir da
  qual esse passo fica livre. A personagem sobe essa altura, e mais 1 px para cima da borda, para
  pousar mesmo sem velocidade de lado; sem esse píxel, ficava a pairar junto à face, subida em
  cada passo. Deixa de cair, e a tolerância de parede esvazia-se, como ao
  aterrar, para que a tecla de saltar não dê um salto da parede para trás. Antes de cada subida, um
  `test_move()` para cima confirma que não há teto (#443). Sem isso, longe da origem do nível, debaixo de
  um teto e contra uma parede da altura dela, o `test_move()` dava por livre um sítio dentro do teto: a
  ajuda subia-a, o motor empurrava-a de volta e ela ficava parada no ar em cada passo. O
  `test_ledge_assist.gd` verifica-o, com um canto do nível 1 onde acontecia em 30 de 30 tentativas.
- O corpo tem 47 px de largura, menos 1 px do que um tile (#443). Com 48 px, num vão de um tile entre um
  patamar e a parede não sobrava folga: a personagem ficava em cima do vão e o estado alternava em cada
  passo entre o chão e a parede, o que fazia vibrar o desenho, como no playtest de 18/12. A empurrar
  contra essa parede, o motor tomava-a ainda por chão e descia-a 1 px por passo: um chão com a inclinação
  de uma parede não conta, e enquanto ele existe a opção `floor_block_on_wall` do `CharacterBody2D` fica
  desligada. Desligada sempre, a personagem encostada a uma parede deixava de estar no chão. O
  `test_gap_by_a_wall.gd` verifica as duas coisas.
- A cair, a personagem não fica presa na quina de um tile em linha com o seu lado (#472). Nesse caso, o
  motor trava a queda sem nenhuma parte do corpo estar sobre o tile. Se dá o contacto como lateral, a
  velocidade de descida mantém-se e a personagem fica parada no ar, na pose do deslize; se o dá como
  chão, fica de pé sobre nada. Acontecia sem direção premida, nos três níveis. Quando a queda é travada,
  dois `test_move()` por lado verificam se, 0,25 px para fora (`CORNER_SLIP`), o caminho para baixo está
  livre. Se estiver, a personagem desvia-se essa distância e acaba a queda no mesmo passo. Com 1 px ou
  mais do corpo sobre o tile, continua a pousar nele. O `test_fall_past_a_corner.gd` verifica-o em 18
  quinas dos níveis e em quinas construídas, com alturas de queda de 0,5 em 0,5 px.
- A personagem emite um sinal em cada salto: `jumped` no salto do chão, incluindo os que usam as
  tolerâncias, e `wall_jumped` no salto da parede, que não emite o primeiro. Ambos enviam dois
  valores: os passos de física decorridos desde que a personagem deixou o chão ou a parede (0 se
  ainda lá estava) e os passos em que o pedido de salto esteve guardado (0 se foi feito no próprio
  passo do salto). Uma função ligada a estes sinais tem de receber os dois valores, ou ser ligada
  com `.unbind(2)`; caso contrário, o Godot regista um erro e não a chama. O estado atual lê-se
  com `get_state()`, que não permite alterá-lo. O `test_jump_signals.gd` verifica os sinais nos
  limites das duas tolerâncias.
- A personagem emite `landed`, sem valores, cada vez que volta ao chão depois do ar ou de uma
  parede. O sinal surge quando o estado passa a `ON_FLOOR`, no passo de física a seguir ao do
  contacto, pelo que quem o recebe já encontra esse estado. A câmara usa-o para reenquadrar; a
  altura da queda será acrescentada quando existir dano de queda. O `test_landed_signal.gd`
  verifica-o depois de uma queda, de um salto, de uma borda e de uma parede.

Molas, empurrões para cima e plataformas que sobem exigem cuidado. A subir sem o botão de saltar
premido, a personagem trava como num salto curto, mesmo que a subida não resulte de um salto. Ao
sair de uma plataforma em movimento, o `CharacterBody2D` soma por omissão a velocidade da
plataforma à da personagem, o que produz o mesmo efeito. Quando o primeiro destes elementos for
implementado, a personagem terá de distinguir as duas subidas.

No respawn, a solução mais simples é criar uma instância nova da personagem. Reutilizar a mesma e
repor os contadores não chega: o `is_on_floor()` e o `is_on_wall()` só se atualizam no
`move_and_slide()` seguinte e, até lá, voltam a encher as tolerâncias. Com a personagem reposta no
ar, premir a tecla de saltar logo a seguir produz um salto e, se a personagem tinha morrido
encostada a uma parede, um salto da parede; com uma instância nova, não há salto em nenhum dos dois
casos. Se o respawn vier a reutilizar a personagem, deve ser um método do player, com um teste que
cubra estes dois casos.

### Decisões técnicas

Esta secção regista o motivo de cada decisão técnica.

#### Renderer: Compatibility em vez de Forward+

O projeto usa `gl_compatibility` em desktop e em mobile. A unidade curricular tem como alvo móvel e
desktop, e o Forward+ (Vulkan) não corre em hardware Android mais antigo nem na web. O que o
Forward+ acrescenta (SDFGI, SSAO, volumetrics) aplica-se apenas a 3D, pelo que um jogo 2D não perde
nada com a troca.

Uma alteração do renderer obriga a mudar as duas definições, `rendering/renderer/rendering_method` e
`rendering/renderer/rendering_method.mobile`. Mudar apenas a primeira faz com que as builds Android
voltem, sem aviso, ao renderer Mobile.

#### Resolução: viewport 1920×1080, janela de teste 1280×720

A arte é 2D ilustrada, e não pixel art, pelo que não há restrições de escala inteira nem filtro
Nearest. Com 1920×1080, um pixel de arte corresponde a um pixel num monitor Full HD, o que
simplifica o dimensionamento de sprites e cenários. O modo de stretch é `canvas_items` com aspeto
`keep_width`: a largura mostrada é sempre de 1920 px, e a altura nunca é menor do que 1080 px.

| Ecrã | O que se vê do jogo | Barras pretas |
|---|---|---|
| 16:9 (1920 × 1080, 2560 × 1440) | 1920 × 1080 | nenhuma |
| 16:10 (1920 × 1200, 2560 × 1600) | 1920 × 1200 | nenhuma |
| 21:9 (2560 × 1080, 3440 × 1440) | 1920 × 1080 | dos lados |
| 32:9 (5120 × 1440) | 1920 × 1080 | dos lados |
| telemóveis 19.5:9 e 20:9, na horizontal | 1920 × 1080 | dos lados |

Até 26 de dezembro de 2026, o aspeto era `expand`, que num ecrã mais largo mostrava mais nível para os
lados. Isso alterava a dificuldade: os cães só começam a perseguir o homem dentro do ecrã, e num 21:9
faziam-no a uma distância um terço maior (cerca de 985 px em vez de 740 px, com o homem ao centro e o
zoom de 1,3). Mostrava também a sala do lado nas zonas fixas, desenhadas para 1920 px. O aspeto `keep`
resolvia o mesmo, mas punha barras em cima e em baixo nos ecrãs 16:10, que são 10,8 % dos ecrãs do
[inquérito do Steam](https://store.steampowered.com/hwsurvey/) de novembro de 2026; os mais largos do
que 16:9 são 4,4 %. O teste `test_screen_shapes.gd` verifica o que cada proporção mostra e que a
imagem fica ao centro.

#### Physics interpolation

A física do jogo corre 60 vezes por segundo, e o ecrã é desenhado à frequência do monitor, que pode
ser superior (120 Hz ou 144 Hz, por exemplo). Sem compensação, um monitor de 144 Hz mostra frames em
que nada se deslocou, e o movimento parece aos solavancos, sobretudo quando a câmara segue a
personagem. Com a *physics interpolation* ativa (Project Settings ▸ Physics ▸ Common), cada objeto é
desenhado numa posição intermédia entre os dois últimos passos de física, e o movimento fica contínuo
a qualquer frequência. Em troca, a imagem fica atrasada até um passo de física (16,7 ms). A física em
si não muda: os testes e as medidas do movimento dão os mesmos resultados com e sem interpolação.

Desta opção resultam duas regras:

- Um nó que se desloca deve fazê-lo em `_physics_process()`. Um nó deslocado em `_process()` treme,
  a menos que a interpolação seja desligada nesse nó (`physics_interpolation_mode`).
- Um teletransporte, como o regresso da personagem a um ponto de partida, termina com
  `reset_physics_interpolation()`. Sem isso, o objeto é desenhado a atravessar o espaço entre as duas
  posições.

A `Camera2D` passa a ser processada no passo de física, e o Godot emite um aviso se ela estiver
configurada para o modo Idle. Pela mesma razão, a suavização própria da `Camera2D` (Position
Smoothing) não é usada: com a interpolação ativa, é aplicada mais do que uma vez por passo de física,
e o mesmo valor deixava a câmara a 81 px da personagem a correr a 720 px/s, a velocidade da altura,
contra 144 px sem interpolação. A
câmara do jogo faz a sua própria suavização, uma vez por passo.

#### Input: ações nomeadas com teclas físicas

Nenhum script lê teclas diretamente. Todo o input passa pelo Input Map, com `Input.get_axis()` e
`Input.is_action_just_pressed()`, para que os controlos possam ser remapeados sem alterar o código
de gameplay. As teclas estão registadas como físicas (`physical_keycode`): contam pela posição no
teclado, e não pela letra impressa, pelo que o WASD se mantém num teclado AZERTY ou QWERTZ.

| Ação | Teclado | Comando |
|---|---|---|
| `move_left` / `move_right` | A / D, setas | stick esquerdo (eixo 0), D-pad |
| `move_up` / `move_down` | W / S, setas | stick esquerdo (eixo 1), D-pad |
| `jump` | Espaço | A / Cross |
| `interact` | E | X / Square |
| `crucifix` | Shift | RT / R2 (eixo 5) |
| `power_previous` / `power_next` | Q / R (A / D no perfil das setas) | LB / L1, RB / R1 |
| `map` | M | Back / View, touchpad (abre e fecha o mapa do nível) |
| `pause` | Escape | Start |
| `debug_god_mode` / `debug_noclip` | F1 / F2 | — |
| `toggle_debug_overlay` | F3 | — |
| `debug_damage` | F4 | — |
| `debug_accept_offer` / `debug_refuse_offer` | F7 / F8 | — |
| `debug_reset_run` | F9 | — |
| `debug_camera_next` | F10 | — |
| `debug_phase_1` / `debug_phase_2` / `debug_phase_3` | 1 / 2 / 3 (só na página dos números do overlay) | — |
| `ui_accept` | Enter, Espaço | A / Cross |
| `ui_cancel` | Escape | B / Circle |
| `menu_previous_tab` / `menu_next_tab` | Q / E | LB / L1, RB / R1 (separadores das opções e dos créditos) |
| `menu_reset` | R | Y / Triangle (repor o separador das opções) |
| `menu_apply` | F | X / Square (gravar as alterações das opções) |

O `ui_accept` e o `ui_cancel` são ações que o Godot já traz para os menus; acrescentou-se-lhes o A e o
B do comando, que não tinham.

O Q e o E são, no teclado, o par do LB e do RB: ficam lado a lado, à esquerda e à direita, e são
teclas físicas, como as do jogo, para manterem o lugar em qualquer disposição do teclado. O E é
também o Interact, e o Q pode ser uma tecla do perfil, mas os separadores só se leem nos menus, com o
jogo parado, e a tecla premida enquanto uma célula dos controlos espera fica como a nova tecla da
ação, sem mudar de separador. O `test_tab_keys.gd` confirma também que o Q e o E mudam de separador
a partir de um slider, que num teclado AZERTY conta a tecla no lugar do Q e não a que tem a letra Q,
e que, nos créditos, a tecla largada durante um Alt+Tab não deixa morto o toque seguinte.

O teclado e o comando foram revistos em conjunto (ADR 0063). O grupo experimentou o crucifixo no
botão esquerdo do rato e ninguém se adaptou, pelo que o perfil predefinido passou a usar só o
teclado: o Shift, premido com o dedo mínimo, ergue o crucifixo sem tirar os outros dedos do WASD e do
Espaço, e o E, ao lado, interage. O perfil mantém as setas para andar, pelo que também se joga com
as duas mãos. No comando, o interagir passou do clique do stick direito, um stick que o jogo não usa,
para o X, ao lado do A, e o B serve, por agora, só para voltar nos menus. O D-pad também anda, para
quem prefere o movimento digital ao stick. No perfil predefinido, nenhuma tecla, botão ou direção
serve duas ações de jogo; o Espaço e o A também confirmam nos menus, de propósito.

Os poderes dos upgrades usam o botão do crucifixo: o crucifixo perde-se no primeiro upgrade
aceite, pelo que os dois nunca coexistem, e o Shift e o RT (o Q, no perfil das setas) passam a usar
o poder ativo. Com dois poderes, o `power_previous` e o `power_next` trocam o poder ativo (ver
"Poderes: troca, estômago e imps"); o Y, o B e o LT ficam livres para a espada do nível 5.

Limitações conhecidas. No Windows, cinco toques seguidos no Shift abrem o aviso das Teclas Fixas
(Sticky Keys); quem se incomodar pode mudar o crucifixo para outra tecla no perfil Custom. As teclas
desenhadas no tutorial ainda só mostram o teclado, pelo que quem joga com o comando não vê nelas o
botão de cada ação. O comando ainda não se remapeia (issue #249), e o crucifixo só se ergue
mantendo o botão premido, sem opção de alternar (issue #250).

O `test_input_map.gd` verifica que cada ação de jogo do perfil predefinido tem exatamente as teclas,
os botões e as direções desta tabela, nem mais nem menos, que não usa o rato, que nenhuma entrada
serve duas ações de jogo e que os menus navegam com o D-pad e com o stick. Verifica também que,
com o Shift premido, o A continua a andar e o Espaço continua a chegar ao salto. O
`tests/measures/measure_joypads.gd` (ver "Testes e medidas") escreve cada ação e cada botão
premidos num comando ligado, para confirmar a tabela num comando real.

As teclas desta tabela são as do perfil de controlos predefinido. O jogador pode escolher outro
perfil nas opções, e o `Settings` substitui, durante o jogo, as teclas e os botões do rato das ações
de jogo (ver "Controlos: perfis e remapeamento").

#### Camadas de colisão

As camadas estão nomeadas em Project Settings ▸ Layer Names ▸ 2D Physics. No Inspector usa-se
sempre o nome, e nunca o número no código.

| # | Nome | # | Nome |
|---|---|---|---|
| 1 | `world` | 6 | `player_hurtbox` |
| 2 | `player` | 7 | `enemy_hurtbox` |
| 3 | `enemy` | 8 | `interactable` |
| 4 | `player_hitbox` | 9 | `one_way_platform` |
| 5 | `enemy_hitbox` | 10 | `camera_bounds` |
| | | 11 | `repellable` |
| | | 12 | `devourable` |

A separação entre *hitbox* (o que causa dano) e *hurtbox* (o que recebe dano) permite que um ataque
atravesse um inimigo sem o empurrar e, se for desejado, que os inimigos se atinjam entre si. Hoje, a
`Hitbox` dos demónios está em `enemy_hitbox` e não procura nada; a `Hurtbox` da personagem está em
`player_hurtbox` e procura apenas em `enemy_hitbox`. Só quem recebe o golpe procura, pelo que cada
golpe é detetado uma vez, de um só lado. A mordida nas costas dos cães não muda isto: o
`DemonBackBite` procura em `player` o corpo da personagem, para saber quando ela está de pé no cão,
mas o golpe continua a ser detetado só pela `Hurtbox` (ADR 0056).

Os picos letais são a exceção: é a faixa de silvas que procura, em `player_hurtbox`, e só encontra a
`BrambleHurtbox` da personagem, que está nessa camada e não procura nada. A `Hurtbox` não se deixa
detetar (Monitorable desligado), pelo que as mordidas e as silvas usam formas diferentes na mesma
camada (ADR 0085, ver "Portões, picos letais e plataformas que desabam"). Para se mexerem à
passagem da personagem, as silvas continuam a procurar o corpo dela em `player` (Man Body Layers).

A camada `camera_bounds` é a das zonas de câmara (`CameraZone`): retângulos que limitam o que o ecrã
mostra enquanto a personagem está dentro deles. As zonas não detetam colisões; a câmara lê-lhes a
geometria, e a camada serve para as identificar e desenhar no editor.

A camada `repellable` é a da cena `scenes/characters/components/repellable.tscn`, que se coloca em tudo o que o
crucifixo afasta. A camada está definida na cena, no Inspector, e não no código. O crucifixo procura
apenas nessa camada, pelo que um demónio ou uma alma só é afastado se tiver o componente.

A camada `devourable` é a da cena `scenes/characters/components/devourable.tscn`, que se coloca nos demónios
que o estômago de demónio pode comer: por agora, só os imps do nível 3, porque o estômago só se ganha no fim do
nível 2. O estômago procura apenas nessa camada, pelo que só se come o que tem o componente.

A camada `enemy` é a do corpo dos demónios, que colide com `world`, `one_way_platform` e `player`.
Os corpos dos demónios atravessam-se uns aos outros, para que não tremam nem se bloqueiem; parados
ou fora da caça, é a separação da matilha que os mantém afastados, e na caça passam uns pelos
outros (ver "Demónios"). A personagem e os demónios não se
atravessam: param encostados, e nenhum dos dois fica de pé em cima do outro (ver "Pancada e
agarrão"); só presos dos dois lados se atravessam, durante uma fração de segundo. Um demónio que caia de uma borda em cima da personagem, ou dois
demónios dos dois lados, podem encurralá-la; é intencional, porque encostar a um demónio é ficar ao
alcance da mordida, e vigia-se nos playtests.

#### Crucifixo: componentes e modificadores de movimento

O crucifixo foi construído para não criar dependências entre sistemas, com padrões comuns na
indústria:

- **Componente** (Nystrom, 2014, capítulo "Component"). O crucifixo é uma cena própria
  (`scenes/characters/crucifix/crucifix.tscn`), filha da personagem. Lê o botão através do mesmo `PlayerInput` da
  personagem, pelo que um controlador automático, uma cena animada ou um teste também o controlam.
- **Modificadores de movimento.** A personagem não sabe que o crucifixo existe. Aceita
  modificadores (`MovementModifier`), cada um com uma fração da velocidade, uma fração da altura do
  salto e a indicação de que impede o salto, guardados pelo nome de quem os colocou. As frações
  multiplicam-se entre si, e basta um modificador para impedir o salto. O crucifixo coloca o seu ao
  ser erguido e retira-o ao baixar. O nível da preguiça poderá abrandar a personagem da mesma forma,
  e os dois efeitos acumulam-se. Preferiu-se esta solução a uma ligação direta da personagem ao
  crucifixo, que obrigaria a alterar a personagem a cada novo efeito. Um modificador é um
  `Resource`: avisa quando um dos seus valores muda (sinal `changed`), e a personagem, que o escuta
  enquanto o tem, aplica a mudança de imediato. Também se pode criar no Inspector e gravar, por
  exemplo para uma zona de um nível que abranda a personagem. A fração da altura do salto aplica-se
  multiplicando a velocidade de partida pela sua raiz quadrada, porque, com a mesma gravidade, a
  altura é proporcional ao quadrado dessa velocidade.
- **Ativação ao premir, com tolerância.** O crucifixo ergue-se no passo em que o botão é premido
  (`is_crucifix_just_pressed`) e mantém-se enquanto continua premido (`is_crucifix_held`), como é
  habitual nas habilidades. Isto resolve, sem estado extra, os botões que já vinham premidos do
  bloqueio, do menu principal ou da pausa: nenhum deles é um toque novo. Para um toque dado um pouco
  cedo não se perder, fica guardado durante o Raise Buffer Time, à semelhança da tolerância do
  salto.
- **Máquina de estados com tempos em passos de física.** O crucifixo tem três fases: pronto,
  erguido e bloqueado depois de esvaziar (`READY`, `RAISED`, `COOLDOWN`). A carga, o bloqueio e a
  tolerância contam-se em passos de física inteiros, como as tolerâncias do salto, para que os
  testes os verifiquem ao passo exato. A carga guarda-se em unidades inteiras: cada passo erguido
  gasta tantas quantos os passos do Cooldown Time, e cada passo em baixo devolve tantas quantos os
  do Max Use Time, para a carga encher de vazia a cheia exatamente no Cooldown Time, sem
  arredondamentos. Os sinais `cooldown_started` e `cooldown_finished`, a carga (`get_charge()`) e o
  tempo restante do bloqueio servem o HUD.
- **Componente `Repellable`** (`scenes/characters/components/repellable.tscn`), à semelhança dos *hitboxes* e
  *hurtboxes*. É uma `Area2D` que se coloca nos demónios e nas almas perdidas, com a camada
  `repellable` definida na cena. O crucifixo empurra apenas o que tem este componente e não conhece
  os scripts dos demónios nem das almas; estes recebem o sinal `repelled`, para reagir com uma
  animação ou largar uma alma agarrada. Sem mais nada, o empurrão segue a linha do crucifixo à
  posição do que empurra, que num demónio fica nos pés. A opção Along Floor, ligada nos demónios,
  torna-o horizontal: o crucifixo está 60 px acima dos pés da personagem, e, para um demónio no mesmo
  chão, aquela linha aponta para o chão. Como o movimento para no primeiro contacto, um demónio a
  100 px da personagem só se afastava 16 px em 2 s, e um demónio por baixo dela não se movia
  (medido). A opção fica desligada por omissão, para as almas, que voam. Nos demónios, o primeiro
  `repelled` desencadeia também o arremesso (ver "Afastamento pelo crucifixo").
- **Peso (Weight).** Tudo o que o crucifixo empurra tem um peso, obrigatório: um `Repellable` sem
  peso não arranca. O empurrão é a Repel Force (15000) a dividir pelo peso, em px/s. O peso de
  referência é o de um cão normal (10), e a força foi escolhida para que esse cão fique exatamente
  como estava.

  | O que é empurrado | Peso | Empurrão | Arremesso |
  |---|---|---|---|
  | Cão normal | 10 | 1500 px/s | 205 px |
  | Cão grande | 15 | 1000 px/s | 137 px (2/3) |
  | O cão maior | 1000 | não é alcançado (Ignores Crucifix) | não é atirado |
  | Guloso | 250 | 60 px/s | não é atirado |
  | Cascata | 8 | não é deslocada | pára na borda, como um guarda-chuva |
  | Cuspo | 4 | não é deslocado | ressalta na borda do raio |

  Os arremessos foram medidos no `test_big_dog.gd`: o cão normal e o grande aterram na proporção
  exata dos pesos. O cão maior ignora o crucifixo (Ignores Crucifix) e tem o peso máximo, 1000.
  Os cães são atirados a Throw Distance vezes 10 ÷ o seu peso, com a mesma altura.
  O guloso não é atirado: em direção ao crucifixo anda a 30 px/s em vez de 90, a afastar-se a
  150 px/s, e parado escorrega para fora do raio a 60 px/s (medido no `test_glutton.gd`). Com a
  opção Keeps To Floor, ligada nele, o empurrão pára quando o meio do corpo chega à borda do chão,
  para que nunca caia.
  O vómito não se desloca como um corpo: tem um `ReachRepellable`, que só guarda onde está o
  crucifixo e o seu raio, e o raio funciona como uma superfície. O cuspo ressalta na borda como uma
  bola numa parede: a parte do voo que ia contra o crucifixo inverte-se, com a mesma velocidade, e
  ele não ganha velocidade nenhuma. Depois cai e faz a poça fora do raio, sem fazer mal a ninguém.
  A cascata pára na borda do raio, como num chão, e fica um guarda-chuva sobre a personagem. Só no
  instante em que o crucifixo sobe, o que dela já estava dentro do raio respinga, uma vez: um pingo
  a cada largura da cascata, com a velocidade de queda que tinha nesse ponto, que ressalta como o
  cuspo e desaparece ao cair (medido no `test_glutton_vomit.gd`).
  Preferiu-se um peso no componente, comum a todos, a comportamentos à parte para cada bicho: um
  bicho novo precisa apenas de um valor no Inspector. As poças que já estão no chão não são
  empurradas e continuam a tirar SP.
- **Valores afináveis com o jogo a correr.** O `CrucifixStats` avisa quando o raio ou o
  abrandamento mudam, e o crucifixo aplica-os de imediato: o raio à área de afastamento e ao alcance
  da luz, que assim mostra sempre a área onde o crucifixo atua, e o abrandamento ao seu
  modificador.

Com o resto do jogo, o crucifixo comunica por sinais (`raised`, `lowered`, `ran_out`, `refused`,
`cooldown_started`, `cooldown_finished`, `lost` e `struck`), que o HUD e o som poderão
escutar e que a vibração já escuta.
Perdido, emite `lost` e sai do jogo (`queue_free`); o HUD retira o ícone ao receber esse sinal. A
exceção é o afastamento: o crucifixo empurra os demónios e as almas chamando o componente
`Repellable` de cada um (ver acima), sem conhecer os seus scripts.

O aviso de que o crucifixo vai baixar também vive no crucifixo. O `get_warning_progress()` diz
quanto do aviso já passou, de 0 a 1, e o `get_warning_pulse()` diz que parte do brilho a luz tem
nesse momento. A luz e o som do crucifixo erguido seguem o segundo, e a vibração lê o primeiro.
Assim, todos seguem o mesmo relógio, e um valor novo de Warning Time chega a todos. O volume do som
segue a parte do brilho que a luz tem, o que o baixa cerca de 8 dB na descida mais funda; só o volume
muda, porque mexer no tom soaria a avaria e chocaria com a música. O `_process` do
crucifixo só corre com ele erguido e só muda a energia da luz; ao baixar, a luz volta ao brilho da
cena. Custa cerca de 0,5 a 0,7 µs por frame. A fase da pulsação conta-se a partir do fim do uso, para
a descida mais funda coincidir com o instante em que o crucifixo baixa: contada a partir do início,
a luz estaria no brilho todo ao apagar-se.

O `struck` vem do sinal `area_entered` da área de afastamento, que o motor de física já calcula, e
diz-se uma vez por passo de física, por muitos que entrem nesse passo. O que já está no raio quando
o crucifixo se ergue conta nesse momento, e o que entra com ele em baixo não conta. Só conta o que o
crucifixo empurra, um `Repellable` com Target: um elemento que ele só alcance, sem o empurrar, não
conta. Ficou de fora comparar, em cada passo, a lista do que está no raio com a do passo anterior.
Essa comparação soma cerca de 4 µs por passo com 10 demónios no raio, 35 µs com 50 e 390 µs com 200:
com quatro vezes mais demónios, custa cerca de onze vezes mais, perto do quadrado. Com o sinal, um
passo em que nada entra não custa nada a mais. Os números deste parágrafo e do anterior vêm do
`measure_crucifix_repel.gd` (três execuções, 2026-11-14).

Com a personagem é diferente. O crucifixo recebe-a no Inspector (propriedade Player), lê o botão
através do `PlayerInput` dela, pergunta-lhe se está no chão e coloca e retira o seu modificador.
São chamadas de um nó filho para o pai, uma exceção à convenção "call down, signal up" (ver
"Convenções de código"). A razão é que o crucifixo precisa, em cada passo de física, do botão e do
estado da personagem, e um sinal serve para anunciar que algo aconteceu, não para pedir dados a cada
passo. Com essa referência já necessária, colocar o modificador através de um sinal genérico ligado
na cena seria um segundo caminho para a mesma ligação. A alternativa de a personagem escutar os
sinais do crucifixo e aplicar ela própria o abrandamento obrigá-la-ia a conhecer o crucifixo e a ser
alterada a cada novo efeito, que é o que os modificadores evitam. A ligação tem um só sentido, do
crucifixo para a personagem, cujo código não usa o crucifixo, e é atribuída na cena, sem caminhos
entre nós escritos no código.

Enquanto está erguido, o crucifixo pede em cada passo de física a lista do que está dentro do raio,
e o motor cria essa lista de novo a cada pedido. Em código que corre em cada passo, é boa prática não
criar listas novas, porque criá-las e libertá-las tem um custo; a alternativa seria o crucifixo
manter a sua própria lista, atualizada quando um demónio entra ou sai do raio. Antes de decidir,
fixou-se um limite de 0,05 ms por passo (50 µs, ou milionésimas de segundo), 0,3 % de um passo de
16,6 ms, e mediu-se o custo com o `measure_crucifix_repel.gd` (2026-10-19, três execuções). Os
valores incluem criar e libertar a lista:

| Demónios no raio | Muitas chamadas seguidas | Uma chamada por passo, no pior caso |
|---|---|---|
| 10 | 0,4 a 0,6 µs | 11 a 14 µs |
| 50 | 1,2 a 1,7 µs | 16 a 19 µs |
| 200 | 4,8 a 5,3 µs | 30 a 35 µs |

Chamadas seguidas encontram os dados na memória rápida do processador (cache). No jogo, outros
sistemas ocupam essa memória entre dois passos, e o pior caso, em que a memória rápida é ocupada
por completo antes de cada chamada, mede esse efeito. Mesmo assim, com 50 demónios o custo fica
cerca de 3 vezes abaixo do limite, e com 200 continua abaixo. Os valores foram medidos com o
executável do editor do Godot, num só computador. Em GDScript, a lista é libertada assim que deixa
de ser usada, sem as pausas de recolha de memória de outras linguagens. Manteve-se, por isso, a
solução mais simples; se um nível juntar muitos mais demónios num só raio, a medida volta a correr.

O `test_crucifix.gd` verifica os modificadores (a combinação, uma mudança com o modificador
colocado, a fração da altura do salto e a da velocidade no salto da parede), o abrandamento, o
bloqueio do salto, a tolerância antes de aterrar e antes do fim da espera, o toque dado demasiado
cedo, a parede, a saída do chão, a duração máxima, a carga gasta e recuperada ao passo exato, o
bloqueio ao esvaziar, o tempo mínimo em baixo entre toques rápidos, a pausa, a perda, o
afastamento, a camada da cena `Repellable` e a afinação com o jogo a correr. Usa um demónio de
substituição, que flutua à altura do crucifixo; o afastamento de um demónio no chão verifica-se no
`test_demon.gd`, com o crucifixo da personagem. O `test_crucifix_menus.gd` usa a cena principal,
com o crucifixo no botão esquerdo do rato pelo perfil Custom: com o botão premido durante a pausa
e mantido ao retomar com Esc, com um clique no Resume e com o botão premido desde o menu principal,
o crucifixo não se ergue até o botão ser largado e premido de novo no jogo. O
`test_crucifix_warning.gd` verifica o aviso: a luz com o brilho todo antes
dele e a pulsar entre os limites durante ele, mais funda no fim, a mais funda no último instante, e
sem passar a frequência; de volta ao brilho todo ao baixar, também quando o botão é largado a meio
do aviso; o volume do som a seguir a luz e de volta ao normal ao baixar; o aviso a 0 no instante
em que baixa; e o `_process` do crucifixo e dos seus sons só com ele erguido. Verifica
também que os valores do jogo pulsam três vezes por segundo ou menos.

#### Encanto: componente, regras puras e estado próprio nos demónios

O encanto (#290) é um upgrade: com ele, o botão do crucifixo paralisa durante alguns segundos os
demónios num raio à volta da personagem, e depois o encanto tem de recarregar. Segue a organização
do crucifixo:

- **Componente.** O encanto é uma cena própria (`scenes/characters/charm/charm.tscn`), filha da
  personagem, que lê o botão do crucifixo pelo mesmo `PlayerInput` (ADR 0063: os poderes herdam
  esse botão). A personagem não sabe que ele existe. O toque é ignorado enquanto houver crucifixo,
  que é quem usa o botão, com a personagem morta e numa conversa. Sem crucifixo e sem o upgrade, o
  toque é recusado e ouve-se o som de indisponível.
- **Regras sem nós.** A recarga e a onda estão na classe `CharmRules`, que não usa nós nem a árvore
  de cena, contadas em passos de física inteiros, como as do agarrão, para os testes as verificarem
  ao passo exato. A recarga conta a partir do uso.
- **Onda.** Ao usar, um anel de luz cresce do círculo que envolve o corpo da personagem até ao raio
  (por omissão, 480 px em 0,25 s). Cada demónio é paralisado quando o anel chega ao ponto mais
  próximo da sua caixa, e não todos no mesmo passo, para o efeito se ler como vindo da personagem. Os
  candidatos vêm de uma `Area2D` circular que deteta a camada dos inimigos. O anel tem a orla em
  tinta e o centro claro, deforma o cenário por trás numa faixa de 60 px, acende uma luz que cresce
  com ele e gasta-se com ruído ao desaparecer; nove estilhaços saem da personagem ao mesmo tempo. A luz e o
  brilho seguem a opção Flashes; a deformação, a separação de cor e os estilhaços desaparecem com
  Reduce Motion. No nível iluminado, a luz da onda acende também a rocha, o fundo e a personagem, como
  a do crucifixo: o rig de iluminação dá às duas as mesmas máscaras (`LIGHTS_ON_EVERYTHING`), para a
  onda se ler como luz no espaço e não como um desenho por cima do ecrã.
- **Shader dos estilhaços e dos fiapos.** O `charm_shard.gdshader` foi escrito para o encanto a
  partir do protótipo de partículas da iluminação (#261), só com o que o encanto usa: o losango
  roído pelo ruído e o traço a tinta. O encanto deixa assim de usar o shader do protótipo, que a
  #261 ainda pode mudar. Numa verificação pontual a 3/12, comparado com o protótipo em capturas com
  as mesmas sementes e idades, deu a mesma imagem (14 062 píxeis desenhados, nenhum diferente); o
  script dessa comparação não ficou no repositório.
- **Aspeto dos paralisados.** Cada demónio tem um nó `CharmedLook`, filho do seu sprite, que só se
  desenha enquanto o demónio está paralisado. Copia o frame do sprite e pinta-o por cima: o corpo
  passa a um tom escuro de tinta, atravessado por faixas claras que sobem, e soltam-se dele fiapos
  de tinta. A animação do demónio para no frame em que foi apanhado. No último 1,5 s (ou durante
  todo o encanto, se durar menos), a pintura desfaz-se dos pés para a cabeça ao ritmo do tempo que falta e o demónio reaparece por baixo; se o
  encanto acabar mais cedo, o corte faz-se em 0,3 s. Substitui o tom cor-de-rosa e o anel sobre a
  cabeça da primeira versão. Com Reduce Motion, as faixas param e não há fiapos; o brilho das faixas
  segue a opção Flashes. É um nó por cima do sprite, e não um material novo no próprio sprite,
  porque esse material já pertence ao `SinkingDrawing` (o afundar no chão), que o rig de iluminação
  reconhece para lhe pôr o contorno. Por cima, não entra em conflito com nenhum dos dois e o
  demónio original volta a ver-se quando a pintura se desfaz.
  O custo é desenhar o demónio duas vezes enquanto está paralisado.
- **Custo.** Medido com o `tests/measures/measure_charm.gd` (seis cães e um guloso ao alcance,
  sobre uma camada de rocha na máscara 2 que a onda acende, como no nível; janela de 1920 × 1080,
  sem sincronização vertical, três execuções a 3/12): 0,38 a 0,44 ms por frame durante a onda (0,16
  a 0,17 ms de CPU e cerca de 0,08 ms de GPU no desenho) e 0,44 a 0,47 ms com os sete demónios
  paralisados (cerca de 0,15 ms de CPU e 0,05 ms de GPU); o `CharmedLook` gasta cerca de 7 µs por
  demónio e por frame. Acender a rocha não mudou o GPU da onda (0,076 a 0,078 ms sem ela acesa). No
  nível 1 iluminado (`measure_charm_level1.gd`, ao lado do primeiro cão, cinco execuções), a onda
  apanhou três cães e o frame médio ficou em 6,08 a 6,62 ms, contra 6,06 a 6,47 ms antes de
  carregar no botão; o pior frame da onda, na primeira vez que o encanto se usa, ficou em 7,5 a
  9,5 ms, contra 8,3 a 9,4 ms antes, pelo que acender também os tiles, a orla de pedra e o fundo
  não para o jogo.
- **Parâmetros por instância.** Os parâmetros por instância dos shaders (`instance uniform`)
  guardam-se num buffer global do renderer. Cada nó que recebe um material com eles reserva 16
  lugares nesse buffer (lido em `drivers/gles3/storage/material_storage.cpp` do Godot 4.7.2, tal
  como o tamanho do buffer) e, pelo que se mediu, só os devolve quando é libertado: tirar-lhe o
  material não chega. O buffer tem o tamanho
  máximo de um uniform buffer da placa gráfica a dividir por 16 bytes: no computador onde se mediu,
  4096 lugares, ou seja, 256 nós; o `buffer_size` das Project Settings não o aumenta no renderer
  Compatibility. Com o corpo e os seis fiapos de cada cão sempre postos, os 98 cães do nível 1
  pediam 686 nós: cada carregamento do nível dava 448 erros «Too many instances» (cada um seguido de
  outro da mesma causa) e o primeiro frame levava 1641 a 1810 ms. Por isso, o corpo dos paralisados
  deixou de usar parâmetros por instância: cada demónio tem uma cópia do material, com parâmetros
  normais, que não ocupam lugares, e as afinações de um `CharmedLook` valem só para o seu demónio.
  Os fiapos continuam no shader dos estilhaços, com parâmetros por instância, mas criam-se em cada
  encanto e libertam-se quando a pintura se esconde, pelo que só ocupam lugares enquanto se
  desenham: seis nós por paralisado. Com os nove estilhaços da onda sempre postos, os 256 nós deixam,
  pela conta, cerca de 41 paralisados ao mesmo tempo; numa placa com o mínimo que o OpenGL garante
  para um uniform buffer, 16 KB, seriam 64 nós e nove paralisados. Os fiapos e os estilhaços podiam
  não ocupar lugar nenhum: os dois valores de cada um (a idade e a semente) cabem no `modulate`, como
  o fumo dos cães já faz com um valor (`proto_smoke_stamp.gdshader`). Não se fez porque obrigava a
  mudar o shader que a onda partilha, e o limite fica seis vezes acima do máximo medido (três cães
  por encanto no nível 1, sete na cena de medição); passa a compensar se o encanto crescer nos
  níveis 2 e 3. Uma
  primeira correção só tirava o material ao esconder a pintura: os carregamentos deixavam de dar
  erros, mas, com os cães a ser encantados e soltos, os erros voltavam ao quarto lote de dez cães. O
  `measure_charm_slots.gd` encanta e solta 60 cães e conta os erros: 24, 70 e 70 nos lotes 4 a 6
  com o código anterior, 0 agora. Os 24 batem com lugares nunca devolvidos: ao quarto lote, 40 cães
  de sete nós pedem 280 nós para 256. Com os sete paralisados, o frame ficou 0,03 a 0,05 ms mais caro do
  que antes desta troca (0,41 ms); a causa provável é haver um material por demónio em vez de um
  só, o que não foi medido à parte. O
  carregamento dá 0 erros e o primeiro frame do recomeço leva 460 a 509 ms (`measure_restart.gd`,
  duas execuções de cinco recomeços).
- **Aquecimento dos shaders.** Na primeira vez
  que o jogo corre num computador, sem a cache de shaders do Godot, compilar o shader dos paralisados
  parava o primeiro encanto cerca de 100 ms. Por isso, a onda desenha esse shader uma vez, invisível,
  quando a personagem entra em cena, com e sem luz, as duas variantes que o renderer Compatibility
  compila para um sprite (lido no código do Godot 4.7.2, `drivers/gles3/rasterizer_canvas_gles3.cpp`
  e `shader_gles3.h`). A compilação passa para a entrada da personagem (cerca de 110 ms nesse
  frame, só nessa primeira execução) e o pior frame da onda desce de 103 a 122 ms para 2 a 5 ms.
  O shader dos estilhaços e dos fiapos aquece com o primeiro estilhaço: a frio, a entrada da
  personagem levou 81 a 99 ms e a fase dos paralisados não parou (pior frame de 1,4 ms).
  Duas condições faziam o aquecimento falhar sem aviso. Com a interpolação de física, que o projeto
  tem ligada, o frame em que o nó entra em cena não compilava o shader (observado na medição; a causa
  dentro do motor não foi confirmada); desligá-la nesse nó, como já se fazia no anel e nos
  estilhaços, resolveu. E, quando a personagem entrava num passo de física, o
  aquecimento escondia-se antes do primeiro desenho; agora só se esconde depois de um desenho.
- **Estado próprio nos demónios.** O cão e o guloso ganharam um estado `CHARMED` nas suas máquinas
  de estados. A entrada passa pelo método `charm()` da classe comum `DemonBase`, que conta o tempo;
  cada família decide o que larga ao entrar. O cão solta a mordida e não volta a armar a mordida nas
  costas; o guloso, ao sair do vómito, corta o jorro (o cuspo já lançado e as poças continuam).
  Paralisado no chão, o demónio fica parado e virado para a personagem; apanhado no ar,
  segue o salto até aterrar, para não cair a pique num buraco. No fim volta a perseguir ou ao seu
  caminho.
  Preferiu-se um estado novo ao `STUNNED` que já existia, que deita o cão e o põe a recuperar, porque
  o encanto deve ler-se como um feitiço e não como um golpe.
- **Agarrão.** Quando todos os demónios que agarram a personagem ficam paralisados, ela solta-se,
  com a mesma invulnerabilidade de uma fuga normal. Vale também para um cão que a agarre a meio da
  onda e seja alcançado depois.

A duração, o raio e a recarga estão no `charm_stats.tres`; os valores por omissão (8 s de duração,
480 px de raio e 12 s de recarga) são valores de partida, a afinar a jogar, e não decorrem de uma
regra de design. A duração não se explica pela fuga: os cães do nível 1 perdem a personagem a
1600 px (o maior a 1630 px, o que guarda o tutorial a 600 px), e ela, à velocidade máxima de
600 px/s, precisa de pelo menos 2,7 s para os percorrer, mais o tempo de arrancar. As cores, a espessura e a deformação do
anel, a luz e os estilhaços estão no nó `Wave` (`charm_wave.tscn`); as cores, as faixas, o desfazer e os
fiapos dos paralisados, no `CharmedLook` (`charmed_look.tscn`). Os bosses não usam `DemonBase` e
não são afetados. O
`test_charm_rules.gd` verifica a recusa sem o upgrade, o toque ignorado, a onda, a recarga ao passo
exato e o alcance da frente. O `test_charm.gd` usa a personagem e demónios reais: a recusa com o
som, o botão deixado ao crucifixo, um cão paralisado durante a duração e de volta à perseguição, a
ordem da onda, o guloso a parar o jorro, o agarrão desfeito no toque e a meio da onda, a mordida
nas costas contida, o cão apanhado no ar, a recarga ao passo exato, o desenho parado no fim, a
conversa e a personagem morta. O `test_charm_looks.gd` verifica o aspeto: os fiapos ausentes até
ao primeiro encanto, libertados quando a pintura se esconde e criados de novo no encanto seguinte, o
material de cada demónio só seu e sem parâmetros por instância, o espelho com o demónio, o desfazer a meio do último 1,5 s, a pausa
a meio do desfazer, que o suspende, o segundo encanto, que repõe a pintura inteira, o Reduce Motion
nas faixas, nos fiapos e nos estilhaços, o corte quando o encanto acaba mais cedo e o encanto mais
curto do que o desfazer. O `test_charm_wave_light.gd` carrega o nível 1 iluminado e verifica que
as luzes do crucifixo e da onda acendem a rocha; que, sem a luz da onda, o rig escreve um erro e a
do crucifixo continua a acender tudo; e que, com a opção Flashes a zero, a luz da onda não acende.
As três medições correm com janela, porque sem ela o Godot não desenha. O `measure_charm.gd` falha
se o aquecimento não chegar a ser desenhado ou se desenhar com outro shader que não o dos
paralisados e dos fiapos; o `measure_charm_slots.gd` falha se encantar e soltar 60 cães der algum
erro; o `measure_charm_level1.gd` falha se as duas pressões não usarem o encanto.

#### Poderes: troca, estômago e imps

- **Troca.** O poder ativo é guardado no `GameState`, pelo que se grava e sobrevive à morte. O último
  upgrade recebido fica ativo, e as duas teclas de troca percorrem os poderes nos dois sentidos. Só o
  poder ativo responde ao botão; o outro continua a recarregar. O HUD mostra o poder ativo e acende a
  seta do lado da troca.
- **Ofertas.** A Asmodeu oferece o encanto no fim do nível 1. O Belzebu
  (`scenes/characters/demon/beelzebub/`) e o seu diretor ficam prontos a oferecer o estômago, à
  espera do nível 2.
- **Estômago.** Cada dentada solta estilhaços laranja, com o shader dos do encanto, e acende um
  vórtice na barriga que encolhe com o SP extra: um golpe de 10 SP deixa-o a 60 %. O vórtice roda no
  próprio shader, sem trabalho por frame no script. Com Reduce Motion, não há estilhaços e o vórtice
  fica parado. A dentada e a dentada em falso têm cada uma o seu som, que começa com a tecla (ver
  "Sons no mundo: o guloso, os portões, os imps e as plataformas").
- **Imps encantados.** O encanto deixa o imp parado a olhar para a personagem, com o saco à vista, e
  rouba-se de qualquer lado.
- **Imps furiosos.** Um imp roubado fica furioso durante 8 s: persegue a personagem mesmo sem
  dinheiro, a 560 px/s (a personagem corre a 600), até 1200 px do posto, vê-a num círculo de 420 px
  à sua volta e cada toque tira 20 SP. Depois acalma e volta à perseguição normal (5 SP por toque).
  O encanto e o crucifixo continuam a pará-lo.

Os testes são o `test_power_swap.gd`, o `test_soul_hud_powers.gd`, o `test_gift_offers.gd`, o
`test_stomach_look.gd`, o `test_imp_charm.gd` e o `test_imp_fury.gd`.

#### SP: componente e dados

Os SP são um nó-componente, `SoulPoints` (`scenes/characters/player/soul_points.gd`), filho da personagem, com os
valores num `Resource`, `SoulPointsStats`, como o movimento e o crucifixo. A personagem recebe-o no
Inspector (propriedade Soul Points), para que tudo o que a fere ou cura o encontre através dela.
Separado da personagem, o componente testa-se sem ela e não acrescenta mais um sistema ao script da
personagem, que já reúne o movimento. Um componente de vida genérico, partilhado com os demónios,
ficou de lado: só se justifica quando um segundo sistema precisar dele, e os demónios não têm vida,
porque a personagem não ataca.

- **Sinais.** Num golpe, o componente emite `damaged`, `sp_changed`, `low_changed` e `depleted`, por
  esta ordem; o `low_changed` só quando os SP passam o limiar, num sentido ou no outro, e o
  `depleted` uma única vez. O `depleted` vem por último para que a barra e o som já tenham recebido
  o valor final quando a morte começar. A barra, os sons, os avisos e a morte poderão escutá-los
  sem que o componente conheça nenhum deles. Uma quantidade negativa, infinita ou indefinida
  (NaN) é um erro e não altera nada.
- **Regeneração no passo de física.** A pausa depois do dano e a subida da velocidade contam-se em
  passos de física inteiros, como as tolerâncias do salto, para que os testes as verifiquem ao passo
  exato. A velocidade de cada passo é uma interpolação linear entre a velocidade inicial e a final,
  pela fração já decorrida do tempo de subida; essa conta pertence ao `SoulPointsStats`, e o
  componente apenas conta os passos. Um golpe põe a contagem a zero; a cura não. Com o jogo em
  pausa, a regeneração para com o nível.
- **Valores afináveis com o jogo a correr.** O `SoulPointsStats` avisa quando o máximo ou o limiar
  mudam, e o componente aplica-os de imediato: um máximo mais baixo do que os SP atuais desce-os
  com ele.

O `test_soul_points.gd` verifica o componente sem personagem: os limites de 0 e do máximo, os
sinais e a sua ordem, o SP baixo, o fim dos SP, as quantidades inválidas, um máximo diferente só
com dados, a pausa depois do dano, a subida da velocidade, a pausa do jogo e a velocidade que o
overlay mostra. Os casos usam valores próprios, pelo que afinar o `.tres` não os altera. O
`test_crucifix.gd` verifica que um segundo com o crucifixo erguido dá 5 SP à personagem, através da
ligação da cena.

#### Demónio: estados, dados e famílias de personagens

Todos os demónios que perseguem a personagem, em todos os níveis, usam uma só cena,
`scenes/characters/demon/demon.tscn`, com os valores num `Resource`, `DemonStats`, como o movimento, o crucifixo e os
SP. Cada ataque é outro `Resource`, `DemonAttack`, e o `DemonStats` tem a lista dos ataques do
demónio. Os do nível 1 estão em `scenes/characters/demon/lust_demon_stats.tres`, e os do cão grande, iguais exceto no
dano, em `scenes/characters/demon/big_demon_stats.tres`; os demónios de um nível novo são
outro ficheiro com os mesmos campos, outros ataques e outra arte, sem código novo.

As personagens dividem-se pelo que fazem, e não pela história: as que perseguem usam esta cena, e as
que falam sem perseguir (o demónio do tutorial, as almas e os bosses) têm ou terão cenas próprias. O que
as duas famílias partilham são componentes, como o `Repellable`, e não uma classe-mãe. Uma
classe-mãe comum ficaria quase vazia e não serviria uma personagem das duas famílias, como uma alma
que fala e que o crucifixo afasta. Pela mesma razão, o demónio do tutorial, que fala e não persegue,
não é esta cena com a perseguição desligada.

O demónio do tutorial, a Velvet (`scenes/characters/demon/tutorial_demon.tscn`), é um cão que passeia
na sua zona: anda 128 px para cada lado do sítio onde está no nível (no nível 1, entre o bloco de 5 tiles e o de 4,
anda 48 px: `walk_reach`), a 88 px/s, e descansa 1,5 s em
cada ponta (grupo Walk do Inspector). Enquanto o homem está na Talk Area dela, ou enquanto fala, fica
parada e virada para ele. A Talk Area não acompanha o passeio, para que o sítio onde a conversa começa
não dependa do momento em que o homem chega. Na primeira vez, o homem pára ao entrar na Talk Area, sem
corrida nem salto, e a conversa só começa quando ele pisa o chão; o tronco dela também conta como chão. Se ele
sair da Talk Area antes de pisar o chão, fica livre outra vez e ela continua à espera. Ao descer do bloco de 5 tiles a correr,
entra na Talk Area ainda no ar, cai a direito e a conversa começa no chão do corredor, em x = 1541,
0,28 s depois de sair do bloco, também com ela na ponta esquerda do passeio
(`test_velvet_talk_again.gd`). Antes, a conversa começava no ar e o homem caía cerca de 235 px com o
balão aberto. Fica por resolver um caso, não medido: quem salta do bloco de 5 tiles pode passar por cima da Talk Area
e entrar nela já sobre o tronco dela; cai-lhe então nas costas, e a conversa começa aí. O frame da folha segue o chão percorrido, 13,5 px por frame, para que as patas não
escorreguem a nenhuma velocidade. Ela anda sem colidir, por isso a zona tem de ser chão plano. A caixa
de colisão cobre o tronco (96 × 66 px), sem a cabeça nem a cauda.
Depois de cada conversa, a tecla "Talk" e a ação de interagir ficam desligadas enquanto o homem
continuar na Talk Area; voltam quando ele sai e se mostram quando regressa (#352). Antes, a tecla
reaparecia logo no fim da conversa, com o homem ainda ao pé dela, e parecia pedir que se falasse
outra vez (`test_velvet_talk_again.gd`).

- **Um objeto por estado.** Os catorze estados (`IDLE`, `CHASE`, `WARNING`, `LUNGE`, `RETREAT`,
  `GRAB`, `THROWN`, `REPELLED`, `STUNNED`, `RETURN`, `OUT_OF_REACH`, `PATROL`, `ALERT` e `SEARCH`)
  continuam a ser uma
  enumeração no `demon.gd`, que a arte, o som e os testes leem, mas o que o demónio faz em cada um
  está num objeto próprio, uma classe derivada de `DemonState`, em `scenes/characters/demon/states/` (o padrão State).
  Com a ronda e o "fora de alcance", o `demon.gd` chegou às 825 linhas, e sete estados partilhavam
  um mesmo contador de passos, posto a zero à mão antes de cada mudança. Agora, cada estado guarda os
  seus contadores e diz o que prepara ao começar e o que arruma ao sair. O demónio cria os
  objetos uma vez, ao entrar na cena, e muda de estado só por um método, `change_state`, que liga ou
  desliga a `Hitbox` e avisa a arte e o som. Os estados usam o corpo, os sentidos e os ataques do
  demónio pelos métodos cuja documentação começa por "For its states". Os objetos não são nós da
  cena: assim o `demon.tscn` não muda, cada demónio não ganha doze nós (600 com 50 demónios) e os
  valores continuam todos no `DemonStats`. O alerta e a procura, que o desenho do nível 1 pedia,
  entraram assim: dois ficheiros novos, cada um com o seu nome na enumeração e a linha que o cria
  no `demon.gd` (ADR 0035). O alvo e a memória passaram depois para um componente (ver "Alvo e
  memória num componente"); a escolha do ataque, a mordida e a perseguição continuam no
  `demon.gd`. A divisão em objetos não alterou o
  comportamento: os 105 casos do
  `test_demon.gd` passam sem alterações. Também não alterou o custo: com 50 demónios a perseguir, o
  tempo dos scripts por passo foi, em mediana de quatro execuções alternadas, 0,87 ms antes e
  0,86 ms depois.
- **Ataques como dados.** Cada `DemonAttack` guarda o alcance, a diferença de altura, o aviso, as
  distâncias, a antecipação (Lead), a altura e o tempo do salto, a recuperação, a probabilidade e a
  animação. A ordem na lista é a prioridade: com a personagem ao alcance dos dois ataques, o demónio
  usa o primeiro, a mordida. A mordida a correr é o mesmo `Resource` com o Keeps Chasing ligado, e
  não uma subclasse: com dois ataques, um interruptor nos dados chega, e um ataque novo que caiba
  nestes campos não pede código. Ao arrancar, o demónio confirma que a animação de cada ataque
  existe na lista das animações da arte.
- **Probabilidade por segundo.** O Chance Per Second é a probabilidade de o ataque começar em cada
  segundo em que a personagem está ao alcance. Em cada passo de física, de Δt segundos, o demónio
  sorteia com a probabilidade 1 − (1 − p)^Δt, o que dá a mesma probabilidade por segundo a qualquer
  frequência de física. O `test_demon.gd` verifica-o a 60 e a 120 passos por segundo, na fórmula e
  no sorteio do próprio demónio: com uma semente fixa e p = 0,5, o ataque começou em 48 % e em
  49,7 % de 1000 segundos. Com probabilidade 1, todos os demónios saltavam à mesma distância e eram
  fáceis de prever. Cada demónio tem o seu gerador de números aleatórios, com uma semente tirada do
  gerador global, para que demónios colocados no mesmo passo não ataquem juntos.
- **Pontaria.** No início do aviso, o demónio calcula onde a personagem vai estar quando ele
  aterrar. Usa a velocidade dela, que mede pela diferença de posição em cada passo de física, e não
  lendo o script da personagem: assim, uma plataforma que a transporte também conta, e o demónio
  não depende dela. O Lead, de 0 a 1, diz quanto dessa velocidade conta. O tempo até aterrar
  depende da distância do salto (ver o ponto seguinte), e a distância depende de onde ela vai estar
  nesse momento; escrito em u, a raiz quadrada da distância, isto dá uma equação de segundo grau, e
  a raiz positiva dá a distância. O salto fica entre 200 e 420 px, e não acontece se, quando o
  demónio aterrar, ela estiver ao nível dele ou atrás. A pontaria fica fixa até ao fim, como a
  direção. No `test_demon.gd`, com os valores do teste, o salto aterrou a 2,3 px de uma personagem
  parada e a 3,0 px de uma que se afastava a 50 px/s.
- **Alvo e memória num componente.** O que o demónio sabe da personagem que persegue está no
  `DemonTarget` (`scenes/characters/demon/demon_target.gd`): a caixa e a `Hurtbox` dela, a velocidade a que anda, há
  quantos passos não a vê, e onde e quando a viu pela última vez. O componente só guarda e conta; é
  o `demon.gd` que decide desistir, procurar ou atacar. Ao largar a personagem, guarda o último
  sítio onde a viu, que é para onde a procura vai. Não é um nó da cena, pelas razões dos estados.
  Testa-se sozinho, sem cena (`test_demon_target.gd`), e os 112 casos do `test_demon.gd` passam sem
  alterações. Custa cerca de 1,6 µs por demónio e por passo: com 50 a perseguir, o tempo dos
  scripts foi, em mediana de quatro execuções alternadas, 0,91 ms antes e 0,99 ms depois, dentro do
  orçamento (ADR 0037).
- **Sentidos num componente.** O que o demónio percebe da personagem está no `DemonSenses`
  (`scenes/characters/demon/demon_senses.gd`): uma área circular, do raio do Sight Distance, encontra-a, e um raio
  confirma que nenhuma parede está entre os olhos do demónio e o meio dela ou, se esse estiver
  tapado, a cabeça. Com um só ponto, uma personagem numa plataforma ficava escondida pela própria
  plataforma. O componente diz também se o demónio repara nela (à frente, ou atrás até ao Sight
  Behind Share do alcance) e se ele está no ecrã: o retângulo do ecrã sai da transformação da
  câmara, que inclui o zoom das zonas. O `VisibleOnScreenNotifier2D` do Godot ficou de lado
  porque depende do desenho do ecrã, que não existe nos testes sem janela. Sem câmara, como nos
  testes, todo o mundo conta como ecrã. O componente recebe os nós que já existiam por `@export`,
  e por isso a cena não mudou de forma. O demónio só lhe faz perguntas, e o componente nunca o
  move. A cabeça está sempre ligada: só alarga o que o demónio vê, e nenhum dos casos de teste
  anteriores mudou de resultado. O alcance para trás, o ecrã e o regresso ligam-se por valores no
  `DemonStats` que, por defeito, mantêm o comportamento antigo (ADR 0032). A cabeça conta só com a
  personagem dentro da área: numa perseguição para lá do Sight Distance, conta só o meio. Um segundo raio, curto e à frente dos
  pés, procura o chão: deteta as bordas durante a perseguição e, antes do aviso, percorre o caminho
  do salto de 24 em 24 px, meia largura da personagem, para que nenhum buraco escape. Percorre-o até
  ao ponto mais distante onde o salto pode aterrar, a distância pedida mais meio passo de física
  (ver o ponto seguinte). Quando a procura parava na distância pedida, um demónio com um salto
  rápido (0,05 s até ao ponto mais alto) ia parar a 452,3 px, além do fim de um chão de 424 px, e
  caía (medido no `test_demon.gd`, antes da correção).
- **Salto calculado a partir do desenho.** O ficheiro de dados indica a altura e a distância do
  salto mais longo e o tempo até ao ponto mais alto. O código calcula a partir deles a velocidade de
  partida e uma gravidade própria do salto, o mesmo método do salto da personagem (Pittman, 2016).
  Com a gravidade do projeto, a altura fixava a duração: o primeiro salto, de 40 px, durava 35
  passos (0,58 s), lento demais para uma investida. Com uma gravidade própria, a altura e a rapidez
  afinam-se em separado. Os saltos mais curtos usam a mesma gravidade e o mesmo ângulo: a altura
  diminui na proporção da distância, e o tempo até ao ponto mais alto com a raiz quadrada dela (de
  h = g·t²/2). Ficaram de lado duas alternativas: o mesmo tempo no ar para todos os saltos, em que
  um salto de 200 px andava a 650 px/s, mais devagar do que a personagem corre, e a mesma velocidade
  para todos, que obrigava a mudar a gravidade de salto para salto, e o demónio deixava de ter um
  peso que o jogador aprende.
  Medido pelo `measure_demon.gd` com os valores do nível 1, num salto de 200 px a uma personagem
  parada: 15,22 px de altura (15,2 pela conta) e 0,217 s desde a partida até estar de novo no chão.
  A distância já não se mede aí, porque o demónio para encostado à personagem, a cerca de 122 px; o
  `test_demon.gd` verifica-a com a colisão entre os dois desligada. A física avança em passos inteiros, e o chão trava o demónio até um passo
  depois de ele lá chegar. Por isso, a velocidade horizontal conta com meio passo a mais, e o salto
  aterra até meio passo antes ou depois da distância pedida; neste salto, meio passo são cerca de
  8 px, pela conta. Na subida, a velocidade leva uma correção de meio passo de gravidade: sem ela,
  um salto de 40 px em 0,15 s subiria 44,44 px (medido no `test_demon.gd`).
- **Lógica separada do aspeto.** O demónio só anuncia o que faz, pelos sinais `state_changed`,
  `warning_started`, que diz que ataque vem, e `attack_landed`, quando a pancada acerta. A arte e o
  som escutam-nos. Hoje, o retângulo
  provisório (`demon_placeholder.gd`) muda de forma e de cor no aviso, por uma ligação feita na
  cena, e sai quando a arte chegar. A forma, e não só a cor, distingue a mordida do salto, para
  quem não distingue as cores. A marca por cima da cabeça (`demon_mark.gd`) e os sons
  (`demon_sounds.gd`) escutam da mesma forma, sem que o `demon.gd` mude (ADR 0040).
- **Afastamento pelo crucifixo.** O demónio tem o componente `Repellable` (ver "Crucifixo:
  componentes e modificadores de movimento"). O toque do crucifixo erguido atira-o uma vez, em
  qualquer estado, para longe do crucifixo, com os mesmos valores do arremesso de quando a
  personagem se solta (o grupo Thrown do `DemonStats`); no ar, só na horizontal. Depois de aterrar,
  fica parado durante o Repelled Time, contado nos seus próprios passos de física, pelo que uma
  pausa não o encurta. Antes, o crucifixo empurrava-o enquanto estivesse no raio, e contar a
  duração a partir do último empurrão obrigava a ter em conta a ordem pela qual os dois nós corriam
  em cada passo; com um só toque, o demónio conta apenas os seus próprios passos. O arremesso nunca
  sobe a meio de um salto: um empurrão a meio de um salto rápido chegou a levar o demónio
  a 133,66 px de altura, acima dos degraus que o travam (medido no `test_demon.gd`, antes da
  correção).
- **Pancada e agarrão em componentes.** O ataque passa por dois componentes de `scenes/characters/components/`: a
  `Hitbox`, no demónio, na camada `enemy_hitbox`, ligada só enquanto o ataque pode acertar e com o
  dano e o arremesso do ataque; e a `Hurtbox`, na personagem, na camada `player_hurtbox`, que é a
  única que procura. Na personagem, o `HitReaction` decide entre tirar SP e agarrar, o `GrabEscape`
  conduz o agarrão, as `GrabRules` contam os toques e o tempo, o `InvulnerabilityBlink` faz piscar o
  desenho e o `GrabPrompt` mostra o que premir. As `GrabRules` não usam nós nem cenas, e por isso o
  `test_grab_rules.gd` verifica-as sozinhas, a 60 e a 120 passos por segundo. O demónio não conhece
  o código da personagem: um inimigo novo só precisa de uma `Hitbox`. Para a imobilizar, o
  `GrabEscape` junta um modificador de movimento, o mesmo do crucifixo, que lhe tira a corrida e o
  salto, a um `hold_still()` do `Player`, que lhe anula a velocidade horizontal e a subida, acaba o
  voo de uma pancada, a tira de uma parede e impede que, de pé em cima de um demónio, seja empurrada
  para o lado. O modificador sozinho não chegava: a travagem da corrida é proporcional à velocidade
  máxima, e com a velocidade máxima a 0 a personagem agarrada continuava a 720 px/s (medido no
  `test_grab_escape.gd`, antes da correção). A invulnerabilidade da `Hurtbox` pode deixar entrar
  uma `Hitbox` que a penetre: o piscar depois de uma pancada deixa entrar os ataques dos demónios
  do nível 1, e o segundo depois de um agarrão não deixa entrar nenhum (ADR 0055), salvo a mordida
  nas costas dos cães, que entra em qualquer invulnerabilidade, mas não com a `Hurtbox` fechada
  (ADR 0056). A mordida nas costas usa as mesmas peças. O `DemonBackBite`
  (`scenes/characters/demon/demon_back_bite.gd`) procura o corpo da personagem num espaço com a largura do cão e
  48 px de altura, por cima das costas, alto o bastante para a encontrar antes de ela aterrar, mesmo
  a cair à velocidade máxima. Liga a sua `Hitbox` em cada passo em que ela está em cima do cão,
  segundo a colisão do último movimento dela, desde que tenha passado Back Bite Interval desde a
  última mordida nas costas que a acertou, de qualquer cão (#271). Guarda esse passo num registo
  partilhado por todos os cães, pelo identificador da personagem, e por isso dois cães nunca a
  mordem mais depressa do que um. Nunca morde quem só lhe toca de lado ou por baixo, nem quem o
  atravessa. A primeira mordida a acertar arruma as que outros cães tenham ligado para ela, e assim,
  entre dois cães, só um morde de cada vez. Enquanto a mordida está ligada, o cão está no grupo
  `can_be_stood_on` do `KnockOff`, e a personagem não é empurrada para fora dele. Só a personagem
  pede ao `KnockOff` que poupe esse grupo; os demónios só verificam a camada da personagem, que
  nunca está no grupo. Ao ligar a mordida, o `_aim()` procura a saída mais curta de cada lado entre
  os cães do grupo que estão no mesmo chão, com uma folga de 16 px porque eles se mexem, e dá à
  `Hitbox` o lado, a distância e a altura do salto. Só faz estas contas quando morde. A
  `Hitbox` só entra na física enquanto está ligada, e num demónio sem a mordida o `DemonBackBite`
  fica todo fora da física. Um cão que ainda não a tinha visto e a agarra pelas costas fica com ela
  como alvo, porque o GRAB larga quem não tem alvo (ADR 0056).
- **Matilha sem coordenador.** Cada demónio decide sozinho, com uma área que encontra os outros
  demónios à sua frente, um sorteio próprio da espera antes de atacar e velocidades próprias. A vez
  de atacar (ADR 0053) também dispensa um nó coordenador no nível: os demónios partilham um registo,
  uma variável estática da classe `Demon`, com a lista dos que têm a vez de atacar cada personagem.
  Cada um sai da lista quando morde, quando deixa de poder atacar ou de chegar mais perto dela e
  quando sai da cena, e a lista
  de uma personagem apaga-se quando fica vazia, para que nenhum lado fique bloqueado por um demónio
  que já não ataca. O número de demónios por lado está no `.tres` (Attackers Per Side, 1 no nível
  1); com 0, atacam todos ao mesmo tempo. Quando o agarrão está cheio, a `Hurtbox` fecha-se, um estado separado da invulnerabilidade, para que
  nenhuma pancada entre sem que a personagem pisque. O demónio guarda a `Hurtbox` da personagem ao
  começar a persegui-la e não ataca enquanto nenhuma pancada sua pode entrar.
- **A personagem antes dos demónios.** No Godot, cada corpo vê os outros onde eles estavam no
  início do passo. Com a personagem e o demónio a colidir, isso deixava o demónio entrar no espaço
  que a personagem acabara de ocupar, e os dois tremiam 2 px a empurrar-se. A personagem tem por
  isso uma prioridade de física mais baixa (Process Physics Priority −1), e move-se antes dos
  demónios em cada passo.
- **Afundar com um shader.** O afundar corta o desenho na linha dos pés, com um shader
  (`scenes/others/shaders/sink.gdshader`) que o componente `SinkingDrawing` controla. Mover os corpos para
  baixo exigia, em todos os níveis, um chão com pelo menos 96 px de espessura onde um demónio
  agarra, e numa plataforma fina a personagem saía por baixo. O valor do shader não passa pela
  physics interpolation, que só move posições, por isso o desenho volta ao sítio no próprio passo
  em que a personagem se solta. Cada demónio tem o seu material, e um a afundar não afunda os
  outros.
- **Recomeçar a sala.** Quando a personagem morre, o nível é substituído por uma cópia nova da sua
  cena (ver "Estrutura"). Repor cada sistema à mão (a personagem, os SP, os demónios, a câmara)
  pedia código de reposição em todos eles, e cada sistema novo podia esquecê-lo; a cópia nova está
  sempre como no início, e por isso cada demónio recomeça no seu posto.
- **Posto e regresso (ADR 0032 e 0043).** O posto é a posição onde o nível pôs o demónio, com a
  altura do chão em que assenta, e nunca muda. Com Return Speed acima de 0, quem desiste volta lá a
  passo; a 0, fica onde desistiu, como antes. Se o fim do chão ou uma parede o parar pelo caminho,
  como depois de o crucifixo o atirar para outro chão, fica nesse sítio e faz aí a ronda até voltar
  a desistir, altura em que tenta de novo o posto. Com Jump Height ou Max Drop (ADR 0042), o
  demónio guarda o caminho por onde saiu do chão de casa, um passo por cada vez que aterra noutro
  chão (salto, queda ou arremesso), e no regresso refá-lo do último passo para o primeiro. Um passo
  que não consegue desfazer, como uma queda mais alta do que o Jump Height, deixa-o nesse chão, com
  a mesma regra. Inicialmente, esse sítio passava a ser o posto
  definitivo. Foi abandonado porque apagava o lugar que o nível escolheu para cada demónio: um
  demónio que regressasse ao chão de casa, a saltar atrás da personagem (ADR 0042), ou que visse
  sair do caminho a parede que o travara, ficava para sempre longe do posto. A alternativa de ficar
  parado à borda, sem ronda, deixava-o virado para um chão a que nunca chega, precisamente o que o
  desenho do nível 1 quer evitar. Só contam as paredes do mundo (corpos estáticos e tiles), e não o
  corpo da personagem. Num nível, um posto fica a mais de 30 px de uma borda, o alcance do raio que
  procura o chão; mais perto, o demónio para antes de lá chegar.
- **Fora de alcance e ronda (ADR 0033).** Antes, um demónio que via a personagem num degrau alto
  corria até ficar por baixo dela e acompanhava-a de um lado para o outro, e sem ninguém à vista
  ficava imóvel, como se estivesse desligado. O alcance não é um valor novo: é a maior diferença de
  altura dos seus ataques (hoje 24 px), para que os dois números nunca se contradigam. A personagem
  conta acima e abaixo do demónio, e só com o demónio no chão: um demónio a cair ainda está a
  chegar ao seu chão. A personagem
  só fica fora de alcance quando está num chão, ou a deslizar ou agarrada a uma parede: no ar, ou a
  roçar uma parede a subir, só pode voltar a descer, e um salto para fugir nunca para a perseguição
  nem corta uma mordida a meio. Depois de desistir, o demónio passou a ignorá-la enquanto ela
  estivesse acima do seu alcance, porque voltava a vê-la no passo seguinte e recomeçava a
  perseguição de 2 em 2 s; o ADR 0044 tirou essa trava (ver abaixo). Para voltar a perseguir basta que ela desça ao
  alcance, mesmo no ar; esta diferença entre a regra de entrada e a de saída evita que o demónio
  pare e arranque aos solavancos com a personagem numa chaminé. A ronda é um estado próprio
  (`PATROL`), e o parado (`IDLE`) passa a ser também a pausa nas pontas, para que a arte tenha uma
  animação para andar e outra para estar parado. Cada demónio sorteia as suas pausas, e por isso
  dois demónios postos lado a lado depressa deixam de andar ao mesmo ritmo. Em ronda, os demónios
  não guardavam distância entre si, e dois troços sobrepostos deixavam-nos atravessar-se; desde o
  ADR 0046, viram a Pack Spacing de outro, como numa parede. Continua a ser regra do desenho dos
  níveis que os troços de dois demónios no mesmo chão não se sobreponham, e o teste das regras dos
  níveis, a fazer com o gerador do nível 1, vai verificá-la. Com Patrol Width a 0, o demónio fica parado no posto,
  como antes. Fora do ecrã, não anda, para que o jogador encontre cada demónio perto de onde o nível
  o pôs e para que os demónios que não se veem custem o mínimo.
- **Alerta e procura (ADR 0035).** Antes, o demónio passava de parado a perseguir no mesmo passo,
  sem aviso, e quando uma parede escondia a personagem continuava 1,5 s a correr para onde ela
  estava de facto, sem a ver, e depois esquecia-a. O alerta é o momento em que a arte e o som vão
  mostrar que a personagem foi vista, com o ladrar e um sinal visível; enquanto o demónio for um
  retângulo provisório, o alerta vê-se por um "!" e ouve-se por um bip (ADR 0040). A procura troca esse conhecimento que o
  demónio não devia ter por uma memória: a última posição em que a viu. Por isso, o tempo às cegas
  desceu para 0,5 s, menos do que os 2,5 s de procura, e o teste dos valores do nível verifica essa
  ordem. Só uma parede leva à procura; longe demais, fora do ecrã ou com a personagem morta, o
  demónio desiste como antes. Com Alert Time e Search Time a 0, o demónio comporta-se como antes,
  e é assim que os casos antigos do `test_demon.gd` o usam.
- **Borda do ecrã, matilha e personagem destruída (ADR 0038).** Três correções ao comportamento dos
  passos anteriores. Com um único limite para começar e para continuar a perseguição, um demónio na
  borda do ecrã alternava entre perseguir e voltar ao posto. Agora começa a perseguir apenas dentro
  do ecrã, e só desiste quando está a mais de Screen Margin (160 px) fora dele. Um tempo de espera
  depois de desistir ficou de lado, porque deixaria no ecrã um demónio a ignorar a personagem.
  Um demónio parado, em ronda, a voltar ou a procurar, entre outro e a personagem, travava a
  perseguição desse outro, e dois a procurar no mesmo sítio ficavam um em cima do outro (ver a
  matilha, acima). Com a personagem destruída, como num recomeço que a substitua por uma nova, um
  demónio a meio do aviso saltava para onde ela estivera, e um que a agarrava ficava preso no
  agarrão. Agora larga-a e fica no sítio, ou volta ao posto. Hoje, o recomeço recarrega o nível e
  liberta também os demónios, por isso esta correção protege o caso futuro de um recomeço que
  substitua apenas a personagem; fica nos estados, e não no código do agarrão, para não alterar o
  combate. Custo, com 50 demónios a perseguir, em
  duas execuções alternadas com a versão anterior: o tempo dos scripts passou de cerca de 0,95 ms
  para 1,03 ms em média, dentro do orçamento, e o pior passo chegou a 1,92 ms, perto dos 2 ms. A
  ronda não mudou.
- **Fora de alcance sem ficar hirto (ADR 0039).** Parado e imóvel, um demónio com a personagem fora
  de alcance não mostrava o que pretendia. O desenho do nível 1 pede que um inimigo seja sempre
  plausível e que a intenção se leia na animação e no som. Agora, o demónio anda num troço de Out Of
  Reach Pace Width (160 px) à volta do sítio onde parou, à velocidade da ronda. Ao parar, e em cada
  ponta, fica entre 0,6 e 1,2 s virado para a personagem e ladra. Se uma parede ou a borda do chão o
  trava do lado dela, salta no sítio. Seguir o x da personagem por baixo dela ficou de lado, porque
  a imita e treme quando ela para por cima. O salto é só do desenho, e o corpo fica no chão, para
  não mudar a física, o alcance nem os ataques. O ladrar é um sinal (`barked`), a que a arte e o
  som vão responder; até lá, o retângulo provisório dá um pequeno salto, maior junto à parede.
  Enquanto está fora de alcance, o tempo em que um rebordo ou uma parede esconde a personagem não
  conta para desistir, porque o demónio sabe que ela subiu ou desceu ali. Sem isto, um demónio
  que andasse por baixo de uma prateleira perdia-a de vista, ia procurá-la, voltava a vê-la e
  recomeçava, sem nunca desistir, e não chegava a saltar contra a parede por baixo dela. Desistia
  ao fim de 3 s (antes 2 s), o que dá tempo a pelo menos dois ladridos; desde o ADR 0044, os 3 s só
  contam com a personagem fora da sua vista. Cada pausa é sorteada, para
  dois demónios não ladrarem a par; evitar que dois ladridos simultâneos soem como um é tarefa do
  áudio. Com Out Of Reach Pace Width a 0, o demónio fica parado como antes.
- **Alerta e procura à vista e ao ouvido (ADR 0040).** O alerta durava 0,3 s e não se via nem se
  ouvia, pelo que a personagem não sabia que tinha sido descoberta. Agora, o nó `Mark` mostra um "!"
  no alerta e, com Shows Search ligado, um "?" na procura. Desde a linha de vista, Shows Search está
  desligado por decisão do autor (ADR 0064): a procura fica só com os bips, e quem joga sem som deixa
  de ter um sinal dela no ecrã. As marcas são brancas e com contorno escuro, para não se confundirem com as cores
  do aviso de ataque; distinguem-se pela forma e não pela cor. Cada marca surge maior e encolhe uma
  única vez, sem piscar. O "!" fica Alert Linger Time (0,5 s) já na perseguição, porque 0,3 s mal
  chega para ler. Qualquer outro estado apaga a marca no mesmo passo, e uma pausa suspende a
  contagem. O nó `DemonSounds` tocava um bip no alerta e dois bips a descer na procura, e tem um lugar
  vazio para o ladrido; os bips estão hoje desligados, e o alerta tem o som do cão (ver "Sons no
  mundo: os cães-demónio"). Cada demónio tem uma voz própria, até 8% acima ou abaixo do tom normal, e
  cada som varia até 2%. A marca e o som cobrem-se um ao outro: quem não ouve vê a marca, e quem não
  está a olhar ouve o alerta. O som usa um gerador de números próprio. Com o gerador global, o som
  tirava números de que cada demónio se serve para a sua semente, e mudava o comportamento nos
  testes com semente fixa. Os valores da marca ficam no Inspector da cena do demónio. Custo, com 50
  demónios alertados no mesmo passo (headless, à corrente): a marca acrescenta cerca de 0,2 ms
  nesse passo e nos dois seguintes. Arrancar 50 sons custava cerca de 2 ms nos dois passos
  seguintes. Por isso, todos os demónios juntos arrancam no máximo Max Notice Sounds Per Step (3)
  sons de alerta ou de procura por passo de física, e os restantes ficam em silêncio. Os ladridos
  contam à parte (Max Barks Per Step, 2), para que um ladrido, que só diz que a personagem está fora
  de alcance, nunca cale um demónio que acabou de a ver. Com o limite, os dois passos depois do
  alerta custam 0,32 ms (mediana; pior 0,6 ms) para a marca e o som juntos. Um bando que vê a
  personagem ouve-se como um só, e as marcas continuam a mostrar quais a viram. Um demónio com
  Alert Time 0 persegue logo, sem alerta, e por isso sem marca nem bip, como antes do ADR 0035.
- **Subir e descer atrás da personagem (ADR 0042).** Dois estados próprios, `JUMP` e `DROP`, para
  que a arte e o som distingam a subida da descida, e dois valores no `DemonStats`, Jump Height e
  Max Drop, a 0 por omissão: desligado, o custo é uma comparação por passo e o demónio faz o que
  fazia. A perseguição pergunta primeiro ao `follows_off_its_floor()` se ainda pode ir atrás da
  personagem fora de alcance; a regra do alcance não mudou. Para subir, um `test_move` procura uma
  parede no caminho ao nível do chão e o raio `StepCheck` mede o topo do degrau; o salto usa a
  gravidade da primeira estocada dos ataques, para ser o mesmo salto (sem estocada, não salta), e
  descola onde os pés passam a quina 6 px acima do topo. Para descer, antes de descolar joga o arco
  passo a passo com `test_move` e a mesma integração do motor, e só salta se aterrar num chão mais
  baixo e até Max Drop: 17 a 23 µs por tentativa numa queda de 240 px (três execuções), e a
  perseguição só a pede ao chegar à borda. Um salto que aterra no chão de onde partiu deixa-o fora
  de alcance, para nunca saltitar contra o mesmo degrau. O caminho de volta está na classe pura
  `DemonPath` (um passo por chão com outro y, até 8, esquecendo o mais antigo), e o `RETURN`
  desfaz o último passo. Ficaram de lado: um salto de ataque sem sair do chão, barato, mas que não
  vai atrás dela; saltar buracos, porque os refúgios não precisam deles; e mudar o posto para onde
  a perde, porque espalha os demónios e tira a quem desenha o sítio de cada um. O demónio emite
  `took_off` e `landed`, a que o retângulo provisório e o `DemonSounds` respondem (no máximo 2 sons
  de salto por passo de física, para todos), e o F3 desenha o caminho guardado, numerado pela ordem em que
  se desfaz. Limites conhecidos: dois chãos à mesma altura contam como o mesmo; fora de alcance, não
  volta a tentar se a personagem andar para cima de um degrau a que chega; sem testes a 120 Hz nem
  com plataformas de sentido único como chão de partida ou de chegada.
- **Nunca desiste enquanto a vê (ADR 0044 e 0045).** Desistir ao fim de 3 s com a personagem à
  vista trazia de volta o ciclo procura e alerta do ADR 0039: a quina de uma plataforma esconde-a
  ao pé dela e o demónio perdia-a 0,5 s depois. Saiu a trava que a ignorava depois de desistir; o
  tempo sem a ver conta contra Out Of Reach Wait (3 s) fora de alcance e contra Give Up Time no
  resto. Consequência para o desenho: um sítio alto deixa de ser seguro por si; para fugir, a
  personagem tem de sair da vista. Quando ela sai do troço de 160 px por cima dele, o demónio corre
  pela perseguição até debaixo do último x visto e anda aí; os passos dela dentro do troço não o
  mexem, para não a espelhar.
- **Separação da matilha (ADR 0046).** Antes, dois demónios podiam ficar sobrepostos, parados ou em
  ronda. Agora, no chão e fora de uma investida, de um salto, de uma descida ou de um arremesso,
  cada demónio afasta-se a Pack Push Speed (150 px/s, a da ronda) do vizinho mais próximo a menos
  de Pack Spacing do seu corpo, nunca para fora de uma borda; no mesmo x, desempatam pelo
  identificador. A ronda, o regresso e o troço fora de alcance param ou viram a essa distância. As
  exceções da matilha (ADR 0024) mantêm-se: quem recua e quem ele atravessa não se empurram, nem
  dois com o corpo da personagem entre eles. É a separação de Reynolds (1987), só no eixo x. Ficam
  sobreposições de passagem (cruzamentos ao recuar) ou sem espaço, como num buraco de um corpo. Na
  caça, com a personagem à vista, um demónio em movimento passa pelos outros, e só um encostado a
  ela o trava (ADR 0053); parado, afasta-se como os outros, e no vaivém vira junto de um parado.
  Com corpos de tamanhos diferentes, como o cão normal e o cão grande, cada distância conta a metade
  de cada um dos dois corpos, para que o espaço entre eles seja sempre Pack Spacing (#271). Antes,
  cada demónio tomava o vizinho por um do seu tamanho: o cão normal não reconhecia o grande como
  encostado à personagem e atravessava-o, e o grande parava a 38 px de um normal em vez de 24
  (`test_mixed_pack.gd`).
- **Sem tremer num aperto (#271).** Com três cães entre uma parede e a personagem encurralada contra
  outra, não há posição que cumpra a separação, a distância de recuo e a vez de atacar ao mesmo
  tempo, e as regras alternavam a cada passo: cada cão voltava para trás 48 a 59 vezes em 10 s,
  algumas de um passo para o seguinte. Agora, enquanto a personagem fica do mesmo lado, um demónio
  não volta para trás antes de Min Turn Time (0,15 s, nos `DemonStats`) desde a última volta, e
  fica parado até lá. A investida, o arremesso, o salto, a descida, o recuo depois de uma mordida e
  a passagem da personagem para o outro lado continuam a virá-lo de imediato. O valor fica acima
  das voltas do tremor (1 a 6 passos) e abaixo do troço mais curto do vaivém (0,22 s: 60 px à
  velocidade mais alta que a variação dá à ronda), por isso o vaivém nunca espera. Com 0,25 s, a
  matilha mordia 10 % menos. No mesmo caso, cada cão volta agora 39 a 43 vezes em 10 s, e a volta
  mais rápida passou a 9 passos (`test_wedged_dogs.gd`). O cão deixa de tremer, mas o conflito
  continua: no aperto, ainda volta cerca de 4 vezes por segundo e fica sobreposto a outro.
  Resolver o conflito entre as regras, uma a uma, mexia nos ADR 0046 e 0052 a 0055 e ficou de fora
  (ADR 0070). Custo das duas mudanças, medido pelo `measure_demon.gd` (três execuções de cada
  versão, alternadas, no mesmo computador): com 50 demónios no ecrã, +9 a +16 % por passo (a
  perseguir, 3291 para 3761 µs; em ronda, 1849 para 2150 µs); com 10, +2 a +11 %; com 50 parados
  fora do ecrã, nada (996 para 999 µs). Cerca de um terço vem da espera nas voltas e o resto da
  conta com os dois corpos em cada par de demónios. Entre execuções, o mesmo caso varia até 10 %.
- **Ninguém fica em cima de ninguém (ADR 0047).** O componente `KnockOff`
  (`scenes/characters/components/knock_off.gd`) diz para que lado empurrar quem está de pé em cima da personagem ou
  de um demónio; quem o usa põe a velocidade (600 px/s nos dois). Antes, o demónio não tinha
  empurrão e podia ficar para sempre na cabeça da personagem. Num buraco de um corpo, o empurrão
  batia nas duas paredes e virava a cada passo: agora, se continuar em cima 6 passos (0,1 s) depois
  de bater dos dois lados, os dois corpos deixam de colidir até as caixas estarem a mais de 2 px.
  Com as caixas sobrepostas, o demónio não começa ataques e a `Hitbox` não acerta. Escolheu-se dar
  ao demónio o empurrão que a personagem já tinha (ADR 0022), num componente partilhado, para que
  haja uma só regra para os dois; projetar o demónio e uma regra de desenho dos níveis ficaram de
  lado. O demónio só pergunta ao `KnockOff` com a personagem dentro da sua área de visão, onde ela
  tem sempre de estar para ele lhe estar em cima, ou no passo a seguir a ter sido empurrado: se ela
  desaparecer de baixo dele, por um respawn ou pelas teclas da sala de treino, o empurrão acaba em
  vez de ficar preso (ADR 0049; o custo medido vem mais abaixo, nesta secção). Quem vai a subir,
  como a personagem atirada por uma pancada desde o passo anterior, já está a sair de cima e não é
  empurrado: sem isso, o empurrão apagava o arremesso, e ela subia 0,1 px em vez de 40 com o de uma
  mordida (ADR 0056). Quem está agarrado também não é empurrado: atravessa logo o corpo em que está
  de pé, e o seguinte, se estiver em cima de dois, para que nenhum agarrão a segure em cima de um
  cão; cai até ao chão e afunda-se lá (ADR 0056). Por isso o `KnockOff` atravessa vários corpos ao
  mesmo tempo, cada um até as caixas se afastarem. A personagem também não é empurrada de cima de
  um cão que morde quem lhe está em cima: a mordida atira-a para o chão livre mais perto (#442).

Antes de decidir se a perseguição precisava de ser otimizada, fixaram-se dois limites para 50
demónios a perseguir ao mesmo tempo, muitos mais do que um ecrã terá: um limite para a média por
passo de física, um pouco acima do medido, para que um aumento de custo se note cedo, e 2 ms no pior
passo, a parte de um passo de 16,6 ms que um sistema pode ocupar. Mede-se com o `measure_demon.gd`,
com todos os demónios a ver a personagem parada e a persegui-la: um de cada vez ataca, e os outros
esperam enquanto ela pisca, o caso mais exigente que o jogo permitia (desde o ADR 0055, a medida é
outra, descrita no fim desta secção). Cada parte da medida começava com uma personagem nova, com o
SP cheio, para que nenhum agarrão a deixasse presa a meio. O custo é o que
os demónios acrescentam ao passo inteiro, incluindo o motor de física, numa sala sem eles. Com os
valores atuais do nível 1, depois da pancada e do agarrão (2026-10-20 e 2026-10-21):

| Demónios a perseguir | Média por passo | Pior passo | Execuções |
|---|---|---|---|
| 10 | 0,26 a 0,36 ms | 0,50 a 0,87 ms | 5 |
| 50 | 1,15 a 1,32 ms | 2,20 a 2,67 ms | 5 |
| 200 | 11,9 a 14,4 ms | 21,9 a 24,5 ms | 5 |

Antes da pancada e do agarrão (sete execuções, no mesmo dia), 50 demónios acrescentavam 1,15 a
1,20 ms em média e 1,38 a 1,76 ms no pior passo. A média quase não mudou, mas o pior passo subiu
0,6 a 0,9 ms e passa agora os 2 ms. Nesse pior passo, nenhum demónio começa o aviso, ao contrário do
que acontecia com os primeiros ataques (ver a seguir). A causa da subida ainda não foi medida no
Profiler; o que a pancada e o agarrão acrescentaram a cada demónio foi a área que encontra os outros
demónios, a `Hitbox` e a colisão com a personagem.

Com os primeiros ataques (2026-10-19), em que todos os demónios saltavam à mesma distância, a média
com 50 demónios era de 0,43 a 0,51 ms e o pior passo de 1,67 a 2,50 ms. O pior passo era aquele em
que dezenas de demónios começavam o aviso juntos, procurando o chão ao longo do salto: em 4 de 5
execuções, 36 dos 50. Com a probabilidade por segundo, os avisos espalham-se, e no pior passo
começaram de 1 a 12. A média subiu porque os demónios passam agora quase todo o tempo a perseguir,
em vez de parados no aviso e depois do salto. Numa medida à parte, com o método do
`measure_demon.gd` e os ataques do `.tres` alterados (três execuções), 50 demónios a perseguir sem
ataques acrescentaram 1,12 a 1,15 ms, com a mordida e o salto 1,15 a 1,19 ms, e 50 parados, longe
da personagem, 0,49 a 0,50 ms. Um demónio a perseguir custa cerca de 23 µs por passo, com o
movimento e os dois raios, e um parado cerca de 10 µs: o custo é a perseguição. Os ataques
acrescentam cerca de 0,04 ms em média, dentro da variação entre execuções.

Com esses ataques, decidiu-se aceitar o custo, porque o pior passo ficava abaixo dos 2 ms, e subir o
limite da média de 1 para 1,5 ms, cerca de um quarto acima do medido: um limite que falha sempre
deixa de avisar. Com a pancada e o agarrão, a média continua dentro desse limite, mas o pior passo
já não fica abaixo dos 2 ms. Decidiu-se aceitá-lo até haver um nível para medir: 50 demónios a
perseguir ao mesmo tempo são um teste de esforço, muito acima do que um ecrã terá, e o limite da
média, que serve de alarme, continua cumprido. A causa da subida mede-se no Profiler antes do
nível 1. Os 200 demónios a perseguir ao mesmo tempo ocupam quase um passo inteiro
em média e passam-no no pior passo, pelo que um nível deve ter, no máximo, algumas dezenas a
perseguir ao mesmo tempo. Quando o nível 1 tiver os seus demónios, mede-se o caso real. Se aí um
passo ultrapassar os 2 ms, a resposta preparada é repartir o trabalho da perseguição: cada demónio
confirma a linha de vista num passo em cada dois ou três, à vez. Os valores foram medidos com o
executável do editor do Godot, num só computador, e o pior passo variou entre execuções: com 50
demónios, de 2,20 a 2,67 ms, e com 200, de 21,9 a 24,5 ms.

Com os sentidos novos e o regresso ao posto (2026-10-26, duas execuções de cada, no mesmo
computador e no mesmo dia), 50 demónios acrescentaram:

| Versão | Média por passo | Pior passo |
|---|---|---|
| Antes, código e valores anteriores | 0,82 ms | 1,42 a 1,47 ms |
| Código novo, valores anteriores | 0,79 a 0,83 ms | 1,47 a 1,57 ms |
| Código novo, valores novos | 1,06 ms | 2,24 a 2,26 ms |

O código novo não custa mais. O que sobe o custo são os valores: com só a visão e a perda maiores,
o pior passo deu 2,16 a 2,26 ms; com só o regresso e os 20 % para trás, 1,88 a 1,99 ms. Com eles,
há mais demónios ativos ao mesmo tempo, porque largam menos a personagem e andam de volta em vez
de ficarem parados. O pior passo volta a passar os 2 ms, e mantém-se a decisão anterior: 50
demónios atrás da mesma personagem são um teste de esforço. Num nível, a regra do ecrã deve
limitar os ativos aos que estão à vista, mas isso ainda não foi medido: a medida corre sem câmara,
e por isso todos contam como estando no ecrã. Mede-se com o nível 1. A média continua abaixo do
limite de 1,5 ms. Para que a medida
continue a pôr todos os demónios a perseguir, cada um é colocado virado para a personagem.

Com o "fora de alcance" e a ronda (2026-10-26, no mesmo computador e no mesmo dia), a medida ganhou
duas partes, com 50 demónios em ronda e a personagem fora da vista de todos. Na primeira, sem
câmara, todos contam como estando no ecrã e todos andam: é um teste de esforço. Na segunda, os
demónios estão espalhados por dez ecrãs (19 200 px), com uma câmara ao meio, como num nível: só os
que estão no ecrã andam, 4 dos 50 no fim da medida.

| 50 demónios | Média por passo | Pior passo | Execuções |
|---|---|---|---|
| A perseguir, antes | 1,11 ms | 2,20 ms | 1 |
| A perseguir, depois | 1,07 a 1,23 ms | 1,96 a 4,81 ms | 5 |
| Em ronda, todos no ecrã | 1,37 a 1,71 ms | 2,36 a 3,04 ms | 5 |
| Em ronda, espalhados por dez ecrãs | 0,48 a 0,85 ms | 1,05 a 1,52 ms | 5 |

A média a perseguir ficou igual: a nova verificação é uma comparação de alturas por passo. O pior
passo de 4,81 ms apareceu numa só execução, com a média igual às outras; a causa não foi medida. Em
ronda, todos no ecrã passam os 2 ms no pior passo em todas as execuções, e a diferença para a
perseguição está no motor de física (0,64 a 0,80 ms, contra 0,23 a 0,31 ms a perseguir), não nos
scripts, que custam o mesmo. A hipótese, por medir no Profiler, é que os demónios em ronda se
atravessam e a área que encontra os outros demónios está sempre a entrar e a sair. Espalhados por
dez ecrãs, a 384 px uns dos outros, os troços também se sobrepõem, e mesmo assim os 50 ficam dentro
dos dois limites, porque só os que estão no ecrã andam. Aceita-se, como na perseguição, até haver um
nível para medir. Nos scripts, cada demónio parado fora do ecrã custa cerca de 13 µs por passo.

Com o ADR 0039 (2026-10-26, ligado à corrente), a medida ganhou uma parte com 50 demónios no chão,
todos a ver a personagem numa prateleira fora do seu alcance, sem câmara: primeiro parados (troço a
0, como antes) e depois a andar no troço de 160 px. É um teste de esforço, porque uma sala do nível
tem poucos demónios.

| 50 demónios fora de alcance | Média por passo | Pior passo | Scripts, média | Execuções |
|---|---|---|---|---|
| Parados | 0,93 a 1,07 ms | 1,68 a 2,87 ms | 0,65 a 0,75 ms | 4 |
| A andar no troço | 1,19 a 1,48 ms | 1,79 a 4,58 ms | 0,76 a 0,98 ms | 4 |

Em cada execução, andar custa 0,23 a 0,41 ms a mais no passo inteiro e 0,11 a 0,23 ms nos
scripts, cerca de 5 a 8 µs por demónio, sobretudo no motor de física, como na ronda. A média fica
dentro de 1,5 ms. O pior passo varia muito de execução para execução, também com os demónios
parados (os valores mais altos de ambas as linhas vêm da mesma execução, com a média também mais
alta), e passa os 2 ms em três das quatro, como na ronda com todos no ecrã. Aceita-se pelo mesmo
motivo, até haver um nível para medir; a causa do pior passo fica para o Profiler.

Com o salto, a separação e o empurrão (ADR 0042, 0046 e 0047; 2026-10-28), a medida ganhou duas
partes com 50 demónios com o salto ligado (96 px e 240 px), metade de cada lado de um bloco com a
personagem ao meio: um bloco de 96 px, que sobem, e um de 144 px, mais alto do que o salto.

O computador passou a medir mais devagar do que a 26 de outubro, sem causa conhecida. O mesmo código
que nesse dia deu 0,95 a 1,03 ms de scripts com 50 demónios a perseguir deu 1,40 a 1,64 ms, depois
de reiniciar, ligado à corrente, sem outros programas abertos e com a poupança de energia ligada e
desligada. Na mesma sessão, os valores subiram até cerca de um terço à medida que o computador
aquecia. Por isso, os limites absolutos deixaram de servir de critério (ADR 0048): a versão do `dev`
e a deste trabalho correm alternadas na mesma sessão (seis execuções de cada), e um trabalho não
pode somar ao `dev` mais do que a margem do limite, cerca de um quarto, nos casos que um nível tem.
A tabela mostra o passo inteiro, em média; a diferença é a mediana das seis comparações.

| 50 demónios, passo inteiro em média | `dev` | Com o salto, a separação e o empurrão | Diferença |
|---|---|---|---|
| Espalhados por dez ecrãs, como num nível | 0,68 a 0,82 ms | 0,79 a 0,96 ms | +13 % |
| A perseguir | 1,99 a 2,31 ms | 2,62 a 3,08 ms | +33 % |
| Em ronda, todos no ecrã | 1,14 a 1,46 ms | 1,38 a 2,10 ms | +22 % |
| Fora de alcance, parados | 1,17 a 1,59 ms | 2,33 a 2,88 ms | +73 % |
| Fora de alcance, a andar no troço | 1,71 a 2,06 ms | 2,57 a 3,08 ms | +54 % |
| Com salto, sobem um bloco de 96 px | | 5,40 a 6,03 ms | |
| Com salto, ao pé de um bloco de 144 px | | 3,31 a 3,53 ms | |

Com 10 demónios a perseguir, o `dev` deu 0,29 a 0,39 ms e este trabalho 0,33 a 0,53 ms: +26 %, no
limite da margem, com cerca de 0,09 ms de diferença.

Antes de otimizar, o caso espalhado por dez ecrãs subia +29 %, acima da margem. Medido por fase do
`_physics_process`, numa cópia instrumentada, cada demónio pagava cerca de 3 µs por passo em
qualquer estado, mesmo parado fora do ecrã: 2 µs na verificação do empurrão, 0,5 µs na da separação
e 0,5 µs no registo do caminho de regresso. Duas condições cortaram as duas primeiras (ADR 0049): um demónio só verifica o empurrão com a
personagem dentro da sua área de visão, onde ela tem de estar para ele lhe estar em cima, e só
procura afastar-se de outros quando tem algum por perto. Com 50 demónios e a personagem longe, a
verificação do empurrão passou de cerca de 100 µs para 21 a 33 µs por passo, e a da separação de 34
a 41 µs para 8 µs; com eles juntos e a personagem perto, o custo ficou igual, porque aí o trabalho é
real. Os cerca de 0,1 ms poupados batem com a descida de +29 % para +13 % no passo inteiro, mas a
variação entre execuções, até ±30 %, não deixa atribuí-la toda a esta alteração. O registo do
caminho de regresso ficou: cortá-lo obrigava a
mudar a forma como o caminho é registado, com risco de perder um degrau, por um ganho pequeno.

Nos outros casos, a subida é o comportamento novo, sobretudo a separação, que custa cerca de 0,4 ms
por passo com 50 demónios a perseguir, medida por fase. Ler as posições uma vez por ciclo não mudou
o custo e foi revertido. A causa é o comportamento:
arrumados, os demónios ficam a cerca de 73 px uns dos outros (medidos; 48 px de corpo e 24 px de
espaço); 50 precisariam de cerca de 3650 px de chão, não os têm e empurram-se sem fim (os 50
continuam a andar no fim da medida, contra 0 no `dev`). A medida com 10 demónios fora de alcance,
que têm chão, mostra-os todos parados no fim, com 0,24 ms. Os 50 apertados em cima do bloco de
96 px são o caso mais caro. Aceita-se a perseguição e o fora de alcance acima da margem porque 50
demónios juntos à volta da personagem, ou sem chão, não são um caso que um nível tenha, e trata-se como regra de desenho, e não como otimização: até 8
demónios ativos no ecrã e chão para cada um onde se juntam (itens 26 e 36 da lista do
`docs/nivel1_desenho.md`). Com 50 demónios do mesmo lado de um degrau, a fila estende-se por
mais de 1200 px, e os últimos ficam a mais de Lose Distance da personagem e voltam ao posto.

Com o vaivém, a vez e os ataques durante o piscar (ADR 0052, 0053 e 0055; 2026-11-10), cada
demónio que espera anda em vaivém perto da personagem, ataca no máximo um de cada lado, e os
ataques acertam também enquanto ela pisca. Uma matilha deixava-a com SP baixos em cerca de 2 s e
agarrava-a, e o resto de cada parte da medida passava a medir demónios a agarrá-la ou à espera, e
não a persegui-la. Por isso, a medida
dá agora a cada personagem nova um máximo de SP muito alto, só em memória, e acaba com código 1
se, mesmo assim, ela ficar com SP baixos. O `dev` e este trabalho correram alternados com a mesma
medida, três execuções de cada, antes e depois de otimizar; a diferença é a mediana das três
comparações:

| Demónios a perseguir, passo inteiro em média | Antes: `dev` | Antes: este trabalho | Depois: `dev` | Depois: este trabalho | Diferença depois |
|---|---|---|---|---|---|
| 10 | 0,29 a 0,30 ms | 0,41 a 0,43 ms | 0,27 a 0,30 ms | 0,40 a 0,41 ms | +47 % |
| 50 | 1,54 a 1,70 ms | 3,09 a 3,27 ms | 1,58 a 1,60 ms | 2,39 a 2,41 ms | +50 % |
| 200 | 14,7 a 19,6 ms | 42,3 a 47,4 ms | 14,6 a 14,9 ms | 24,0 a 24,6 ms | +65 % |

Antes de otimizar, a diferença era de +40 % com 10, +93 % com 50 e +153 % com 200. Medido por fase
numa cópia instrumentada, com 50 demónios, o vaivém era metade do tempo dos scripts: cada demónio em
vaivém percorria a matilha inteira três vezes por passo, para saber se um demónio parado o travava
e quantos andavam sobrepostos a ele. A otimização junta as três perguntas numa só passagem e lê a
posição e a velocidade de cada demónio uma vez, pelos métodos, que no GDScript custam menos do que
as propriedades (medido: 50 contra 76 ns por leitura da posição e 18 contra 37 da velocidade). As
respostas são as mesmas: numa cópia, a versão antiga e a nova correram lado a lado, sem nenhuma
diferença em 61 989 comparações nos testes e 265 780 na medida, e o mesmo arranjo apanhou duas
alterações feitas de propósito (6 996 e 152 diferenças). Com 50 demónios, cerca de 0,3 ms da
diferença que fica é do motor de física (0,58 a 0,61 ms fora dos scripts, contra 0,28 no `dev`),
provavelmente porque os demónios que esperam andam, em vez de estarem parados. O resto, cerca de
0,5 ms, é dos scripts. Numa cópia instrumentada, o vaivém continua a ser a parte mais cara, com
0,53 a 0,54 ms por passo, dos quais 0,32 a 0,33 ms na passagem pela matilha, que cresce com o
quadrado do número de demónios (6,2 a 8,2 ms com 200). Com 10 demónios, a passagem leva cerca de
15 µs por passo e o vaivém 39 a 47 µs, e a origem da diferença de 0,1 ms ficou por medir. Nas
outras partes da medida, a diferença ficou entre -1 % e +15 %, menos ao pé do bloco de 144 px, mais
alto do que o salto: 1,76 a 1,81 ms no `dev` e 2,70 a 2,85 ms neste trabalho (+54 %), já antes de
otimizar, com a causa por medir. A perseguição continua acima da margem de um quarto com 10, 50 e
200 demónios, e aceitou-se (2026-11-10): com 10, a diferença é de cerca de 0,1 ms, menos de 1 % de
um passo de 16,6 ms, e 50 ou 200 demónios juntos à volta da personagem não são um caso que um nível
tenha.

A mordida nas costas dos cães (ADR 0056; 2026-11-10) dá a cada cão uma área que procura a
personagem por cima das costas. Mediu-se como acima, contra o commit anterior, em seis execuções
alternadas de cada, com o PC mais ocupado do que na tabela. Os valores são medianas:

| Parte da medida, passo inteiro em média | Antes | Com a mordida | Diferença |
|---|---|---|---|
| 10 a perseguir | 0,41 ms | 0,44 ms | +6 % |
| 50 a perseguir | 2,64 ms | 3,07 ms | +16 % |
| 200 a perseguir | 29,5 ms | 35,2 ms | +19 % |
| 50 de ronda, sem a ver | 1,16 ms | 1,32 ms | +14 % |
| 50 de ronda por dez ecrãs | 0,69 ms | 0,67 ms | no ruído |

Com os demónios espalhados por dez ecrãs, como num nível, a diferença perde-se no ruído, porque os
que estão fora do ecrã ficam parados, e a área de um demónio parado quase não custa. Um demónio sem
a mordida não paga nada. A primeira versão, com duas áreas em todos os demónios, custava 11 a 15 %
também a esses. Ficou de lado procurar a personagem pela área de visão que o cão já tem: poupava a
área, mas obrigava a uma visão maior do que o cão e a refazer os testes.

A mordida contínua nas costas (#271; 2026-11-19) não mudou o custo de forma mensurável. Em três
execuções alternadas com a versão anterior, as medianas das dez partes da medida variaram entre
−11 % e +26 %, e as execuções da mesma versão já diferem até 34 % entre si. O custo novo só existe
com a personagem por cima de um cão, e a medida nunca a põe lá.

O `test_demon.gd` verifica, com a personagem e o crucifixo verdadeiros, a visão (a distância e as
paredes), a perseguição e a desistência, a paragem nas bordas e nos degraus, o aviso e o seu tempo,
a altura, a distância e a direção do salto, também num salto mais rápido e num de metade da
distância, a recusa de saltar para um buraco, o tempo parado depois do salto, a pontaria (a uma
personagem parada, a uma que se afasta, a uma que vem a correr na direção do demónio, e o cálculo
sem física, também com uma personagem que vem tão depressa que nenhum salto a apanharia), os
valores-limite de um ataque (uma distância mínima acima da máxima, um aviso de 0 s e os valores de
origem de um ataque novo), a mordida a correr, a ordem da lista como prioridade (a mordida antes do
salto, e o salto antes da mordida, que tem o alcance menor), a probabilidade por segundo a duas
frequências de física, na fórmula e no sorteio do próprio demónio, o afastamento pelo crucifixo
(com um demónio por baixo da personagem, um salto contra o crucifixo erguido e um salto rápido
travado a subir), o tempo afastado com uma pausa pelo meio, a recusa de um salto rápido que pode
aterrar depois do fim do chão, o arremesso de uma borda abaixo, o regresso ao estado parado de um
demónio que nunca a viu, e as camadas de colisão. Com a pancada e o agarrão, verifica também a
`Hitbox` (ligada só enquanto o ataque pode acertar, com o dano e o arremesso do ataque), a colisão
com a personagem, o recuo depois de cada ataque, a distância entre demónios em matilha e o ritmo
próprio de cada um, a espera sorteada antes de atacar, a espera enquanto a personagem pisca, o
agarrão com um e com dois demónios, o terceiro que espera à distância, o arremesso quando a
personagem se solta e o atordoamento. Com os sentidos novos e o posto, verifica a cabeça vista por
cima de um muro baixo, o alcance para trás com o demónio virado para cada lado, o ecrã (não começa
a perseguir fora dele e desiste quando sai), o regresso ao posto à velocidade certa, a nova
perseguição a meio do regresso, a paragem noutro chão e contra uma parede sem o posto mudar, o
regresso a casa depois de a parede sair e a ronda à volta do sítio onde parou. Com o "fora de
alcance", verifica que o demónio para virado para a personagem num degrau alto e não a segue
quando ela anda por cima, que numa plataforma alta não corre até à borda por ela estar em baixo, que volta a persegui-la quando ela desce ao alcance, ainda no ar, que
nunca desiste enquanto a vê e, escondida, vai procurá-la ao fim da espera, que um salto
dela no seu chão não para a perseguição e que não avisa de um ataque a uma personagem no ar acima do
seu alcance. Com a ronda, verifica o vai
e vem dentro da largura e à velocidade certas, as pausas dentro dos limites, a volta à beira de um
desnível e contra um degrau, a paragem fora do ecrã, as pausas diferentes de dois demónios, a
perseguição a meio da ronda e a ronda retomada depois do regresso ao posto. O caso do degrau mudou:
antes, o demónio corria até ao degrau; agora para onde a vê. Com o alerta e a procura, verifica que
para virado para ela durante o alerta e só depois a persegue, que a larga se ela morrer a meio,
que vai à velocidade certa até onde a viu pela última vez, fareja ali o tempo certo virando-se para
os dois lados e depois volta ao posto, que fica alerta se a vir durante a procura, que desiste da
procura fora do ecrã e que, perdida de outra forma que não por uma parede, nunca a procura. Com o
ADR 0038, verifica que um demónio que não persegue a personagem não trava outro que a persegue, que
dois a procurar no mesmo sítio ficam à distância de matilha, que a perseguição continua dentro da
margem do ecrã, acaba depois dela e não recomeça fora do ecrã, e que a personagem destruída a meio
do aviso, fora do alcance ou no agarrão deixa o demónio parado, sem saltar. Com o ADR 0039,
verifica que, fora de alcance, o demónio anda no seu troço sem o passar e nunca fica parado mais
do que a pausa mais longa, que ladra virado para a personagem em cada ponta, que salta só contra a
parede ou na borda do lado dela e não passa nenhuma das duas, que continua por baixo de uma
prateleira que a esconde, que sem troço nunca ladra, que dois
demónios com as pausas do nível, em três sementes, ladram a menos de 6 passos um do outro menos de
metade das vezes, que o salto do retângulo deixa o corpo no chão e que uma mudança de estado o
interrompe e o repõe logo. Com os ADRs 0044 a 0046, verifica que segue por baixo quando ela sai do
troço, mais depressa do que a ronda, e que os passos dela dentro do troço não o mexem, e que dois
demónios no mesmo sítio, na ponta de um chão, no troço, em ronda e a agarrar do mesmo lado se
separam. Os casos alterados por estas decisões (seis) foram-no com autorização e estão
registados nos ADRs. Com os ADRs 0051 a 0053, sem alterar nenhum caso antigo, verifica que o
primeiro ataque vem logo a seguir ao alerta, e que o fim do piscar depois de um agarrão e o regresso depois de atirado
pelo crucifixo voltam a sortear a espera. Verifica também que, enquanto espera, o demónio fica
entre 130 e 190 px da personagem, sem parar e à velocidade do vaivém, e vira numa borda e numa
parede; que a mordida que acaba a espera acerta numa personagem parada e nunca é um salto; que três
demónios do mesmo lado nunca ficam parados nem andam como um só, e dois a correr atrás dela também
não; que cinco atacam à vez, no máximo
um de cada lado, e mordem todos; que dois em lados opostos atacam ao mesmo tempo; que o que tem a
vez passa pelo outro para morder; que a vez passa a outro quando quem a tem é atirado, sai da cena
ou fica preso do outro lado de um buraco; que dois encurralados entre uma borda e a personagem
nunca ficam um em cima do outro e continuam a morder; e que o demónio que ataca é desenhado à
frente dos outros. Com o ADR 0055, verifica que cinco demónios do nível nunca passam mais de 4 s
sem atacar e continuam a atacar à vez; que deixam a personagem com o SP baixo em menos de 4 s, em
metade do tempo de um só ou menos; que a mordida e o salto de um demónio do nível acertam enquanto
ela pisca e lhe tiram o SP do dano; que nenhum ataca a personagem agarrada nem no segundo depois
de ela se soltar; e que um demónio sem esse valor espera pelo fim do piscar e que dois a morder
juntos lhe tiram SP uma só vez. O caso da mordida depois da espera passou a contar também as do
piscar, numa janela de 4 s em vez de 5. São 174 casos. Os 24 dos ADRs 0051 a 0053 e 0055 que usam
os demónios do nível e os
oito últimos leem o `.tres` do nível 1; os outros usam valores próprios, pelo que afinar o
`.tres` não os altera. Os 24 confirmam as regras novas com os valores do nível, e os oito últimos
confirmam o
que o desenho dos níveis assume: cada ataque com uma das animações da arte, os saltos e a diferença
de altura para atacar abaixo de um tile (48 px), o Lose Distance acima do Sight Distance e a
perseguição mais lenta do que a corrida da personagem, e a regra do ecrã ligada, com margem, a visão de pelo
menos meio ecrã, menos alcance para trás do que para a frente e o regresso mais lento do que a
perseguição, para que um demónio a voltar nunca pareça vir na direção dela, e a ronda ligada e mais
lenta do que a perseguição, com um degrau de um tile fora do alcance, e o alerta ligado, com o
tempo às cegas menor do que o de procura e a procura mais lenta do que a perseguição, e o "fora de
alcance" com troço e com tempo para pelo menos dois ladridos antes de desistir, mesmo com a pausa
inicial mais longa.

O `test_demon_jump.gd` (32 casos) verifica a subida (degraus de 48 e 96 px sem tocar a parede, com
o pico 12 px acima do topo; com a personagem a 96 px da beira de um degrau de 96 px, sobe e aterra
ao lado dela, e com ela mesmo na beira nunca salta em 600 frames; 144 px, sem estocada, teto baixo e
plataforma por cima não), a descida
(96 e 240 px, a 300 e a 600 px/s; 288 px e teto por cima não), o crucifixo e a personagem destruída
a meio, o regresso pelo caminho guardado, a procura a subir e a descer, e a imagem e os sinais ao
descolar e aterrar. O `test_demon_path.gd` (6 casos) verifica a pilha do caminho sem física. O
`test_stacked_bodies.gd` (10 casos) verifica que nem a personagem nem um demónio ficam um em cima
do outro: saem para o lado, nunca para cima, também num buraco de um corpo, num canto, durante um
agarrão e com o demónio a andar, e com os corpos sobrepostos nenhum ataque acerta. O
`test_dog_back_bite.gd` (26 casos) verifica a mordida nas costas dos cães: logo ao aterrar, com o
SP certo, e outra a cada aterragem, nunca antes de Back Bite Interval, também de outro cão,
e sempre com queda no chão; nunca mais de três mordidas por segundo, mesmo com um
intervalo abaixo de 0,34 s nos Stats; o crucifixo, que não se ergue em cima de um cão; subir para as costas a andar, de um chão à altura delas, também
morde; a matilha que não a leva por cima, nem pelo empurrão nem pela mordida; as duas pontas
das costas, até 1 px; com um arremesso ao longo do chão, o arremesso certo, também entre dois cães
e na borda das costas, de seis alturas, e outra mordida a cada aterragem no mesmo cão; nada de lado, a
atravessar nem numa plataforma logo acima de um cão; o agarrão com o SP baixo, que a faz cair
através do cão, também em cima de dois cães, onde só um a morde e a segura, e a fuga; o buraco
fundo, onde as mordidas acabam num agarrão; a saída mais curta de uma fila de três cães e, com uma
parede, um buraco ou picos desse lado, a saída do outro; o cão junto a uma parede, que a atira para o lado
aberto quando ela não cabe ao lado dele, mesmo por meio píxel, e por cima de uma parede mais baixa
do que ele; qualquer piscar, a `Hurtbox` fechada, o arremesso que o empurrão já não apaga, a
mordida ligada e desligada com o jogo a correr e os valores dos dois cães.

#### Overlay de depuração

Para afinar o movimento durante o jogo, a sala de teste mostra no canto superior esquerdo os FPS e
o passo de processamento e o de física mais lentos do último segundo, valores que o Godot só
atualiza uma vez por segundo, pelo que um único frame lento permanece visível durante um segundo.
Mostra também o estado e a velocidade da personagem e, depois de cada salto, o tipo de salto, as
tolerâncias usadas, em passos de física, e a altura atingida. Um salto completo mostra
240 px, o mesmo valor que os testes medem. Com a câmara ligada, mostra ainda a zona de câmara em que
a personagem está e as distâncias atuais da antecipação e do olhar para baixo, e quantos membros do
`ActivityTracker` estão acordados (ver "Atividade fora do ecrã"). Mostra ainda os SP,
a velocidade atual da regeneração e se os SP estão baixos ou acabaram.

O texto tem páginas, e a tecla F3 passa à seguinte: escondido, números (tudo o que se descreve
nesta secção), luz e shaders, e de novo escondido. Por cima de cada página aparece o nome dela e o
da seguinte. Escondido, o overlay não gasta nada por frame. O nível 1 começa com o texto escondido
e a sala de teste com os números; a página escolhida com o F3 mantém-se quando o mesmo nível
recomeça, depois de uma morte ou de um salto de fase.

A página da luz mostra os valores do protótipo de iluminação do nível 1 e é a única que lhe passa
as teclas F1 a F12, com e sem Ctrl: fora dela, essas teclas não mudam a luz, e numa exportação de
release não chegam ao protótipo. Antes das páginas, o protótipo lia as teclas sozinho e antes do
overlay, pelo que ficava com o F3, o F4 e o F7 a F9, e as teclas de depuração correspondentes não
funcionavam no nível com a luz. Agora, na página da luz, o protótipo continua a ter prioridade
sobre essas teclas, menos o F3 sozinho, que muda de página; a sombra pintada passou do F3 para o
Alt+F3. Nas outras páginas, as teclas de depuração funcionam também nesse nível. As teclas da luz
chegam ao protótipo mesmo com uma fala no ecrã, porque o overlay as recebe antes do balão. O
protótipo deixou de escrever texto próprio no ecrã. Num nível sem o protótipo, a página da luz diz
que não há iluminação para afinar. Teste: `test_lighting_debug_page.gd`, com o protótipo verdadeiro.

Desde a #284, o valor da escuridão (F5/F6) parte de 0,35 (era 0,30), e a gradação de cor (Ctrl+F1)
e o contorno (Ctrl+F6) partem desligados; o código fica, e as teclas voltam a ligá-los. O
`test_level1_lit.gd` verifica estes valores por omissão.

A tecla F4 retira à personagem o valor Debug Damage do overlay (10 SP, no Inspector), como um golpe,
para experimentar a regeneração e os avisos antes de haver demónios. Cada toque conta uma vez,
mesmo com a tecla premida, não atua com o jogo em pausa e funciona com o texto escondido. O overlay
pode ferir a personagem diretamente porque não faz parte do jogo: é uma ferramenta de depuração,
ligada à personagem num só sentido, e sai das exportações de release, pelo que nada no jogo depende
dele. O F4 está reservado nos perfis de controlos, como o F3, porque uma ação do jogo atribuída a
essa tecla feriria a personagem sempre que fosse usada nas versões de depuração.

As teclas F7 e F8 aceitam e recusam a última oferta feita, ou, se ainda não houve nenhuma, a primeira
do catálogo ainda por aceitar, tal como as falas o fariam. Permitem experimentar o atalho ou um dom
sem jogar até lá. A tecla F9 recomeça o estado da partida: ofertas, registo moral, upgrades,
crucifixo e dificuldade, que volta ao Normal. O overlay mostra a oferta em causa, se já foi aceite, as recusas, o estádio moral e se o
homem ainda tem o crucifixo. As três teclas estão reservadas nos perfis de controlos, pelas mesmas
razões do F4.

A tecla F10 troca a câmara para a forma seguinte de enquadrar o homem (#282): a da própria câmara, com
as zonas, e depois cada modo que a cena da câmara tiver (ver «Câmara»; hoje, a câmara de zoom fixo,
`Fixed`, com que o nível 1 começa). Funciona também com o texto escondido, e a forma escolhida mantém-se na cópia seguinte do
nível, como depois de uma morte: a câmara nova começa já enquadrada por ela, sem deslizar. Na página dos números, uma linha própria indica a forma em uso. Na página da
iluminação, a F10 pertence ao rig, como as restantes teclas F. Está reservada nos perfis de controlos,
pelas mesmas razões do F4, e o balão das falas deixa-a passar, como às outras teclas de depuração.

As teclas F1 e F2 ligam e desligam duas ajudas de depuração, para atravessar e experimentar os
níveis sem morrer. Com o god mode (F1), os golpes dos demónios acontecem como no jogo (o piscar, o
tremor, o empurrão e o agarrão), mas não retiram SP; nada mata a personagem, e um agarrão que
esgote o tempo larga-a em vez de a matar. Com o noclip (F2), a personagem voa com as teclas de
movimento, também para cima e para baixo, a 1200 px/s (Noclip Speed, no Inspector do overlay), sem
gravidade e através das paredes e do chão. Enquanto voa, os golpes não têm efeito, nada a mata e
um agarrão em curso larga-a; os contactos continuam, no entanto, a ser detetados, pelo que o
tremor do ecrã e a vibração do comando de um golpe se mantêm. Ao desligar, cai do sítio onde está.
As duas funcionam com o texto escondido, com o jogo em pausa e com uma fala no ecrã, e uma etiqueta
no canto superior direito indica as que estão ligadas. Na página da luz, o F1 e o F2 são do
protótipo de iluminação, como as outras teclas que ele usa, e não mexem nas ajudas. Ficam ligadas depois de uma morte, de um
recomeço ou de um salto de fase, até se voltar a carregar na tecla. Cada recomeço cria uma cópia
nova do nível, com um overlay e uma personagem novos, pelo que o estado das ajudas fica guardado
fora deles, em variáveis estáticas do overlay, e cada overlay novo entrega-o à sua personagem. Na
personagem, cada ajuda é uma única variável. O god mode é lido apenas nos pontos por onde entram o
dano e a morte: a perda de SP, a morte e o fim do tempo do agarrão. O noclip é lido nesses mesmos
pontos, na reação aos golpes e no movimento. O resto do jogo não as conhece. O F4 continua a
retirar SP com o god mode ligado, para experimentar a regeneração. As duas teclas estão reservadas
nos perfis de controlos, pelas mesmas razões do F4. Teste: `test_debug_cheats.gd`.

Há três limitações conhecidas, aceites por se tratar de uma ferramenta de depuração. Os espinhos
detetam a personagem quando ela entra neles. Por isso, quem desliga o noclip ou o god mode já
dentro de uma faixa de espinhos só morre quando sair e voltar a entrar. Quem desliga o noclip
dentro de uma parede ou do chão fica entregue à separação de corpos do motor. Os sons e o tremor
da aterragem medem a queda a partir do ponto mais alto do voo, pelo que desligar o noclip junto ao
chão, depois de voar alto, soa como uma queda longa.

Na página dos números do overlay (F3), as teclas 1, 2 e 3 recomeçam o nível no início dessa fase, atrás do
mesmo escurecer de uma morte. No momento do recomeço, o nível (`Level.jump_to_phase`) percorre os
seus pontos de gravação pela ordem da cena, que é a do percurso, marca no GameState os que ficam
para trás e esquece os seguintes, pelo que a cópia nova põe a personagem no ponto dessa fase, como
faria o Continue. A fase 1 começa depois do tutorial. Só mudam os pontos de gravação: as falas, as
ofertas, os upgrades, o crucifixo e o registo moral ficam como estavam, pelo que o estado não é o
de quem jogou até lá. Numa partida, o Main grava esse estado por cima do save, porque um recomeço
volta sempre ao save. Não fazem nada uma fase que o nível não tenha, um nível de uma só fase (como
a sala de treino, onde os números escolhem as estações), o jogo em pausa e a troca de fase. Uma
segunda tecla durante o escurecer não o recomeça e fica a última fase pedida. Estas teclas não
estão reservadas: fora da página dos números são do jogador, e uma tecla que o perfil Custom dê a
uma ação continua a ser só dessa ação, porque a personagem lê as ações enquanto estão premidas.
Um teste verifica que, em cada nível do menu, os pontos que começam uma fase estão por ordem na
cena. Teste: `test_debug_phase_jump.gd`.

Uma linha `run` mostra os números escondidos da partida, que o jogador nunca vê:

- a fase em curso;
- as mortes nessa fase e no nível;
- a zona da última morte;
- o tempo passado na fase;
- a pressão das mortes face ao limiar da próxima oferta do atalho;
- o estado dessa oferta: aberta, à espera numa zona, ou fechada depois de o atalho ser aceite.

Serve para afinar o ritmo das ofertas por mortes a jogar, sem ter de contar as mortes à mão.

O overlay é uma cena própria, `scenes/others/debug/debug_overlay.tscn`, num `CanvasLayer`, pelo que não se
desloca com a câmara. Recebe a personagem pelo Inspector e lê-a, ou fere-a com o F4, sem que ela
dependa dele, pelo que a personagem é testada e exportada sem o overlay. Continua ativo com o jogo
em pausa e, nas exportações de release, remove-se a si próprio, e as teclas de depuração com ele. O
`test_debug_overlay.gd` verifica o comportamento nas versões de depuração. O overlay pergunta ao
Godot se a versão é de depuração (`OS.is_debug_build()`) num método próprio, que o
`test_debug_cheats.gd` substitui para responder como uma versão de release. O teste verifica que,
nesse caso, o overlay se remove antes de ler qualquer tecla e de entregar as ajudas à personagem,
pelo que o F1, o F2 e o F4 não fazem nada, mesmo com as ajudas ligadas antes. Só a primeira
exportação de release confirmará que o `OS.is_debug_build()` devolve falso.

Na sala de teste, uma segunda vista (`scenes/others/debug/demon_debug_view.gd`) desenha sobre cada demónio o
estado em que está e há quanto tempo (em frames de física, que param na pausa, como os tempos dos
estados), e uma seta para onde está virado. Ao longo do chão, desenha o
posto e o troço da ronda. Enquanto o demónio persegue ou procura, marca com uma cruz o último sítio
onde viu a personagem, e enquanto a vê, uma linha até ela. Serve para experimentar e afinar os
estados dos demónios enquanto o retângulo provisório não os mostra, sem mudar o demónio nem os
níveis, que não a têm. Aparece com o overlay, em qualquer das duas páginas, e desaparece quando ele se esconde, e remove-se a si própria
fora das versões de depuração. Para experimentar a procura, a sala tem uma parede de esconderijo no
chão, em x 1700, à esquerda do demónio do chão (x 2400), com 144 px de altura, mais do que a
personagem (96 px) e menos do que o seu salto (240 px). Ficou desse lado porque, mais à direita,
impedia os demónios do chão de chegar aos degraus. O `test_demon_debug_view.gd` verifica a ligação
aos demónios, o F3, o texto do estado (incluindo que os segundos recomeçam a cada estado e param na
pausa) e que a parede esconde a personagem logo atrás dela, mas não à frente.

#### Câmara

A câmara (`scenes/others/camera/game_camera.tscn`, script `GameCamera`) é uma `Camera2D` colocada ao lado
da personagem, na cena do nível, e não dentro da cena da personagem. Recebe a personagem pelo
Inspector e lê-a sem que ela dependa da câmara; o nível pode assim parar a câmara numa cena
cinemática sem alterar a personagem. É processada no passo de física e depois da personagem
(Physics Priority 1), pelo que lê a posição do próprio passo. Os valores estão num `Resource`,
`CameraStats`.

A suavização é feita pelo script, e não pela `Camera2D` (ver "Physics interpolation"). O seguimento
usa uma suavização exponencial, com o peso `1 - exp(-k·Δt)`, e as deslocações da antecipação usam a
solução exata de uma mola criticamente amortecida, que regressa à posição de equilíbrio o mais
depressa possível sem oscilar. Em ambos os casos, o resultado não depende da duração do passo de
física. A personagem emite o sinal `landed`, que a câmara usa para reenquadrar ao aterrar.

A câmara pode enquadrar a personagem de outras formas, para as comparar em playtest (#282). Segue o
padrão Strategy: cada forma alternativa é um nó filho da câmara do tipo `CameraBrain`
(`camera_brain.gd`, uma classe abstrata), que em cada passo de física indica apenas o centro do ecrã e o
zoom. A câmara conserva tudo o resto: as cenas cinemáticas, o tremor, a vibração, o motion blur e o que
se mantém ativo junto ao ecrã. Sem nenhum `CameraBrain` em uso, a câmara executa o código anterior sem
qualquer alteração, o que os testes da câmara já existentes confirmam sem terem sido modificados. Na
troca não há saltos: a forma nova parte da posição e do zoom do ecrã, e o regresso à forma da própria
câmara desliza como no fim de uma cena cinemática, no máximo a 2000 px/s na horizontal. Ficaram de
parte duas alternativas: uma `Camera2D` por forma de enquadramento, que duplicaria o tremor, a
vibração e o feedback (ou os mudaria de nó a cada troca), e a passagem do código atual para um
`CameraBrain`, que alteraria código já validado antes de se saber se a câmara atual se mantém.

A cena da câmara traz uma forma alternativa, a câmara de zoom fixo (nó `Fixed`, script
`FixedFraming`, valores em `FixedFramingStats`). Responde às queixas do playtest de 20/11: rocha a
mais no ecrã, um zoom que muda em fronteiras que o jogador não vê e a personagem fora do centro. O
zoom é sempre 1,4. Na horizontal, a personagem fica centrada; na vertical, fica 12 % da altura do ecrã
abaixo do centro (25 % no #282), porque por baixo do chão só há rocha. Os valores do jogo estão no
`fixed_framing_stats.tres`, mais calmos desde o #284 (ver "Câmara" acima); os do script são os do
#282. O ecrã segue um ponto de foco, que só se
desloca quando a personagem sai de uma zona morta à volta dele: 96 px para cada lado (28 no #282) e, no ar, um
salto completo para cima, pelo que um salto não move o ecrã. No chão, o foco acompanha logo a altura
da personagem. O ecrã aproxima-se do foco com uma mola criticamente amortecida, no máximo a
2000 px/s. Enquanto a personagem arrasta o foco, o ecrã aponta à frente dele a distância a que a mola
fica para trás (2v/ω), pelo que, a uma velocidade constante, o ecrã não fica para trás nem passa à
frente. A correr, o foco vai 3 % da largura do ecrã à frente da personagem (5 % no #282), menos do que
a zona morta, pelo que o ecrã fica um pouco atrás dela; ao fim de 0,35 s de
queda, mais do que dura a descida de um salto completo, mostra mais por baixo dela. Deslizar por uma
parede não conta como queda, para a subida de uma chaminé não fazer o ecrã subir e descer. Com o
corpo no ecrã, mantém-no a pelo menos 10 % do ecrã das bordas. Uma personagem colocada a mais de
200 px num só passo, e não deslocada, é enquadrada nesse mesmo passo. Depois de uma morte ou de um
salto de fase, o nível recomeça numa cópia nova, cuja câmara começa já enquadrada.

Os limites do ecrã vêm do mapa e não de zonas desenhadas. A classe `RockMap`
(`scenes/levels/rock_map.gd`) lê os tiles do nível uma vez: um tile com colisão que não seja de
sentido único é rocha, incluindo as rampas, também quando estão viradas ou rodadas no editor. A
partir da posição da personagem, encontra o espaço aberto ligado a ela, por preenchimento (flood
fill). O ecrã fica dentro da caixa desse espaço, alargada 2 tiles, e dentro dos limites da própria
câmara definidos no nível, que a câmara lhe passa; junto à borda, estes limites prevalecem sobre a
margem de 10 %. Assim, um mapa novo ou alterado não precisa de nada definido à mão. Sem mapa, ou
com o espaço aberto a chegar à borda do mapa, valem só os limites da própria câmara. Numa chaminé, uma
passagem vertical entre rocha com até 6 tiles de largura e pelo menos 6 de altura, o ecrã fica no
eixo dela. A medição usa a mesma `RockMap`, para as duas lerem a rocha da mesma maneira.

A medição (`measure_camera_space.gd`) coloca a personagem em 1462 posições do nível 1, um tile em cada
três de cada chão a que ela chega, e lê o ecrã depois de a câmara assentar. Conta como enchimento a
rocha rodeada de rocha nos 8 lados, porque as pedras da orla cobrem cerca de um tile para dentro da
rocha. As distâncias estão em píxeis de um ecrã de 1920 × 1080. A tabela foi medida a 22/11, no mapa
depois do merge do `dev` e com os valores do #284.

| Medida | Câmara das zonas | Câmara de zoom fixo |
|---|---|---|
| Enchimento do ecrã, média | 35,3 % | 37,5 % |
| Enchimento do ecrã, 90.º percentil | 53,7 % | 55,6 % |
| Distância da personagem ao centro, na horizontal (média; 90.º percentil) | 188 px; 490 px | 114 px; 134 px |
| Distância da personagem ao centro, na vertical (média; 90.º percentil) | 223 px; 362 px | 135 px; 133 px |
| Zoom | de 1,00 a 2,28 (1,30 em 53 % das posições) | 1,40 em todas |
| Mudanças de zoom por 100 tiles percorridos | 2,6 | 0 |

Na vertical, a câmara de zoom fixo deixa a personagem abaixo do centro de propósito: 12 % de 1080 px
são 130 px. Os 134 px na horizontal são a borda da zona morta (96 px do mundo), à escala do zoom.
Com o homem mais acima do que no #282, o ecrã mostra mais do chão, que é rocha: o enchimento médio
fica 2,2 pontos acima do das zonas. No #282, com 25 % abaixo do centro e no mapa de então, ficava 0,1
pontos acima (34,9 % contra 34,8 %). É o custo de ver mais por baixo nas descidas, pedido no
playtest de 22/11. Na comparação de zooms, com a personagem 25 % abaixo do centro, o 1,5 ficava
abaixo das zonas, mas mostra menos à volta da personagem (26,7 × 15,0 tiles, contra 28,6 × 16,1 a
1,4).

A câmara de zoom fixo lê o mapa quando começa num nível: na primeira troca para ela e, se estiver
escolhida, no primeiro frame de cada cópia nova do nível, depois de uma morte ou de um salto de fase.
No nível 1 (373 × 381 tiles), a troca demora entre 88,5 e 89,7 ms (duas execuções da medição), um
atraso de cinco ou seis frames. Como o nível 1 começa com esta câmara desde o #284, a leitura repete-se
em cada recomeço: uma cópia nova do nível 1 leva de 555 a 571 ms a criar e a arrancar, contra 460 a
482 ms com as zonas (três execuções alternadas). Esse frame cai com a íris da morte fechada, pelo que
o ecrã preto dura cerca de 0,1 s mais. Ler o mapa uma vez por nível, e não por cópia, fica para depois.

Ficaram de parte um zoom fixo com a personagem centrada também na vertical (40,3 % de enchimento a
1,3), porque a metade de baixo do ecrã fica sob o chão, e um ecrã preso ao chão e ao teto (33,9 % a
1,4), porque a altura da personagem no ecrã variava de sítio para sítio, como com as zonas. Depois do
playtest de 22/11, o nível 1 passou a começar com a câmara de zoom fixo (#284).

As zonas (`CameraZone`, uma `Area2D` na camada `camera_bounds`) são lidas pela geometria das suas
formas retangulares, com a transformação completa (uma zona escalada tem o retângulo que o editor
mostra), e não por sinais de física, cuja ordem não é controlada. As formas desativadas não contam, e
uma forma rodada é ignorada com um erro. A câmara limita ao intervalo que a zona permite o ponto para
onde se dirige e também a posição final: o seguimento e a antecipação atrasam-se cada um em relação
ao seu alvo, e sem este segundo limite a soma ultrapassava a borda em até 120 px. A antecipação
conta a partir do foco, e não do ponto onde o limite segura o ecrã: junto a uma borda, o limite já
afasta o ecrã da personagem, e uma antecipação somada a esse ponto podia deixar a personagem fora do
ecrã, até ao valor da Look Ahead Distance, enquanto não recuasse o Turn Threshold. Ao mudar de zona,
o seguimento passa a ser uma mola criticamente amortecida (Zone Change Sharpness), com a mesma
solução exata da antecipação, que parte da velocidade que a câmara já tinha, para não travar uma
câmara em movimento, por exemplo numa queda; cada passo fica ainda limitado pela Zone Change Speed,
e a passagem termina quando a câmara está a menos de 0,5 px do destino. Limitada a essa velocidade,
a mola só começa a travar a 2 × velocidade / Zone Change Sharpness do fim, o que basta para não
ultrapassar o destino. A caixa de uma zona desce a sua margem inferior (`bottom_margin`), ocupa na
horizontal toda a largura dos limites da própria câmara se a zona tiver `limit_horizontally`
desligado, e fica dentro desses limites, que o motor também aplica ao ecrã. Quando a caixa da zona é
mais baixa do que o ecrã, o intervalo vertical reduz-se a um ponto, obtido por interpolação linear,
segundo a `vertical_anchor` da zona, entre o ecrã encostado ao topo da caixa (0) e o ecrã encostado
ao fundo (1). Fora das zonas, e na horizontal, esse ponto é o centro da caixa, como nos limites da
própria `Camera2D`. Num ponto que está em várias zonas, a câmara escolhe aquela em que os pés da
personagem entraram por último, contando os passos de física; entre zonas em que entraram no mesmo
passo, a de menor área, a soma dos seus retângulos. A câmara considera as zonas
que estão dentro da cena do seu nível, incluindo as de subcenas, e ignora as que estão sob um nó a
ser removido, o que evita usar as zonas de um nível a ser descarregado; se existirem zonas mas
nenhuma pertencer ao seu nível, emite um aviso.

O zoom segue o mesmo tipo de mola, com a Zoom Sharpness, até ao zoom da própria câmara multiplicado
pelo zoom da zona e, com a personagem parada há Idle Delay, pelo Idle Zoom. Numa zona com
`fit_height`, o zoom da zona é a altura do ecrã a dividir pela altura da caixa da zona mais a margem
inferior e a Fit Headroom, entre 1 e a Max Zone Zoom. Com `auto_zoom` e os tiles do nível na câmara
(`level_tiles`), a câmara percorre, em cada coluna da zona, os tiles de baixo para cima a partir do
ar da própria zona: a primeira célula de ar fora da zona que surge depois de rocha é outra passagem,
e ar fora da zona logo a seguir ao ar da zona é uma abertura, que não conta. Com a âncora vertical a,
um ecrã mais alto do que a zona (com a margem) sobe a × a diferença acima do topo da zona; o zoom é o
necessário para o topo do ecrã não passar do fundo da passagem mais baixa, entre 1 e a Max Zone
Zoom, e o zoom definido na zona é o mínimo. A posição dessa passagem lê-se uma vez por zona. A personagem conta como
parada quando está no chão, não pede corrida e se move a menos de 1 px/s; nesse caso a antecipação
horizontal vai para zero. A antecipação e o olhar para baixo são divididos pelo zoom, para ocuparem
sempre a mesma fração do ecrã, e o intervalo do centro do ecrã usa o zoom atual, como os limites da
`Camera2D`.

Os testes `test_game_camera.gd`, `test_camera_window.gd`, `test_camera_look_ahead.gd`,
`test_camera_vertical.gd`, `test_camera_zones.gd`, `test_camera_zoom.gd` e `test_landed_signal.gd` verificam estes
comportamentos. O `test_camera_keeps_player_on_screen.gd` verifica que, numa sala com uma só zona, o
corpo da personagem fica inteiro no ecrã: junto às duas paredes, numa queda junto ao teto e em jogo
com comandos aleatórios, sempre os mesmos em cada execução, que tem de chegar perto das duas paredes.
Com várias zonas há dois casos conhecidos em que o corpo sai do ecrã, ambos anteriores a esta
correção: na passagem entre duas zonas encostadas sem parede, até 16 px durante 2 passos, e com os pés
logo abaixo do limite superior de uma zona com outra por cima, até 86 px, porque a zona se escolhe pela
posição dos pés. Sem janela, o Godot cria uma janela de 64 × 64 px, e o
modo de proporção Keep Width transforma-a num ecrã de 1920 × 1920; por isso, os testes da câmara fixam o
ecrã em 1920 × 1080 antes de começar.

O tremor do ecrã não altera a posição da câmara. Um nó filho, `CameraShake`, desloca o `offset` da
`Camera2D`, que o seguimento, as zonas e os limites não usam, pelo que nenhum deles o vê. As regras
estão numa classe sem nó, `ShakeTrauma`, que os testes executam diretamente: cada impacto soma
trauma, até 1, ou, nos toques para se soltar e na libertação, leva-o a um nível fixo sem o somar, e
o trauma desce a uma taxa constante; o tremor é o trauma elevado a um expoente, e o desvio
segue um ruído Simplex contínuo, com cada eixo numa linha diferente do ruído. O desvio é dividido
pelo zoom, para mover o ecrã os mesmos píxeis com qualquer zoom, e calcula-se em cada frame
desenhado, porque só altera o que se vê: custa 1,1 µs por frame sem tremor e 1,9 µs com o trauma
no máximo, 0,011 % de um frame a 60 FPS (`measure_camera_shake.gd`, três execuções, 2026-11-14).
Com o jogo em pausa, a câmara para e, com a interpolação de física, continuaria a desenhar o último
desvio; por isso, ao entrar na pausa, o desvio volta a 0 e a câmara redesenha logo. Os demónios
decidem se estão no ecrã pela posição da câmara, com o zoom e os limites, sem o desvio, pelo que o
tremor não os faz parar nem arrancar. Não o decidem pelo que está desenhado, porque, com a
interpolação de física, o desenho segue a câmara com até dois passos de física de atraso, desvio
incluído: medido com um demónio a 1 px da borda do ecrã, com o tremor no máximo, a leitura pelo
desenho errava em 58 de 60 passos e a leitura pela posição em nenhum. Os momentos que fazem tremer o ecrã são ligados por outro nó filho da câmara,
`ImpactFeedback`, que procura entre os filhos da personagem o `Hurtbox`, o `GrabEscape`, o
`Crucifix` e o `PlayerSounds`, e no nível os `Hazard`, os `LethalSpikes` e as `FallingRock`, e liga-se aos sinais que
estes já emitem, sem que nenhum dependa do tremor. Faz a procura no fim do primeiro frame do nível,
depois de o nível ter tirado o crucifixo a quem já o perdeu, para esse passo não contar como um
impacto. Ficou de fora um deslocamento aleatório com um `Tween` por impacto: cada impacto teria o seu
`Tween` a mexer no mesmo `offset`, impactos seguidos disputavam-no e o pior caso não tinha teto; o
trauma tem um dono só e nunca passa de 1. O `test_camera_shake.gd` verifica as regras (o trauma
máximo acaba em meio segundo e o Speed tem a rapidez que o Inspector descreve), a opção e o ecrã das
opções, o trauma de cada momento, o zoom, a pausa, o início de um nível sem crucifixo e os
demónios, e que a morte da personagem faz tremer o ecrã sem mover a câmara.

A vibração do comando segue o mesmo desenho. O `ImpactFeedback` responde a cada momento e a cada
estado que o corpo da personagem sente com um pedido a outro nó filho da câmara, `ControllerRumble`,
e, nos golpes e nos momentos graves, também com trauma para o `CameraShake`. A lista dos momentos
fica assim num só sítio, e o tremor e a vibração não se desencontram. Os valores estão num recurso
próprio, `RumbleStats`, agrupado pelos degraus da escada; cada impulso é um `RumblePulse` e cada
estado contínuo um `RumbleSustain`. As regras estão numa classe sem nó, `RumbleRules`. Cada impulso
tem um nível para cada motor, uma duração e uma descida final em linha reta. Cada vibração contínua
tem os seus níveis e uma pulsação em cosseno. Com vários ao mesmo tempo, cada motor fica no nível do
mais forte, limitado ao intervalo de 0 a 1, o que o Godot aceita. Uma vibração contínua desce à sua
parte só nos motores que um impulso usa, em proporção do que resta do impulso, e por isso volta sem
salto quando ele acaba. O primeiro frame de um impulso não lhe desconta tempo, para que dure
o tempo todo a qualquer taxa de frames. O `ControllerRumble` volta a pedir ao comando quando esse
resultado muda e sempre que começa um impulso, porque um impulso igual a outro que já corre acaba
mais tarde. Cada pedido vale pela duração do impulso que acaba por último ou, com vibração contínua,
por 0,25 s, renovados antes de acabarem, para que os motores parem sozinhos mesmo que o jogo deixe de
correr. A pausa e a janela fora de foco descartam os impulsos, mas guardam as vibrações contínuas,
que voltam com o jogo.
O comando ativo é o do último input: um botão, ou um analógico movido pelo menos até meio, torna esse
comando o ativo, e uma tecla ou um botão do rato deixam o jogo sem comando ativo. É partilhado por
todas as instâncias do nó e passa de um nível para o seguinte: o Godot só envia eventos do analógico
quando o valor muda, e quem entra na fase seguinte com o analógico encostado não os voltaria a dar.
Cada instância guarda o comando a que fez o último pedido e, quando o comando ativo muda, para esse e
passa a sua vibração para o novo. Assim, o nó do nível e as amostras das opções, que estão na árvore
ao mesmo tempo, não dependem da ordem em que recebem o input. A amostra vibra o último comando usado
mesmo com o rato em uso (Keeps Last Controller), para que um arrasto do slider se sinta no comando.
Com a janela fora de foco nenhum impulso começa, também onde o jogo não
pausa (na mudança de fase ou num nível corrido com F6). O `_process` só corre enquanto algo vibra. No
pior caso, com três impulsos a descer e duas vibrações contínuas a pulsar, pede ao comando em todos
os frames e custa cerca de 4,4 µs por frame, 0,026 % de um frame a 60 FPS. O `_input` vê cada evento
de input, haja vibração ou não, e custa cerca de 0,7 µs por evento; iniciar e parar um impulso custa
cerca de 4,9 µs (`measure_controller_rumble.gd`, três execuções, 2026-11-14). O `ImpactFeedback` só tem
`_process` com o crucifixo erguido. A aterragem cresce com a altura da queda, que o `PlayerSounds` já
mede para escolher o som, e não com a velocidade, porque a queda chega à velocidade máxima aos
166 px. A personagem passou a dar dois sinais, `head_bumped` e `got_on_wall`, emitidos uma vez por
contacto, como o `landed`. Os picos letais matam sem sinal próprio: chamam a morte da personagem. O
`ImpactFeedback` ouve a entrada da `BrambleHurtbox` da personagem nos picos e reconhece a morte nos picos quando essa
entrada e a morte caem no mesmo passo de física, por qualquer ordem, sem mudar o script dos picos. A
vibração contínua do crucifixo lê o aviso do próprio crucifixo, o mesmo que a luz segue. A
morte baixa o crucifixo, e o `ImpactFeedback` deixa de responder ao que
ele diz. Ficaram de fora três alternativas: derivar a vibração do trauma do tremor,
que dava a todos os momentos a mesma mistura de motores e fundia os toques rápidos do agarrão num
zumbido; um segundo nó a ouvir os mesmos sinais por conta própria, que duplicava a procura dos
momentos; e impulsos de força constante, que se sentem como um zumbido e não como uma pancada
(ADR 0062). O `test_controller_rumble.gd` verifica as regras, o comando escolhido e o que passa ao
nível seguinte, dois nós ao mesmo tempo, os pedidos renovados e os que não se repetem, a vibração
contínua com as paragens e o foco, as duas opções, um ficheiro de opções com valores errados e o ecrã
das opções com a amostra, com um arrasto real do rato e com o ecrã fechado a meio do arrasto. O
`test_rumble_moments.gd` verifica a escada sobre os valores do jogo, o impulso de cada momento, a
vibração contínua do agarrão e do crucifixo, os toques num agarrão real, a morte com o crucifixo
erguido, o crucifixo a esgotar-se, o que entra na luz dele (nada com ele em baixo, uma só pancada
ao erguê-lo por cima de duas almas e outra quando voltam a entrar juntas, nenhuma para o
desbloqueador de um portão), o crucifixo depois da morte, a morte nos picos letais (pelas duas
ordens, e sem picada se a entrada vier noutro passo), a aterragem pela altura da queda e os tiques
dos movimentos reais (salto, aterragem, cabeça no teto, mesmo encostada vários
frames, e parede), com a física do jogo.

#### Fundo em camadas

O fundo é feito de nós `BackgroundLayer` (`scenes/levels/background/background_layer.gd`), uma extensão do
`Parallax2D` do Godot, um por camada. O `Parallax2D` desloca a camada uma fração (Scroll Scale) do
movimento da câmara; a extensão acrescenta-lhe o que todas as camadas do jogo precisam:

- O modo de cobertura (Cover). Em FIT, a imagem é ampliada, sem deformar, até ao tamanho do ecrã
  somado ao percurso da camada (o percurso da câmara dentro dos seus limites, menos o ecrã, vezes a
  Scroll Scale), e começa no limite superior esquerdo da câmara. Na sala de teste (5824 × 2244 px), a
  0,25, uma imagem de 1920 × 1080 é ampliada 1,508 vezes em 16:9 e 1,519 vezes em 4:3. Em REPEAT, a
  imagem é ampliada até ao tamanho do ecrã, se for menor, e repete-se de imagem em imagem; o Repeat
  Size do Godot ignora a escala, pelo que recebe o tamanho já ampliado. Em NONE, as peças ficam onde
  foram colocadas. O cálculo repete-se quando a janela muda de tamanho e quando a Scroll Scale, o
  modo, a câmara ou os limites da câmara mudam, também com o jogo a correr; enquanto não houver
  câmara, a camada espera por ela. Em FIT e em REPEAT, a camada controla a posição, a escala e o
  Centered da imagem e o seu próprio Repeat Size, e, em FIT, também o Scroll Offset: estes campos não
  se acertam à mão.
- A rampa de cor de cada camada (Ramp e Reverse Ramp). A camada cria um único material com o shader
  `scenes/others/shaders/color_ramp.gdshader` e atribui-o a todas as peças sem material próprio, incluindo as
  que entram depois; mudar a rampa muda todas as peças de uma vez, e retirá-la devolve-lhes as cores
  originais.

O shader lê o cinzento de cada píxel e procura a cor correspondente na rampa; a cor do vértice, que
traz o Modulate do nó, tinge o resultado, e o alfa da imagem mantém-se. Estes comportamentos só se
observam com o renderer a desenhar, pelo que foram medidos numa janela, com o renderer Compatibility:
um cinzento de 0,02 toma a cor da ponta direita da rampa (98 % dessa cor), um de 0,98 a da esquerda, um píxel
transparente deixa ver o que está atrás, e um Modulate de 50 % reduz a cor a metade (0,49).

Ficaram de fora três alternativas. Repetir a imagem atual, que não foi pintada para se repetir,
deixaria as juntas visíveis. Um fundo parado não dá profundidade. Descrever o fundo num `Resource` e
construí-lo ao arrancar combinaria com o modelo de nível previsto, mas as peças deixariam de se ver e
posicionar no editor. O modelo `level_background.tscn` fixa as quatro camadas e as suas distâncias, e
o fundo de cada nível herda-o (`test_room_background.tscn`, na sala de teste).

O `Parallax2D` tem a physics interpolation desligada por omissão, porque segue a câmara, que já é
interpolada. O modo FIT supõe uma câmara sem zoom, como a do jogo. O `test_background_layer.gd`
verifica a cobertura nos quatro cantos dos limites e no centro, em 16:9 e em 4:3, a espera por uma
câmara que chega depois da camada, a nova cobertura quando os limites da câmara crescem, a
repetição, a rampa e a estrutura do modelo.

A ordem de desenho segue uma convenção única, para que nenhuma peça fique por baixo ou por cima de
outra por acaso:

| Ordem | O que se desenha | Como |
|---|---|---|
| 1 | camadas Far, Middle e Near do fundo | primeiro nó da cena do nível, com Z Index 0 |
| 2 | plano de jogo: portões, estátuas dos desbloqueadores, personagem, demónios, picos, tiles e as outras peças, por esta ordem | nós seguintes do nível, com Z Index 0 (os picos com 1) |
| 3 | camada Front do fundo | Z Index 10 |
| 4 | interface e overlay de depuração | `CanvasLayer`, por cima de tudo |

No plano de jogo, os tiles vêm depois da personagem e dos demónios, para que a rocha tape a parte
da arte que passa do corpo, como a cauda de um cão encostado a uma parede (#271). A personagem vem
antes dos demónios, porque estes se movem depois dela em cada passo de física (a mordida nas costas
conta com isso). As estátuas dos desbloqueadores vêm antes da personagem: vinham depois dela e
tapavam-na quando passava em frente a uma (#352). O `test_unlocker_statue_layout.gd` verifica, no
nível com a iluminação, que a personagem e os cães ficam por cima de cada estátua e que esta continua
por cima do fundo. Um demónio que avisa, investe ou agarra sobe para Z Index 1, para ficar por cima
da personagem e dos outros demónios. A iluminação do nível 1 põe a rocha também em 1, e com o mesmo
Z Index vale a ordem dos nós, por isso esse demónio continua por baixo da rocha; sem a iluminação, a
rocha fica em 0 e ele passa por cima dela. Os picos vêm logo antes dos tiles (#284): com a
iluminação, ficam por baixo da rocha e das pedras da orla e por cima da cópia da rocha que dá
profundidade, como a personagem e os fogos, e nascem entre as pedras em vez de as taparem. As pedras
da orla saem 20,4 px da rocha e escondem a metade de baixo dos 40 px dos dentes. Os picos continuam
em Z Index 1, por cima da personagem, que na morte nas silvas é puxada para dentro delas. O
`test_dogs_behind_rock.gd` verifica a ordem com a iluminação, que a marca de alerta continua por cima
da rocha e que os picos ficam por baixo dela.

Os fogos do nível 1 ficam enterrados na rocha pela base fina do seu desenho (#284, #394). As chamas
afinam na base; pousada no topo da rocha, essa ponta fina via-se por cima das pedras e o fogo parecia
flutuar. Cada fogo desce, por isso, o que a sua chama leva a chegar a 75 % da largura máxima, à
escala a que é desenhado, mais 1 px. O `test_fires_seated.gd` verifica que cada um dos 167 fogos
está sobre rocha, com a chama a subir, enterrado pelo menos essa distância (0,7 a 14,2 px nestes
tamanhos) e no máximo os 20,4 px das pedras da orla (medido: 1,7 a 15,2 px). Onde ficam e como
iluminam está em "Fogos do nível 1 e fundo vivo".

#### Fogos do nível 1 e fundo vivo

O nível 1 com iluminação (`level1_lit.tscn`, a cena que o jogo abre) tem dois fogos: as fogueiras
pequenas do terreno, onde a personagem anda, e o fundo vivo, o fogo escondido atrás das rochas das
camadas do fundo (#394). Cada parte é um componente com pasta própria em `scenes/others/` e os
valores num `Resource`, que se afinam no Inspector:

| Componente | O que faz | Valores |
|---|---|---|
| `fire_scatter/fire_scatter.gd` | escolhe onde ficam as fogueiras pequenas; classe pura (`RefCounted`), sem nós, com semente | `fire_scatter_rules.gd`, `lust_fire_scatter_rules.tres` |
| `fire_field/fire_field.gd` | a luz das fogueiras pequenas no terreno e nas rochas da camada Near, num campo construído uma vez | `fire_field_stats.gd`, `lust_fire_field_stats.tres` |
| `backdrop_fires/backdrop_fires.gd` (nó `LivingBackdrop`) | o fogo das camadas Far e Mid e a luz das rochas das três camadas do fundo | `backdrop_fires_stats.gd`, `lust_backdrop_fires_stats.tres` |

O rig de iluminação (`lighting_rig.gd`) cria as fogueiras nos sítios que a colocação lhe dá e passa
ao campo a grelha do nível e o escurecimento. O fundo vivo pergunta ao rig o vento, o chão e os tiles
sólidos. Tudo por métodos públicos, para que uma mudança de nome falhe ao abrir o projeto e não a
meio do jogo. Os três scripts carregam-se por
`preload`, sem `class_name`. Ficaram de fora um só componente com tudo (cerca de 1300 linhas, com a
fronteira a meio do sistema dos fogos) e separar só o fundo, que deixava o rig com cerca de 1820
linhas e o campo sem testes.

**Colocação.** As regras são dados: uma fogueira fica num chão com 3 tiles de ar por cima, a partir
de 6 tiles depois do início e a 2 tiles dos picos; no nível 1 as fogueiras vêm uma a uma, a 8 a 18
tiles umas das outras ao longo do chão (`group_gap`), com 0,16 a 0,40 do tamanho da folha. Uma a cada
20 tiles leva a luz grande (uma `PointLight2D` de 950 px de raio), e todas têm o som e as brasas que
saem com os estalos. São 167, todas no chão, 86 com a luz grande. As regras também fazem grupos de 2
ou 3 fogueiras (`group_weights`) e põem fogueiras nas paredes dos túneis, rodadas 90° (`on_walls`);
no nível 1 as duas opções estão desligadas desde 15/12. Com as paredes eram 1185 fogueiras; só com o
chão, em grupos a cada 4 a 10 tiles, eram 496, das quais 187 coladas à primeira do seu grupo, e liam-se
como manchas repetidas. A distância mediana de uma fogueira à mais próxima passou de 1,2 para 12
tiles. O chão continua iluminado: a parte dele a menos de 950 px de uma luz grande desce de 96,6 %
para 93,8 %. A mesma semente dá sempre os mesmos sítios quando a personagem entra no mesmo ponto: a
folga do início conta-se a partir dela.

**Luz das fogueiras pequenas.** Cada fogueira pequena tinha a sua `PointLight2D`. O renderer
Compatibility dá a cada desenho no máximo 15 luzes: ficam as 15 primeiras pela ordem da árvore, e
as que estão fora do ecrã não contam (medido com o `measure_lights_per_item.gd`). Com as 1185
fogueiras, o bloco de tiles mais cheio chegava a 17 luzes. O `FireField` junta essas luzes numa textura, um
campo de células de 12 px (1484 × 1516 células, construído em 70 a 90 ms ao abrir o nível), que os
materiais do terreno e das rochas Near leem; as fogueiras grandes contam como fogo até 238 px, para
o chão não escurecer debaixo delas. Longe do fogo, as paredes e os tetos descem a 0,45 e os chãos,
portões, plataformas e lajes a 0,6; o topo de cada chão guarda uma faixa mais clara (0,25). Os picos
e as silvas não escurecem, só recebem luz, para não perderem contraste. Agora chegam no máximo 3
luzes, as das fogueiras grandes, a um bloco de 768 px. O contraste dos perigos com o que os rodeia
(`measure_hazard_contrast.gd`, 66 perigos) tem mediana 1,64:1 e mínimo 1,23:1. Com as 496 fogueiras
eram 1,63:1 e 1,30:1: a mediana mantém-se, e o perigo menos visível perdeu um pouco. Nenhum chega a
3:1, como já acontecia antes deste trabalho.

**Cor do vazio.** Atrás das rochas o nível tem uma só cor, `#141218` (`background_override`, no
`lust_palette.tres`). As outras cores do nível são pontos da rampa de cor da paleta (`LevelPalette`),
mas a rampa da luxúria não passa por esta, por isso fica fixa; no nível 2 o vazio vem da rampa. Era
`#1E1218`, a mais escura da rampa de cor do nível, e lia-se como cor-de-rosa: a luz das fogueiras é
magenta e multiplica o que ilumina, pelo que puxava sobretudo pelo vermelho dessa cor. Com um terço do
vermelho a menos, o vermelho médio do vazio no ecrã desce de 9,27 para 4,31 (em 255, −54 %, medido nos
mesmos píxeis em 6 pontos do percurso). Desce mais do que o terço da cor porque a imagem final não é
proporcional à cor de partida. As silhuetas das rochas continuam a ler-se, e a cor das fogueiras não
muda.

O modo de iluminação por propagação (`Mode.PROPAGATION` do rig, #257, escolhido com o F1 de
depuração ou com `--lighting-mode=2`) espalha a luz pelo nível a partir de cada fogueira. Com as 1185 fogueiras, esse
mapa levava 5,3 s a montar ao entrar no nível, que corre no modo híbrido (`Mode.HYBRID`). O mapa
passou a montar-se só quando o modo por propagação é escolhido, e é o mesmo nos dois casos
(`test_propagation_on_demand.gd`).

**Fundo vivo.** O fogo do fundo nunca se desenha como imagem: é feito por shaders, escondido atrás
das rochas e mostrado pelo clarão, pelo fumo e pelas brasas, nas cores das fogueiras do nível. As
chamas são baixas e ficam ao pé de cada rocha de pé, só onde a rocha assenta em tiles sólidos em todo
o deslize da paralaxe enquanto está no ecrã (34 chamas nas 183 rochas da Far, 196 nas 533 da Mid). Com
a paralaxe, a mesma rocha aparece em sítios diferentes conforme a sala de onde se vê; por isso, o
assento verifica-se em cada uma das 147 salas (zonas de câmara), só nas posições que a câmara dessa
sala alcança e só nas colunas que ela mostra. A primeira regra usava para todas a vista mais larga do
nível (1920 px do mundo) e exigia chão em posições que nenhuma sala mostra: dava 211 chamas, contra
as 230 de agora. A conta não depende do zoom do momento em que o fundo se constrói, que numa partida
nova chega a 3,0 na abertura. As 230 chamas são as mesmas em todas as proporções de ecrã, porque a
largura mostrada é sempre de 1920 px. O assento volta a verificar-se quando a imagem muda de tamanho
(8 a 12 ms, só nesse momento): se o jogo passasse a mostrar mais para os lados, a chama que ficaria
sobre um vazio apagava-se (com 2560 px à vista, sobravam 214). O
clarão e o fumo desenham-se em folhas atrás e à frente das rochas, e uma delas faz tremer o ar por
cima, a partir de uma cópia do ecrã. As brasas comportam-se como o pó do nível: no máximo 5 na Far e
8 na Mid, uma por cada 100 px de chama à vista, levadas pelo vento à velocidade da camada, com 5 a
8 s de vida. As rochas recebem uma luz que sobe da base (na Mid de 0,08 a 1,0, na Far de 0 a 0,35);
as rochas penduradas têm um material próprio, sem a luz do fogo de baixo. As rochas da Near ficam
com as pontas a 0,35 e recebem a luz do campo das fogueiras a 0,15: a 1,0, uma rocha clara atrás de
uma silva baixava-lhe o contraste de 1,88:1 para 1,37:1. A paralaxe é a da cena (Far 0,55, Mid 0,8).
Não há sombras nem luzes no fundo: num playtest, as sombras sobrepostas das rochas causaram
desconforto, e saíram. Ficaram de fora, pelo caminho, plantas animadas por código (parecidas com as
silvas, que são perigos), névoa rasteira e focos de fogo soltos, que chamavam o olho.

O fogo do fundo está nas três fases do nível, também em salas onde se veem os trovões. Em 25 das 147
salas não há nenhuma chama à vista: em 9 não se vê nenhuma rocha de pé, e nas outras 16 nenhuma passa
na verificação do assento. A que mais mostra o vazio é a `ZoneP2SEGapE`, com 75 % do ecrã em fundo
escuro (`measure_thunder_rooms.gd`). O componente permite
apagá-lo em salas escolhidas, pelo nome da zona de câmara (`thunder_rooms`, no `.tres` do fundo): uma
rocha perde a chama, o clarão e as brasas se, com a paralaxe, aparecer na vista da câmara de uma
dessas zonas, com meio ecrã de margem, e o fumo e as fogueiras do terreno ficam. Esteve ligado em 8
salas, para o relâmpago se ler, e a lista ficou vazia a 15/12: apagava 71 das 230 chamas, e o fundo
parecia incompleto nessas salas e nas vizinhas. O `measure_thunder_rooms.gd`, que mede em cada zona a
parte do ecrã com fundo escuro, continua a servir para escolher salas, se a opção voltar.

Com o Reduce motion, ou com o Background motion desligado, o fumo e o ar quente ficam parados na
imagem do momento, as brasas param onde estão e a luz deixa de tremer, no valor médio; as chamas
continuam a mexer, como as fogueiras. As opções aplicam-se a jogar, sem reabrir o nível. O Fewer
particles reduz as brasas a metade. Na pausa, o fumo, o ar quente, as brasas e o tremor do clarão e
das rochas Far e Mid param; as chamas e o tremor da luz no terreno e nas rochas Near seguem o relógio
dos shaders e continuam.

A luz do campo e das rochas Near treme com duas ondas, a 0,32 e a 0,54 Hz. O clarão, a luz das rochas
e as chamas do fundo tremem com um ruído de três oitavas, cada uma com o dobro da frequência da
anterior: a base anda a 0,7 Hz (nas chamas, até 0,69 Hz) e a oitava mais alta a quatro vezes isso,
2,80 Hz. O `test_fire_flicker.gd` lê os materiais em uso e exige que essa oitava fique em 3 Hz ou
menos, o limite de três clarões por segundo das WCAG (critério 2.3.1), e os limites dos valores no
Inspector não deixam passá-lo.

Custo, medido a 15/12 num portátil ligado à corrente (RTX 5090 Laptop, 2560 × 1600, sem
sincronização vertical), no Godot 4.8. Na versão final, o frame do nível 1 leva 3,66 e 3,59 ms sem o fundo vivo e
3,67 e 3,73 ms com ele (média de cada volta), com cerca de 69 e 79 draw calls
(`measure_living_backdrop_cost.gd`; com o fundo desligado, a sonda mantém o escurecimento das
camadas Far e Mid, dois desenhos).

Antes da última correção, o mesmo nível levava 5,6 a 6,2 ms com o som só nas 86 fogueiras grandes, e
7,6 a 7,9 ms com o som em todas. A causa não era o som: o nó das brasas de cada fogueira era um `CanvasLayer`
que ficava vazio, porque o nível manda desenhar as brasas noutro nó, e o renderer percorre cada
`CanvasLayer` com todas as luzes em cada frame, mesmo sem nada para desenhar. Eram 167. O nó passou a
criar a camada só quando ninguém lhe diz onde desenhar (ver "Sons no mundo: o fogo e as suas
brasas"), e o frame desceu cerca de 4 ms, com a mesma imagem. Esconder as camadas não chegava
(7,99 ms), e tirá-las do ecrã pelo `RenderingServer` baixava o custo mas dava um erro do motor por
fogueira.

Numa versão anterior do mesmo dia, com 496 fogueiras, alternaram-se corridas da base deste trabalho
(commit `4c361a2`) e do ramo. As fogueiras e o campo, sem o fundo vivo (`measure_lighting.gd`, média
das 20 configurações da sonda), davam 6,94 e 6,66 ms contra 6,53 e 6,91 ms na base, dentro da
diferença entre duas corridas da mesma versão. A entrada pelo menu (`measure_shader_warmup.gd`) não
mudava: o nível ficava à vista 3,96 e 4,03 s depois do clique (base: 4,03 e 4,00 s), sem shaders
compilados em frames lentos. O nível sem iluminação (`measure_level1.gd`) também não mudava.

Os testes: `test_fire_scatter_rules.gd` (as regras em mapas feitos à mão, 9 casos),
`test_fire_scatter.gd` (as 167 fogueiras do nível), `test_fires_seated.gd`, `test_fire_field.gd`,
`test_propagation_on_demand.gd`, `test_backdrop_fires.gd`, `test_backdrop_motion.gd`,
`test_fire_flicker.gd` e `test_thunder_rooms.gd`. Este último exige vazia a lista de salas sem chamas
do nível e chamas à vista em 5 das 8 salas que já estiveram apagadas (nas outras 3, nenhuma rocha
passa na verificação do assento). Depois liga a opção só no teste, nas 8: nenhuma chama à vista em
nenhum ponto de câmara delas, e falha se o nome de uma zona deixar de existir. O
`test_backdrop_fires.gd` percorre as posições de câmara de cada sala e exige cada chama sobre tiles
sólidos em todas; repete-o com a janela em 16:10, 4:3, 21:9 e 32:9, com o nível já aberto, e exige as
mesmas chamas em todas; repete-o ainda com vistas de 2560 e 3840 px, que o jogo não mostra, e exige que
se apaguem as que ficariam sobre um vazio; constrói também o fundo com a câmara presa na abertura e
exige as mesmas chamas. O `test_sound_emitter.gd` exige que nenhuma fogueira traga uma camada de desenho (`CanvasLayer`)
sua. O
da colocação, o do campo, o do fundo e o do modo por propagação escrevem uma impressão digital do que
construíram. Sozinhos não a comparam com nada: quem reorganiza o código corre-os antes, guarda a
impressão e volta a corrê-los com `-- --expect=<impressão>`, que falha se ela mudou. As impressões não ficam escritas nos testes, porque mudariam a cada afinação de um valor. Dois shaders
ficam de propósito fora do pré-aquecimento (`test_shader_coverage.gd`): o `rim_fade`, que o campo
substitui, e o `distance_haze`, que o fundo vivo troca nas camadas Far, Mid e Near pelos materiais das
rochas.

#### Linha de vista: um componente por objeto

Cada cão e cada faixa de picos tem um nó `SightReveal` (`scenes/others/sight/`). De três em três
passos de física, com os componentes repartidos pelos três passos, o nó lança raios dos olhos da
personagem (o nó `Eyes`, script `SightEyes`) até três filas de pontos na caixa do elemento, do topo
à base (Rows), com os pontos de cada fila espaçados no máximo 96 px, contra a camada world. Para de
lançar quando a personagem vê metade dos pontos (Full Share); com menos, passa a fração vista à
regra, que desenha o elemento em parte. Um raio que encontra o corpo de uma personagem (um
`CharacterBody2D`) segue para lá dele, até quatro corpos por raio; o resto da camada world para-o.
A menos de 96 px dos olhos (Near Radius), o elemento conta como visto sem lançar raios. Antes dos
raios, o componente vê se a caixa está no ecrã, com a margem: os olhos calculam o
retângulo do ecrã uma vez por passo, e o que está fora não lança raios. Nos cães, o componente
pergunta também aos sentidos do cão (`DemonSenses.can_see`), e o sinal `warning_started` do cão
desenha-o por inteiro de imediato (`reveal_now`): assim, um cão que vê a personagem ou começa um
ataque está sempre visível. As regras (a memória dos picos, o tempo antes de esconder, as transições
e a opção) estão numa classe pura, `RevealRule`, verificada pelo `test_reveal_rule.gd`; o
`test_sight_reveal.gd` verifica o componente em cena. Os olhos registam-se numa variável estática ao
entrar na árvore, para que nenhum elemento procure a personagem em cada verificação. Sem olhos na
árvore, como numa cena aberta com F6, tudo se desenha, mas nada conta como visto.

A alternativa considerada foi uma máscara recortada pelo polígono de visibilidade da personagem,
calculado em cada frame com o varrimento angular descrito pela
[Red Blob Games](https://www.redblobgames.com/articles/visibility/). Dava um recorte exato ao píxel,
mas obrigava a extrair os segmentos de toda a geometria do nível e a reorganizar as cenas dos níveis
para pôr os elementos escondidos sob a máscara. Ficou de lado por esse custo e esse risco. Pode
entrar mais tarde como acabamento visual, mantendo a regra de jogo deste componente. Uma luz 2D
invisível com sombras faria o mesmo na placa gráfica, mas misturava-se com o sistema de luz previsto.

Custo (`measure_sight_reveal.gd`, duas execuções, 2026-11-16). O nível 1 tem 171 componentes (99
cães e 72 faixas de picos). Com a personagem no início do nível, antes do corte fora do ecrã, os
componentes acrescentavam em média cerca de 2,0 ms por frame aos scripts de física e 0,4 ms aos de
desenho, acima dos 2 ms que um sistema pode gastar. Com o corte, e escrevendo a opacidade só quando
muda, acrescentam até 0,14 ms aos scripts de física (numa das execuções, a diferença ficou dentro do
ruído) e 0,16 a 0,25 ms aos de desenho. Sem câmara, que é o pior caso, todos olham: com 40 elementos
escondidos atrás de uma parede (20 cães e 20 faixas de picos de quatro tiles), cerca de 0,26 ms e
0,05 ms; com 200, cerca de 2,4 ms e 0,3 ms; com 40 cães à vista, 0,17 ms e 0,06 ms. Os 200
escondidos passam os 2 ms porque um elemento escondido lança um raio por cada ponto das três filas;
com a fila única da primeira versão, eram cerca de 0,9 ms. Este caso não acontece no jogo: o nível 1
tem 171 elementos no total e, com o corte fora do ecrã, só lançam raios os que estão no ecrã. Se
um nível se aproximar dele, baixar o Rows para 2 ou 1 reduz na mesma proporção os raios dos
escondidos. Os picos já vistos não custam nada, porque deixam de verificar. O pior frame variou
muito entre execuções, pelo que só as médias são citadas.

#### Poeira de contacto: um componente que só ouve

A poeira que a personagem e os cães levantam do chão e das paredes (#259) é o nó `ContactDust`
(`scenes/characters/components/contact_dust/`). Está no próprio nível 1 (`level1.tscn`), antes dos
`Tiles`, para que a rocha tape o que entra nela; o nível iluminado herda-o, e assim continua a ser o
nível 1 mais o `LightingRig` e o `LivingBackdrop`; sem o fundo vivo, é nó a nó igual ao protótipo. O componente não altera a personagem nem os cães:
liga-se a sinais que já existiam e lê a posição e a velocidade de cada um. Da personagem, ouve o
salto (`jumped`), o salto da parede (`wall_jumped`) e a aterragem (`PlayerSounds.land_played`, que
dá a força do impacto); o deslize na parede lê-se em cada frame. Dos cães, ouve o aviso de ataque
(`warning_started`), a aterragem (`landed`) e a mudança de estado (`state_changed`), que acende o
fumo quando o crucifixo os repele e o apaga quando recuperam.

- **Onde aparece.** Cada sopro sai do ponto onde a ação acontece. Os emissores desenham em
  coordenadas do mundo e sem physics interpolation: com ela, um emissor deslizava da posição da
  ação anterior para a nova. Dois saltos ou duas aterragens seguidas alternam entre dois pares de
  emissores, para que o segundo sopro não corte o primeiro. Um salto feito já fora da beira, no
  tempo de tolerância, não levanta poeira, porque os pés já não tocam no chão.
- **Força da aterragem.** O tamanho e a velocidade da nuvem crescem com a altura da queda. A partir
  de 80 % da queda forte (cerca de 387 px, pela conta) saltam também pedrinhas.
- **Cães.** Os emissores de um cão só se criam no primeiro evento dele: o nível 1 tem 99 cães, e a
  maioria nunca avisa perto da personagem. Quando um cão sai da cena (`tree_exiting`), os seus
  emissores saem com ele.
  O aviso desenha-se sem luz, para se ver no escuro.
- **Fewer particles.** Cada emissor passa a metade das partículas, com pelo menos uma, pelo que o
  aviso dos cães nunca fica sem poeira. O componente reage ao `option_changed` das opções.
- **Valores.** Em `ContactDustStats`. O nível 1 usa o `lust_contact_dust_stats.tres`; os níveis 2 e
  3 recebem o seu, com a cor do chão deles.
- **Shaders.** Os do sopro continuam, por agora, em `scenes/levels/prototypes/lighting/`, porque
  outro ramo os referencia pelo caminho. Passam para `scenes/others/shaders/` depois de esse ramo
  entrar no `dev`.

O `test_contact_dust.gd` verifica que a poeira sai dos pés no segundo salto e não no primeiro, que
nenhum emissor usa physics interpolation, que um segundo salto rápido deixa o primeiro sopro onde
estava e que um salto fora da beira não sopra, que a queda forte dá uma nuvem maior e mais rápida e
lança pedrinhas e a fraca não, que o rasto do deslize corre na face da parede e para no chão, que o
salto da parede sopra da face dela, que o aviso de um cão sai para o lado contrário à personagem
mesmo com Fewer particles, que o fumo acaba quando o cão recupera, que os emissores de um cão saem
com ele, que o Fewer particles reduz e repõe todos os emissores, que a personagem faz exatamente o
mesmo percurso, frame a frame, com e sem o componente, e que, no nível iluminado, o componente fica
antes dos `Tiles` depois de o `LightingRig` montar os seus nós e ouve a personagem e os 99 cães.

Custo medido com o `measure_contact_dust.gd` (ver "Testes e medidas"), diante do grupo de cães mais
denso do nível 1 (8 num ecrã), em 600 frames, com os mesmos eventos com e sem poeira (5/12/2026):

| Caso | Eventos | Frame inteiro, sem janela (3 execuções) | GPU, com janela (1 execução) |
|---|---|---|---|
| Normal | 2 saltos, 25 aterragens, 4 avisos | 1 903 a 2 353 µs com poeira; 1 862 a 2 335 µs sem | 2,57 ms com; 2,59 ms sem |
| Pior caso (`--stress`) | o mesmo, mais os 8 cães a fumar e 100 avisos | 1 893 a 2 400 µs com poeira; 1 877 a 2 001 µs sem | 2,62 ms com; 2,59 ms sem |

As diferenças ficam dentro do ruído entre execuções. Numa medida anterior, na primeira execução com
janela e poeira, o pior frame chegou a 95,7 ms, contra 13,3 ms sem ela; nas três seguintes com
poeira ficou entre 11,4 e 15,5 ms. A causa provável é a compilação dos shaders do sopro no primeiro uso, que o
renderer Compatibility guarda depois em cache; o pré-aquecimento dos shaders da versão para o
itch.io deve cobri-la, porque inclui estes shaders.

#### Menus, pausa e opções

A cena principal fica carregada durante todo o jogo e contém o menu principal, o menu de pausa, um
nó `LevelSlot`, onde entra o nível escolhido, e o mapa desse nível com o minimapa e o mapa grande
(`LevelMap`, `Minimap` e `BigMap`). Os menus apenas emitem sinais; é o `main.gd` que decide
o que fazer. Por isso, um nível não precisa de incluir menus nem pausa.

Cada fase de um nível é uma cena própria, com a sua personagem e a sua câmara, e só a fase em curso
está carregada. A passagem para a fase seguinte faz-se por uma área `PhaseExit`, que indica apenas o
caminho do ficheiro da fase seguinte, e não a cena, para que carregar uma fase não carregue também a
seguinte. Quando a personagem entra nessa área, o Main escurece o ecrã em 0,25 s
(Main › Fade Time), congela a fase, carrega a seguinte noutro thread e, com o ecrã preto, troca uma
pela outra e volta a clarear. As duas fases do nível 1 levaram, em conjunto, cerca de 0,1 s a
carregar (medido a 2026-10-19), pelo que o carregamento termina antes de o ecrã ficar preto. Durante
a passagem, o Esc não pausa. Se a janela perder o foco durante a passagem, o jogo pausa logo que ela
acaba, salvo se o foco voltar antes, para a fase seguinte não correr sem ninguém a ver.
Uma fase aberta com F6 não tem o Main: a porta muda de cena diretamente,
sem escurecer. O `test_phase_exit.gd` verifica as duas situações. Uma `PhaseExit` sem fase seguinte é
o fim do nível (no nível 1, só depois das últimas falas da Asmodeu).

No fim de um nível, o Main procura na lista Levels o nível seguinte da partida: o primeiro elemento,
depois do nível atual, com Continues Run ligado. Se o encontrar, a passagem é mais longa do que a de
uma fase, para marcar a mudança de pecado: o ecrã escurece em 0,6 s (Main › Level Fade Time), fica
preto durante 0,8 s (Main › Level Hold Time), ou enquanto durarem a montagem do nível e o
pré-aquecimento dos shaders, se for mais, com a indicação de gravação, e volta a clarear em 0,6 s. Durante o preto, o nível seguinte já está carregado, mas congelado, para nada se mexer sem se
ver. A gravação passa diretamente para o início do nível seguinte, com o que o fim do nível marcou.
O nível acabado não chega a ser gravado, para que o Continue não regresse a um nível sem saída. Por
isso, fechar a janela antes de o nível seguinte entrar perde o fim, que se repete a partir da última
gravação. Sem nível seguinte (o último da partida, ou um nível fora dela, como a sala de teste), o
Main escurece o ecrã e volta ao menu principal; dentro da partida, grava antes o que o fim marcou.

Do menu para um nível, a passagem também é mais longa do que a de uma fase, para dar tempo ao
jogador de se preparar (#354, do playtest de 3/12): o menu escurece em 1 s (Main › Menu Fade Time),
o ecrã fica preto durante 0,8 s (Main › Menu Hold Time), ou enquanto durarem a montagem do nível e
o pré-aquecimento dos shaders, se for mais, e o nível clareia em 1 s. Vale para todas as
entradas a partir do menu: o New Game, o Play de um nível, o Continue e o Load. Durante o preto, o
nível já está carregado, mas congelado. Enquanto o ecrã está preto, lê-se «Loading...» no canto
inferior direito, no sítio do «Saving...», para o jogador saber que está a carregar. Num New Game, o
«Saving...» só aparece quando o «Loading...» sai, pelo que os dois nunca se veem ao mesmo tempo. Usa
o mesmo rótulo do «Saving...» (`DotsLabel`): a palavra fica parada e os pontos contam de um a três à
direita dela, recomeçando a cada vez que o texto aparece (playtest de 5/12). Os dois rótulos reservam a
largura de «Loading...», a palavra mais comprida (DotsLabel › Room For), e por isso começam no mesmo
x; antes, cada um reservava a sua e as palavras começavam a 22 px uma da outra
(`test_loading_saving_edge.gd`). Aparece no primeiro frame preto, antes de o nível ser criado, e sai
quando o ecrã começa a clarear. Desliga-se no Inspector do Main (Show Loading).

A montagem do nível 1 ocupa um único frame do jogo, de cerca de 2,2 s na máquina de teste. Antes, o
«Loading.» ficava parado durante esse tempo: com ele à vista só se desenhavam 4 frames, todos com um
ponto (#390). Agora, cada nó que entra na árvore durante a montagem dá ao rótulo a oportunidade de
avançar: passados 0,4 s do último passo, acende o ponto seguinte e pede ao motor um frame só para o
mostrar (`count_through_a_build()`, em `dots_label.gd`). A ordem da montagem não muda, e nenhum nível
precisa de saber que isto acontece. No nível 1 veem-se cinco passos seguidos, e o tempo mais longo
sem mudança desce de 2,2 a 2,4 s para 0,6 a 0,8 s (um troço da montagem não cria nós durante quase
0,5 s). Os frames a mais custam, em média, 0,19 s numa espera de 2,35 s (quatro entradas com e quatro
sem, `tests/measures/measure_loading.gd`, 2026-12-16). Dividir a montagem por vários frames ficou de
lado, porque obrigava a mudar a ordem por que o nível se prepara.

O `test_loading_label.gd` verifica o texto no Play, no Continue e num New Game, que os pontos contam
por ordem durante a montagem de um nível lento, e que o texto não aparece no regresso ao
menu, numa mudança de fase nem na passagem para o nível seguinte. Até ao fim da passagem, as teclas não chegam aos menus e o Esc não
pausa, para um Enter a mais não escolher nada no menu que se está a apagar; o mesmo vale para o
regresso ao menu no fim de um nível. Antes, o menu desaparecia no frame do Enter. O
`test_menu_transitions.gd` mede os três tempos, com uma folga de 4 frames, e verifica que o nível
fica parado durante o preto e que as teclas carregadas durante a passagem não mudam nada.

A ordem dos níveis está só nessa lista: nenhum nível sabe qual vem a seguir. O Main reconhece o
nível pela cena que está no `LevelSlot`, pelo que o fim de um nível da partida tem de estar na cena
que consta da lista; se estiver noutra, o Main volta ao menu e escreve um aviso. Cada elemento da
lista pode indicar o evento que o fim do nível marca (Done Event; no nível 1, `lust_done`). Um save
de um nível com esse evento marcado, como o de uma versão em que esse nível era o último, faz o
Continue avançar para o início do nível seguinte, que fica gravado. Uma versão só com o nível 1, como
a do itch.io, obtém-se com a feature tag `first_level_only` no preset de exportação, que liga Main ›
First Level Only, sem alterar a cena. O preset «Windows Desktop» do repositório tem essa tag: o jogo
exportado acaba no nível 1 e volta ao menu, e o editor continua a jogar a subida toda. No jogo
exportado, um save com o nível 1 acabado fica concluído: o slot mostra «Complete» a seguir ao nível,
e nem o Continue nem o Load o abrem (ver "Gravação do jogo"). O `test_finished_save.gd` verifica-o,
e também que, sem a tag, o mesmo save continua a avançar. O `test_level_chain.gd` verifica a subida com três níveis
vazios, incluindo a duração de cada passagem, o Continue no nível alcançado e depois de um nível
acabado, os níveis seguintes desligados, a versão só com o primeiro nível, um nível fora da partida,
dois fins no mesmo frame, a perda de foco durante a passagem e a lista do próprio jogo (luxúria,
gula, avareza).

A pausa usa `get_tree().paused`. O Main corre sempre (Process Mode Always) e só o `LevelSlot`, o
`LevelMap` e o `Minimap` são Pausable: o nível e o mapa dele param, e o Main continua a receber o Esc. O overlay de depuração continua ativo, e o
mesmo acontece a qualquer nó de um nível com Process Mode Always. Perder o foco da janela também pausa,
se a opção Pause when unfocused do jogador (separador Display) e o Main › Pause On Focus Loss
estiverem ligados. O segundo convém desligar quando se afinam valores pelo separador Remote do editor
(`test_pause.gd`).

Na pausa, um véu preto a 90 % (`MenuBackdrop` › Background Alpha) cobre o nível, que continua a
ver-se por baixo (#284; era 60 %, depois 80 %). A música dos menus (`MenuMusic`) entra quando a pausa abre e sai
quando fecha, em 1,5 s de cada vez. O ouvido sente o volume em decibéis e não no ganho: subir o ganho
em linha reta trazia quase todo o volume nos primeiros instantes e tirava-o de repente no fim. Por
isso a subida e a descida seguem uma curva cúbica (Fade Curve), lenta ao começar a subir e rápida ao
começar a descer: fica mais perto de uma variação regular do volume, sem a espera em silêncio de uma
rampa em decibéis a partir de −80 dB. O `test_menu_music_fade.gd` mediu, a meio de cada fade, 0,125 do ganho (−18 dB),
contra 0,500 (−6 dB) da linha reta.

O Espaço e o A servem para saltar e para confirmar nos menus, e o B para voltar. Os
botões do Godot disparam quando a tecla é largada, e o B fecha a pausa também ao ser largado. Isso
não chega: num toque rápido, carregar e largar chegam no mesmo frame, e o Godot considera a ação
acabada de carregar durante todo esse frame. Por isso o jogo retoma no frame seguinte ao da tecla que
o retomou. Os testes confirmam que retomar com o Espaço, o A ou o B, também num toque rápido, não faz
saltar nem interagir; com o jogo a retomar no próprio frame, a personagem saltava.

O MAIN MENU da pausa pergunta antes de sair (#354), porque voltar ao menu perde o caminho feito
desde a última gravação: «Going back to the main menu loses what you did since the last save.». A
pergunta abre com KEEP PLAYING selecionado, para um Enter a mais não deitar esse caminho fora, e o
Esc e o B respondem KEEP PLAYING, com a pausa ainda aberta. É a mesma cena das outras perguntas
(`MenuDialog`): o ecrã desfoca-se e escurece por trás, e as cruzes da pausa escondem-se enquanto a
pergunta está aberta. O LEAVE escurece a pausa em 1 s (Main › Menu Fade Time), com o nível congelado,
e o menu principal clareia em 1 s; antes, a troca era imediata (`test_menu_transitions.gd`,
`test_pause.gd`).

As opções (volume dos buses Master, Music, SFX, Ambience e UI, som mono, som em segundo plano, modo
e tamanho da janela, V-Sync, limite de FPS, pausa ao perder o foco, os efeitos descritos em "Efeitos
e áudio", força da vibração do comando, vibração contínua, manter o salto para se soltar do agarrão,
mostrar o que a personagem não vê e controlos) estão no autoload
`Settings`, porque têm de estar aplicadas antes de qualquer cena. Gravam-se em
`user://settings.cfg` (no Windows, `%APPDATA%\P2D\`: a pasta tem um nome fixo, definido no
`project.godot`, para que mudar o título do jogo não deixe as opções e os saves para trás), um ficheiro de texto
legível, com número de versão, no formato descrito em "Formato do ficheiro das opções". Um ficheiro
em falta ou ilegível, ou com valores de tipo errado ou que não são números, dá os valores
predefinidos; um volume, ou uma força do tremor ou da vibração, fora do intervalo fica no limite
mais próximo, e um limite de FPS, um modo ou um tamanho de janela que não estão na lista dão o
predefinido. O limite de FPS só limita o desenho; a física mantém-se nos 60 passos por segundo. O volume de cada bus no
`default_bus_layout.tres`, acertado no painel Audio do editor, é a mistura do jogo; a opção de volume
escala-a, pelo que 100 % deixa o bus na mistura e 50 % põe-no 6 dB abaixo. O `Settings` lê a mistura
do ficheiro, e não do AudioServer, porque este já pode ter sido mudado por outro nó de opções. Antes,
a opção substituía o volume do bus, e o que se acertava no painel Audio não chegava ao jogo: o
Ambience, a −8,24 dB no ficheiro, tocava a 0 dB. Os menus nunca alteram o áudio, a
janela ou o motor diretamente: pedem a mudança ao `Settings`, que a aplica e grava. Com o jogo
embutido no editor, o ecrã inteiro não se aplica (só a janela normal é suportada); experimenta-se com
o jogo numa janela à parte ou numa exportação.

#### Formato do ficheiro das opções

O `settings.cfg`, na versão 2 (ADR 0082), guarda apenas as opções cujo valor escolhido difere do
predefinido, como o `project.godot`. Uma tabela no `settings.gd` (`OPTIONS`) indica, para cada
opção, a secção, a chave, o valor predefinido e os valores aceites, e conduz a leitura, a gravação,
a reposição e a migração. Cada secção corresponde a um separador do menu de opções (desde a #340:
a vibração, a vibração contínua e o Hold to escape passaram do Accessibility para o Controls, que já
os guardava), com uma exceção desde a #355: a secção `effects` já não tem separador, e as suas
chaves aparecem no Display e no Accessibility. As chaves não mudaram de secção, pelo que os
ficheiros já gravados continuam válidos e a versão não sobe:

| Secção | Chaves |
|---|---|
| `audio` | o volume de cada bus (`Master`, `Music`, `SFX`, `Ambience`, `UI`), de 0 a 1; `mono`, `background_sound` |
| `display` | `window_mode` (`exclusive`, `borderless` ou `windowed`), `window_size`, `vsync`, `fps_cap` (`none`, `display_rate`, `30`, `60`, `120` ou `240`), `pause_on_focus_loss` |
| `effects` | `screen_shake` e `flashes`, de 0 a 1; `motion_blur`, `reduce_motion`, `cinematic_bars`, `background_motion`, `reduced_particles` |
| `controls` | `profile`, `pad_buttons`, `vibration`, `constant_vibration`, `hold_to_escape`, `crucifix_toggle` |
| `accessibility` | `show_hidden` |
| `bindings` | as teclas, os botões do rato e as peças do comando do perfil Custom, por ação (ver "Controlos: perfis e remapeamento") |
| `meta` | `version` |

Razões da escolha:

- Uma mudança de valor predefinido chega a quem nunca escolheu essa opção. A versão 1 gravava todas
  as opções, pelo que um ficheiro com `fullscreen = false` não distinguia a escolha da janela do
  valor predefinido de então, e esse valor mudou duas vezes desde 22/11.
- Repor um separador consiste em repor, pela tabela, as opções que ele mostra (`reset_options`), e
  uma opção nova é uma linha da tabela, mais o
  seu getter, o seu setter e, se o tiver, o código que a aplica. A alternativa de escrever cada
  opção à mão, como na versão 1, levaria o script a cerca de 1000 linhas repetidas.
- Em contrapartida, quem escolher um valor igual ao predefinido deixa de o ter gravado e passa a
  seguir os predefinidos futuros.

Ecrã. O modo predefinido é o ecrã inteiro exclusivo, que a documentação do Godot recomenda para
jogos; o ecrã inteiro sem bordas e a janela são escolhas. O tamanho da janela é um de seis tamanhos
16:9, de 1280×720 a 3840×2160, e grava-se tal como foi escolhido. Aplica-se o maior tamanho da
lista, até ao escolhido, que seja menor do que a área útil do ecrã (o ecrã sem a barra de tarefas)
nas duas dimensões; sem escolha, a janela é a maior que cabe. A margem existe porque, no Godot
4.7.2 em Windows, uma janela do tamanho do ecrã não sai do ecrã inteiro (godotengine/godot#120283).
O tamanho conta com a moldura da janela (barra de título e bordas): em janela, lê-se da própria
janela (`get_size_with_decorations`); em ecrã inteiro, onde não há moldura, usa-se a medida a 96 dpi
no Windows 11, 16 × 39 px (medido a 2026-11-30), escalada pelos dpi do ecrã. Num ecrã de 1920×1080
com a barra de tarefas, a área útil é 1920×1032, e a lista oferece 1280×720 e 1600×900. Numa área
útil de 2048×1104, 1920×1080 caberia sem a moldura, mas com ela não.
Um modo ou um tamanho novos experimentam-se primeiro (`preview_window_mode`, `preview_window_size`)
e só passam a escolha quando o jogador os mantém (`keep_window`); `revert_window` repõe os
anteriores. Com o ecrã das opções aberto, o que se mantém entra no rascunho e só se grava com o
Apply (ver Aplicar, mais abaixo). Um modo por confirmar ou por aplicar nunca é gravado: se o jogo
fechar antes, arranca no último modo gravado.

No separador Display, o modo escolhe-se numa lista (Fullscreen, Borderless, Windowed) e o tamanho
noutra, com os tamanhos que cabem no ecrã onde o jogo está. Em ecrã inteiro, a lista dos tamanhos
fica desativada, mas pode ser selecionada, e a linha de baixo diz porquê ("Choose Windowed above to
change it"). Um modo ou um tamanho escolhido aplica-se logo e abre uma pergunta, "Keep these display
settings?", com Go back já selecionado, para um Enter a mais nunca manter um ecrã que o jogador não
vê. Go back, Esc ou B repõem o anterior, e a pergunta repõe-no sozinha ao fim de 10 s sem teclas
(OptionsMenu › Keep Seconds). Cada tecla recomeça os 10 s: quem carrega numa tecla está a ver o
ecrã, e assim ninguém perde a escolha por ler devagar. A contagem segue com o jogo em pausa e com o
tempo do motor abrandado. A pergunta é a mesma cena do menu principal (`scenes/screens/menu_dialog.tscn`), com os
cantos, as cruzes e o desfoque por trás, que cobre o ecrã inteiro (#354); antes, cobria só a caixa
da pergunta, que se via como um quadrado preto (`test_menu_response.gd`). No lugar desse quadrado,
atrás do texto e dos cantos, fica uma placa escura, opaca a 75 % no centro, que se esbate ao longo
de 90 px até desaparecer na borda da pergunta (MenuDialog › Theme Overrides › Styles › Panel), para o
texto se ler sobre qualquer fundo. Serve todas as perguntas dos menus, também a do Reset, que é mais
larga (`test_menu_dialog_plate.gd`). Esse teste lê as propriedades da placa, porque sem janela não se
desenha nada; os píxeis mediram-se com janela a 6/12 (`tests/measures/shoot_dialog_plate.gd`). Com um
ecrã branco por trás, a placa sai opaca a 76 % no centro, a pergunta lê-se a 9,8:1 e, junto à borda,
a placa já não se distingue do fundo (1,04:1). Com um ecrã preto por trás, a pergunta lê-se a
20,6:1. O mínimo da WCAG para texto é 4,5:1. Sobre o desfoque escuro dos menus, a placa também não se
distingue do ecrã ao lado: 1,06:1 na pergunta do New Game sobre um slot ocupado, o caso do playtest de
12/12. Por isso, uma linha creme de 3 px liga a ponta de cada braço de um canto ao canto seguinte,
rente à borda exterior dos cantos e 2 px por baixo deles, para não ficar uma falha na junção
(MenuDialog › Ornaments › Frame; `test_menu_dialog_plate.gd`). A cor é a do contorno das teclas sobre
fundo preto (o creme a 55 %, `827d76`), mas opaca: a pergunta é uma janela transparente, e o que nela é
translúcido chega ao ecrã com o alfa aplicado duas vezes. Com o creme a 55 %, a linha saía a `4d4a46`
sobre preto (2,4:1). Opaca e com 2 px, ficava com 1,33 px numa janela de 1280×720 e descia para 1,8:1
em três lados. Com 3 px, mede-se a 12/12 entre 4,6:1 e 5,0:1 contra a placa, em 1600×900 e em
1280×720, e a 5,1:1 sobre preto. O mínimo da WCAG para elementos gráficos é 3:1. Sobre um ecrã branco,
que nenhum menu mostra atrás de uma pergunta, a linha quase não se vê (1,2:1). O Godot só fecha um diálogo com o `ui_cancel` de uma tecla,
pelo que o `MenuDialog` trata também o B do comando, que antes não fechava a pergunta do menu
principal.

O limite de FPS grava-se por nome. `display_rate` segue a frequência do ecrã onde o jogo está
(arredondada; 60 se o sistema não a souber), para o mesmo ficheiro servir num ecrã de 60 Hz e noutro
de 240 Hz; a lista mostra a frequência atual, como "Display rate (240 FPS)". Os limites fixos gravam-se
como texto (`"120"`), para a chave ter um só tipo. Os números da versão 1 migram para o texto, e o 0,
sem limite, passa ao predefinido (`none`).

Versões:

- Um ficheiro da versão 1, ou sem versão, passa à versão 2 ao ser lido e é regravado. Cada opção vai
  para a secção do seu separador, com a mesma chave. `fullscreen = true` passa a `borderless`, o
  ecrã inteiro que a versão 1 mostrava; `fullscreen = false` dá o novo predefinido, porque a versão 1
  não distinguia a escolha do predefinido. Só os computadores do grupo têm ficheiros da versão 1.
- Um ficheiro de versão mais recente lê-se no que esta versão conhece; ao gravar, mantêm-se o
  número da versão e as chaves que esta versão não conhece.
- Os ramos anteriores à versão 2 leem um ficheiro da versão 2 como se fosse da versão 1 e regravam-no;
  as opções que mudaram de secção voltam aí aos valores predefinidos.
- Uma chave nunca muda de sentido: uma opção com outro significado leva uma chave nova. A versão
  só sobe quando uma chave muda de secção, de tipo ou de sentido.

O `tests/test_settings.gd` cobre a gravação apenas das escolhas, a migração da versão 1 (com o ecrã
inteiro ligado e desligado, e o limite de FPS em número), o ficheiro de versão mais recente, a
reversão do modo e do tamanho, o ajuste do tamanho ao ecrã com e sem moldura, os tamanhos
oferecidos, e o limite de FPS por nome e pela frequência do ecrã. O `tests/test_options.gd` cobre os
três modos, os tamanhos oferecidos e desativados em ecrã inteiro, a pergunta com Go back
selecionado, o Esc, o B e o Keep, a pergunta depois de um tamanho novo, e os 10 s sem teclas e o
recomeço com uma tecla.

#### Efeitos e áudio

As opções sobre o que pisca e o que se move sozinho guardam-se na secção `effects`; desde a #355,
cinco estão no separador Accessibility e duas no Display. O Audio e o Display têm mais três. Cada script guarda o `Settings` uma vez (`get_node_or_null("/root/Settings")`) e lê
a opção sempre que a usa. Os que guardam estado, como o fundo dos menus e a poeira do nível, só o
alteram quando o valor muda. As barras já seguradas ou já dentro não voltam a ler a opção; por
isso o `Settings` emite `option_changed(secção, chave)` sempre que o valor de uma opção muda por
um setter ou por um reset, e o `TalkFraming` põe as barras de imediato no estado novo quando a
Cinematic bars ou o Reduce motion mudam na pausa, sem deslizar, porque na pausa a animação ficava
parada até o jogo continuar. A câmara de uma conversa já a decorrer fica com o Reduce motion com
que a conversa começou; a opção conta na conversa seguinte. Onde não há autoload, como no editor,
onde o fundo dos menus também corre, ou num teste sem ele, tudo funciona como antes das opções.

| Opção (separador) | Predefinido | Efeito |
|---|---|---|
| Flashes (Accessibility) | 100 % | multiplica a luz dos relâmpagos (`lightning_flash.gd`) e o branco da morte (`bramble_death.gd`); a 0 % nenhum acende, e a paragem do golpe mantém-se; no encanto, multiplica a luz da onda e baixa o brilho do anel e das faixas dos paralisados até 85 % (`charm_wave.gd`, `charmed_look.gd`); na barra de alma, multiplica a força da luz atrás da cruz e, a 0 %, não a acende (`soul_hud.gd`); mudar a opção com a luz acesa só vale na luz seguinte, no máximo 1,05 s depois |
| Motion blur (Display) | ligado | o rasto das deslocações rápidas da câmara nas cenas de câmara (`GameCamera.set_motion_blur`); a linha está escondida desde 26 de dezembro de 2026, porque as cenas de câmara dos níveis passaram a cortar e só as viagens (Cuts To The Shots desligado) deixam rasto; não foi apagada, liga-se na propriedade `motion_blur_shown` do `OptionsMenu`, e os testes verificam-na ligada e escondida por defeito |
| Reduce motion (Accessibility) | desligado | as cenas de câmara cortam para cada plano e de volta à personagem, sem arranque, aproximação, tremor, viagem nem rasto, e cada plano fica o mesmo tempo (`camera_cutscene.gd`); no encanto, o anel deixa de deformar o cenário e de separar a cor, não há estilhaços, e as faixas dos paralisados param, sem fiapos (`charm_wave.gd`, `charmed_look.gd`); na conversa, a câmara não se desloca (a partir da conversa seguinte, se mudar a meio de uma) e as barras entram por fade; a abertura do nível 1 e a lição do crucifixo não mudam a câmara (a partir do momento seguinte, se mudar a meio de um); a névoa da resposta apontada na roda fica parada; as cruzes dos menus deixam de se afastar e voltar (`menu_crosses.gd`); o aviso do tutorial não pulsa quando chama a atenção (`prompt_band.gd`); na barra de alma nada se mexe: a aura fica no primeiro desenho e saem o solavanco, os pulsos, os estalos, o brilho e as partículas, ficando as cores, a barra que fica para trás, o clarão e, a regenerar, um brilho fixo na ponta; a faixa do enchimento fica parada e a barra clara desce sem arder; a luz atrás da cruz acende-se na mesma, com os raios parados, e ligar a opção com a luz acesa só a para na luz seguinte, no máximo 1,05 s depois (`soul_hud.gd`, `soul_bar_feedback.gd`, `soul_bar_ink.gd`); no fundo vivo do nível 1, o fumo e o ar quente ficam parados na imagem do momento, as brasas param onde estão e a luz dos fogos deixa de tremer, no valor médio, no fundo e no terreno; as chamas continuam a mexer, como as fogueiras (`backdrop_fires.gd`, `fire_field.gd`) |
| Cinematic bars (Accessibility) | ligado | as barras pretas das conversas e as que um momento segura sem conversa, como a abertura do nível 1, a espera da lição do crucifixo e as falas da lição do mapa |
| Background motion (Accessibility) | ligado | desligado, imobiliza o fumo, o brilho, os raios e a respiração da personagem no fundo dos menus e esconde as brasas; no nível, o vento e o fogo deixam de lançar brasas, as que estão no ar apagam-se e a poeira do ar esconde-se. A poeira de contacto mantém-se, porque responde à personagem e aos cães. Na roda das respostas, a névoa da apontada fica parada. O fundo vivo do nível 1 para como com o Reduce motion |
| Fewer particles (Display) | desligado | metade das partículas, arredondada e com pelo menos uma (`GameSettings.particle_amount`): poeira do ar e de contacto, brasas do vento, do fogo e do fundo vivo do nível 1, partículas da barra de alma (as brasas do dano, as faíscas da regeneração e as da ponta quando a barra enche; a luz da cruz não tem partículas); as brasas do fundo dos menus não mudam |
| Mono (Audio) | desligado | junta os dois canais no bus Master, para quem ouve de um só lado: um `AudioEffectStereoEnhance` chamado Mono, com Pan Pullout a 0, o valor que a [documentação do Godot](https://docs.godotengine.org/en/stable/classes/class_audioeffectstereoenhance.html) indica para passar o estéreo a mono |
| Sound in background (Audio) | ligado | desligado, o Master fica em silêncio enquanto a janela não tem o foco |
| Pause when unfocused (Display) | ligado | perder o foco pausa o jogo (ver "Menus, pausa e opções") |
| Brightness (Display) | 50 % | a luz ambiente do nível 1, o único com o sistema de luz, de 0,20 a 0,50; a 50 %, 0,35, o aspeto de antes da opção (ver "Tamanho do texto e brilho") |
| Text size (Accessibility) | 100 % | 100, 125 ou 140 % nos textos lidos durante o jogo (ver "Tamanho do texto e brilho") |

Os testes mudam cada opção e repõem o valor predefinido no fim: `test_settings.gd` (metade das
partículas, mono e silêncio sem foco), `test_thunder.gd`, `test_bramble_death.gd`,
`test_camera_cutscene.gd`, `test_talk_framing.gd`, `test_talk_bars.gd` (barras seguradas sem
conversa, e as duas opções mudadas na pausa com as barras seguradas ou numa conversa),
`test_talk_close_shot.gd` (respostas do plano perto com o Reduce motion),
`test_scene_framing.gd` (abertura e lição com o Reduce motion, só em memória),
`test_options.gd`, `test_menu_backdrop.gd`, `test_wheel_legibility.gd` (névoa da roda),
`test_wind_embers.gd`, `test_rising_embers.gd`,
`test_level1_lit.gd` (poeira do nível 1), `test_contact_dust.gd` (poeira de contacto),
`test_backdrop_motion.gd` (fundo vivo: Reduce motion, Background motion e Fewer particles mudados a
jogar, com as chamas sempre a mexer, e o fumo e o ar quente parados na pausa) e `test_pause.gd`. O fundo dos menus e o nível 1 são testados também com as opções já escolhidas
quando entram, como acontece com as opções lidas do ficheiro.

#### Tamanho do texto e brilho

Mínimo legível (#341), fixado com a Times New Roman e revisto para a Cinzel na #390 (ver abaixo).
Todo o texto do jogo tem pelo menos 26 px de altura de tinta num ecrã de 1080 linhas e um contraste
de 4,5:1 com o fundo, com uma exceção aceite: os títulos das licenças, no ecrã dos créditos, ficam
entre 3,4:1 e 4,6:1, como texto grande (ver "Ecrã dos créditos e licenças"). A altura de tinta vai do
topo da letra mais alta ao fundo da mais baixa. As diretrizes de acessibilidade da Xbox (XAG 101)
medem-na do topo das hastes (b, d, h) ao fundo das descendentes (g, p, y), o que na Times New Roman dá
o mesmo. Os 26 px são o valor que essas diretrizes indicam para consolas; para PC indicam 18 px.
Escolheu-se o valor de consola porque o jogo se joga também com comando, a uma distância maior do
ecrã. A tinta mede-se nas próprias fontes: na Times New Roman, a letra dos menus até à #390, ocupava
91 % do tamanho de letra. Para chegar aos 26 px, subiram:

- a descrição das opções, de 28 para 30 px;
- o nome das teclas nos avisos, de 39 para 40 px;
- as legendas do nível, de 40 para 42 px, e o aviso de agarrar, que passou a ter tamanho próprio, 42 px;
- as falas do balão, de 34 para 37 px, sem encolherem abaixo disso (antes até 28 px);
- o mínimo das respostas da roda, de 34 para 36 px (26,2 px de tinta no ecrã). As caixas das
  respostas passaram de 280 para 290 px, para todas as respostas do nível 1 caberem em duas linhas.

Com a troca de letra da #390, esta medida deixou de chegar para os menus. Na Cinzel, as minúsculas
são versaletes, sem hastes nem descendentes: só o «f», o «j» e o «q» passam do corpo da letra. Só com
b, d, h, g, p e y, as opções, a 29 px, têm cerca de 19 px de tinta, abaixo do que a XAG 101 indica para
consolas e acima do que indica para PC. O que se lê numa letra destas é a altura da minúscula. Por
isso, o mínimo passou a ter duas medidas, e todo o texto cumpre ambas:

- 26 px do topo da letra mais alta ao fundo da mais baixa, com todas as letras incluídas, como antes;
- 13 px de altura da minúscula, medida no «x». É a altura que a Times New Roman tinha nos textos mais
  pequenos que se aceitavam, os de 26 px de tinta.

Pela segunda medida, as opções melhoraram: a minúscula tem cerca de 19 px, contra 14 px na Times New
Roman a 32 px. As falas, em IM FELL English, têm hastes e descendentes: no tamanho mínimo do balão, têm
30 px de tinta e 13,6 px de minúscula (13,2 px em itálico). Cumprem por pouco, e por isso não podem
encolher. A alternativa era subir as opções para cerca de 39 px, o que o ecrã não comporta: já ocupa
1019 das 1080 linhas. Medido nas próprias fontes, letra a letra, a 16/12.

Os nomes dos separadores não escolhidos das opções passaram a uma cor mais clara, para chegarem
aos 4,5:1. Testes:
`test_text_floor.gd`, sem janela (alturas de tinta e da minúscula, as 22 respostas do nível 1, as legendas no zoom
mais afastado), e `tests/measures/measure_text.gd`, com janela (contraste medido nas capturas).

Tamanho do texto. A opção amplia só os textos lidos durante o jogo: o balão das falas, a roda das
respostas, os avisos do tutorial, as legendas do nível e os avisos de agarrar, de falar e de abrir
portões. Os menus
ficam fixos, mas cumprem o mínimo acima. O HUD ainda não acompanha a opção. Os passos são 100, 125 e
140 %. O teto de 140 % vem do balão: amplia-se inteiro, com o retrato e a roda, e a 140 % a caixa
da fala ocupa 1864 dos 1920 px do ecrã. O
[XAG 101](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/101)
pede que o texto se possa ampliar até 200 % do mínimo. A 140 %, os textos ampliados têm pelo menos
36,4 px de tinta, o que cumpre esse critério para PC (2 × 18 px), mas fica em 70 % do de consola
(2 × 26 = 52 px). Ir além, e ampliar também os menus, fica para a #369. A caixa desliza para dentro do ecrã com 16 px de margem
(Screen Margin) e volta ao lugar quando a opção desce, também sem uma fala nova. Cada texto do nível recebe um componente, o `TextScaler`, que o amplia a partir do centro de
baixo dos seus textos, para crescer para cima e não tapar o que assinala. Nos avisos do tutorial, a
origem do nó fica até 780 px acima do texto; o componente compensa a posição para o fundo do texto
ficar no mesmo sítio. Medido a 140 % nos 10 grupos de texto do nível 1: deslocam-se menos de 1 px
(antes desciam até 323 px). A opção muda na pausa e vê-se logo, também com o balão aberto.

Nas conversas, a roda das respostas cresce para baixo com a opção: acaba em y 697 a 100 %, 871 a
125 % e 975 a 140 %, num ecrã de 1080 linhas. A câmara guarda sempre pelo menos 221 px de altura para
as personagens (Min Room Height, no `TalkFraming`), o espaço que tinham a 100 %. Assim, o plano é o
mesmo nos três tamanhos e as personagens ficam inteiras acima da barra de baixo. Os 221 px são o
espaço a 100 % com as afinações de hoje e não se recalculam: se o Feet Gap, o Head Gap ou as barras
mudarem, o mínimo tem de mudar com eles. Na vez do homem, a 125 e a 140 %, as respostas de baixo
passam por cima das personagens, e a 140 % a última linha da roda entra 34 px na barra de baixo.
Sem mais nada, o contraste caía: medido no píxel mais claro atrás das letras de cada resposta, o
pior caso na conversa com a Velvet era 1,1:1 a 125 % (uma resposta sobre o corpo claro do homem) e
3,0:1 a 140 %, e no plano perto da Asmodeu era 1,1:1 nos dois tamanhos. Por isso,
acima de 100 %, todas as respostas ficam sobre a névoa escura que a 100 % só a apontada tem. A das
não apontadas é mais clara: 0,60 (Unpointed Plate Darkness), contra 0,70 da apontada. É o passo
mais baixo que mantém os 4,5:1 mesmo sobre branco puro, com a tinta medida no ecrã (0,92): dá
5,3:1, e 0,55 daria 4,4:1. Com 0,35, o primeiro valor experimentado, o pior caso a 125 % ficava em
2,7:1 na conversa com a Velvet, a única medida com esse valor. Com 0,60, o pior caso medido é
6,7:1 a 125 % e 11,8:1 a 140 % na conversa com a Velvet, e 7,3:1 e 6,1:1 no plano perto da
Asmodeu. A apontada continua a distinguir-se sem depender do escuro: cresce, e a plataforma e a
ligação invertem-se. As névoas seguem todas o mesmo relógio e param com as opções Reduce motion e
Background motion. Se o texto maior for escolhido na pausa, as névoas novas aparecem logo no
relógio da roda e não saltam ao retomar. O custo, medido com a roda sozinha numa janela de
1920 × 1080 sem vsync, são 4 draw calls a mais (de 22 para 26) e cerca de 0,04 ms por frame (de
0,30 para 0,34 ms, na média de três rondas; `tests/measures/measure_wheel_mists.gd`, que corre com
janela). Testes: `test_text_size.gd`, `test_talk_framing.gd` e `test_wheel_legibility.gd`; capturas
e contraste: `tests/measures/shoot_velvet_text_size.gd` e `tests/measures/shoot_asmodeus_close.gd`.

O plano perto do primeiro encontro com a Asmodeu segue a mesma regra: não depende do tamanho do
texto. Fica no zoom 2,20, com as duas figuras inteiras entre as barras. A 125 e a 140 %, a roda
maior passa por cima das figuras quando chega a vez do homem. Medido no retângulo desenhado de cada
figura: as respostas cobrem 46 % do homem e 16 % da Asmodeu a 125 %, e 52 % e 39 % a 140 %. Este
custo foi aceite. As alternativas eram inclinar mais a câmara ou aproximar menos acima de 100 %, e
ambas davam um plano diferente a quem usa texto maior. As outras conversas com ela mantêm o plano
dos 100 % (zoom 1,43), com a roda por cima das figuras, como na conversa com a Velvet. O
`test_talk_close_shot.gd` fixa o aceite a 125 e a 140 %: falha se o plano mudar com a opção, se as
respostas esperarem mais do que uma inclinação da câmara ou se cobrirem, em qualquer das duas
figuras, mais do que o medido, com 2 pontos percentuais de folga.

Brilho. A opção muda a luz ambiente do nível 1, o único com o sistema de luz (`LightingRig`), a cor
que escurece tudo o que nenhuma luz ilumina,
entre 0,20 e 0,50. A 50 % fica em 0,35, o valor de antes da opção. O teto de 0,50 é metade da luz
plena e é provisório: quer manter escuro o que está fora da luz, por causa do pilar «julgado sem
saber», e falta confirmá-lo a jogar. A luz do
homem e das fogueiras não muda. A cor do escuro calcula-se num só sítio, o `GameSettings`, que o
nível e a vista de calibração usam. As teclas de depuração F5 e F6 mudam a luz do nível, mas não a
da vista.

Ao escolher o brilho, aparece por baixo das opções do Display uma vista de calibração:

- à esquerda, um recorte da gruta do nível 1 com a luz ambiente escolhida, sem a sombra pintada que
  o nível lhe junta; por isso, fica um pouco mais claro do que no jogo;
- à direita, uma placa no tom de sombra da gruta (12 % do ambiente), com duas cruzes. A da esquerda
  tem 30 % do ambiente e deve ver-se mal. A da direita é preta pura e deve ficar escondida.

O jogador sobe o brilho até ver mal a cruz da esquerda. Medido no ecrã a 0, 50 e 100 %: a placa vale
6, 10 e 15 (vermelho, de 0 a 255), a cruz da esquerda 15, 26 e 38, e a cruz preta 0. A vista
desenha-se acima do fumo e dos raios do fundo dos menus: na primeira versão ficava por baixo, e o
fumo levava o preto puro a 11. A vista carrega o recorte da gruta só quando aparece pela primeira
vez (28 ms, uma vez). Na primeira versão, o menu das opções carregava com ela o sistema de luz dos
níveis e a imagem da gruta inteira, e demorava 602 ms a carregar; agora demora 111 ms (mediana de 5
medições sem janela, `tests/measures/measure_options_load.gd`). Testes: `test_brightness.gd` e
`tests/measures/measure_brightness_calibration.gd` (capturas e tons medidos).

#### Aviso de fotossensibilidade

O jogo já evita o problema na origem, que é o que as
[Xbox Accessibility Guidelines 118](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/118)
preferem a um aviso: os relâmpagos e o piscar da personagem quando é atingida não passam de três
clarões por segundo (ver "Trovões e relâmpagos"), e a opção Flashes baixa ou desliga os relâmpagos
e o branco da morte. O aviso completa estas medidas. Os sintomas e o conselho seguem os avisos da
[Xbox](https://support.xbox.com/help/family-online-safety/online-safety/photosensitive-seizure-warning)
e da [PlayStation](https://www.playstation.com/en-us/legal/health-warning/). O texto, em inglês como
o jogo, servirá o ecrã do primeiro arranque (#341) e a página do jogo (#337):

> **Photosensitivity warning.** This game has lightning flashes and a white flash when your
> character dies. A very small number of people may have a seizure when they see flashing lights,
> even with no history of seizures or epilepsy. If you feel dizzy or confused, your vision changes,
> your eyes, face, arms or legs twitch or shake, or you lose awareness for a moment, stop playing
> at once and see a doctor. You can dim or turn off these flashes in Options > Accessibility > Flashes.

#### Aspeto dos menus

O menu principal e a pausa seguem a maqueta do grupo: fundo preto, a personagem principal à
esquerda, iluminada por uma luz que entra pelo canto superior direito, e as opções à direita, em
maiúsculas, com uma cruz de cada lado da opção selecionada. A pausa tem a mesma composição, mas o
preto fica a 60 % de opacidade, para se continuar a ver o jogo por trás.

Enquanto a seleção não muda, as cruzes do menu principal, dos saves, da pausa e das perguntas
afastam-se até 5 px do texto e voltam, num ciclo de 1,8 s
que acelera e abranda sem saltos (Crosses › Breath Distance e Breath Period), para a opção
selecionada não parecer parada (#354). O movimento repete-se enquanto o menu espera; o critério 2.2.2
das WCAG 2.2 pede uma forma de parar um movimento automático que dure mais de 5 s, e aqui é o Reduce
motion, que deixa as cruzes paradas. Com o rato, as cruzes só aparecem na opção que está debaixo do
ponteiro e desaparecem quando ele sai, sem mudar a seleção; uma seta, uma tecla ou o comando
trazem-nas de volta à opção selecionada (`test_menu_crosses.gd`).

Quando a seleção muda, as cruzes deslizam para a nova opção em 0,15 s, numa curva que abranda no
fim (Crosses › Glide Time e Glide Easing). A 60 fps, o maior passo num frame é 21 % do caminho;
antes da #395, as cruzes saltavam todo o caminho num só frame. Nas perguntas, as respostas estão
lado a lado na mesma linha, e um deslize faria as cruzes passar por cima do texto da outra
resposta. Por isso, quando a nova opção está na mesma linha, as cruzes antigas desvanecem-se no
sítio e as novas aparecem na resposta selecionada, no mesmo tempo (Crosses › Fade Time, 0,15 s).
Se a seleção volta à resposta de onde as cruzes antigas ainda se estão a apagar, as novas começam na
opacidade delas, para a cruz não piscar (`test_menu_crosses.gd`).
As cruzes que voltam depois de escondidas, porque o rato saiu ou porque uma pergunta abriu,
aparecem com a opacidade a subir de 0 a 1 nesse tempo. Na pergunta, que é uma janela transparente,
a cruz chega ao ecrã a meio do aparecimento cerca de 10 % mais fraca do que a opacidade pedida e
acaba no mesmo frame, por isso não se compensa. Com o Reduce motion, as cruzes saltam como antes,
e só o aparecimento continua gradual, porque um desvanecimento não desloca nada no ecrã. Medido
com `tests/measures/measure_menu_frames.gd` (janela de 1600 × 900, sem vsync, três rondas de 300
frames), o tempo por frame do menu e da pergunta ficou entre 1,1 e 1,5 ms, antes e depois da
mudança.

As opções e os controlos abrem na mesma coluna, com o mesmo estilo. As opções abrem num ecrã com quatro separadores em linha
(Audio, Display, Controls e Accessibility), com o primeiro já escolhido, para o jogador nunca ver
todas as opções de uma vez. Até à #355 havia um quinto, Effects: o Screen shake, os Flashes, o
Reduce motion, o Background motion e as Cinematic bars passaram para o Accessibility, porque servem
quem é sensível ao movimento e à luz, e o Motion blur e o Fewer particles para o Display, porque
mudam o que o ecrã desenha. As setas ou o D-pad percorrem os separadores, que dão a volta do último
ao primeiro, e a página muda de imediato; a seta para baixo, ou o Enter, entra na página. De
qualquer ponto do ecrã, o Q e o E, ou o LB e o RB, mudam de separador e põem a seleção nele. O
separador escolhido distingue-se só pelo texto, branco entre separadores cinzentos, com um
contraste de 3,6:1 entre os dois, calculado com a luminância relativa das WCAG a partir das cores do
`themes/ui_theme.tres` (`test_options.gd`). O rato por cima de outro separador clareia-o para um
cinzento intermédio, a 1,9:1 do branco, para não parecer escolhido. A área das páginas tem a largura
da mais larga e a altura da mais alta, para o ecrã e o Back não saltarem ao trocar de separador. A seleção é marcada por uma faixa atrás da
linha, do separador ou do botão, que desaparece da seleção antiga e aparece na nova, sem deslizar.
Até 5 de dezembro de 2026, havia também duas cruzes iguais às do menu principal, uma de cada lado
da linha. Saíram na triagem do playtest de 3 de dezembro (#354): as cruzes ficam nos menus de ações
(principal, pausa, saves e perguntas) e a faixa nas listas de valores. Ficaram desligadas, e não
apagadas, na propriedade `crosses_shown` do `OptionsMenu`, e os testes verificam-nas ligadas e
ausentes por defeito. Ligadas, num separador, as cruzes ficam de cada lado da linha de separadores,
porque o separador com o foco é sempre o escolhido, o branco; no Reset e no Back, ficam de cada lado
da tecla e da palavra, para nenhuma cruz tapar a tecla. A faixa é uma sombra parada do fumo do menu, quase preta, com as margens recortadas
pelo mesmo ruído do `menu_smoke.gdshader` e as pontas a esbater
(`scenes/others/shaders/menu_row_shadow.gdshader`). As cruzes têm 24 px de altura, três quartos do
texto das linhas, a proporção do menu principal, e ficam a 8 px da linha. Até 1 de dezembro de 2026,
a marca era uma linha de 2 px ao fundo da faixa, na cor de osso do texto, e o separador escolhido
tinha um sublinhado branco, que engrossava com o foco. As duas linhas brancas pesavam demasiado no
ecrã e saíram, mas ficaram desligadas, e não apagadas, nas propriedades `band_line_shown` e
`tab_underline_shown` do `OptionsMenu`; os testes continuam a verificá-las ligadas. Os números que
se seguem valem para as cruzes ligadas; desligadas, a faixa é o único indicador da seleção, e o
contraste dela ainda não foi medido. O contraste das cruzes mediu-se com o `tests/measures/measure_options_highlight.gd` em janelas de 1600 × 900 e de
1280 × 720, em seis corridas, contra a zona do fundo de cada cruz com menos contraste, como o W3C
indica para fundos com várias cores
([Understanding SC 1.4.11](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html)).
Pela cor da própria cruz, a que o critério 1.4.11 das WCAG 2.2 (nível AA) mede, o pior caso de
cada corrida ficou entre 7,69:1 e 8,90:1 em 1600 × 900 e entre 8,28:1 e 9,93:1 em 1280 × 720,
quase sempre no Reset, acima dos 3:1 pedidos aos indicadores de foco. O traço, tal como sai
desenhado, fica mais fraco: entre 2,98:1 e 3,34:1 em 1600 × 900 e entre 3,03:1 e 3,58:1 em
1280 × 720, por isso nem sempre chega aos 3:1. As cruzes têm 24 px de altura no ecrã de
1920 × 1080, 20 px na janela de 1600 × 900 e 16 px na de 1280 × 720, e a filigrana tem traços
com menos de um píxel de largura, que se misturam com o fundo: a mediana é de 0,64 px a 24 px,
0,54 px a 20 px e 0,43 px a 16 px. Esta mediana conta, em todas as linhas e colunas da imagem da
cruz, as sequências seguidas de píxeis não transparentes, com a borda suave incluída (6 píxeis
numa imagem de 224 de altura), e é por isso a largura máxima do traço. Cruzes maiores ajudariam
pouco: a 32 px, a mediana continua abaixo de um píxel (0,86 px), e só chegaria a 1 px com cruzes
de cerca de 37 px, mais altas do que o texto das linhas. O W3C aconselha, sem o exigir, a evitar
linhas tão finas ou a usar cores com contraste acima do mínimo; o ecrã segue a segunda via, com
a cor da cruz a 7,69:1 ou mais. A imagem da cruz (383 × 224 px) usa mipmaps desde 1 de dezembro
de 2026: sem eles, reduzida a 24 px, o traço saía partido em pontos soltos. A cruz é de uma
só cor, por isso todos os píxeis da imagem são brancos e a forma está só no alfa. Cada
nível dos mipmaps é a média dos píxeis do anterior, e os píxeis transparentes, que vinham
pretos, acinzentavam o traço. A opção Fix Alpha Border do import, já ligada, não bastava:
com ela, o teste encontrava píxeis cinzentos a partir do nível 3 (o nível 0 é a imagem). O
alfa pré-multiplicado também resolvia, mas obrigava a mudar o import e o material de cada
cruz. O `test_options.gd` verifica que nenhum píxel de nenhum nível, visível ou transparente,
deixa de ser branco, e que todas as cruzes do ecrã, as das opções e as do menu principal,
leem a imagem com mipmaps. Os valores variam porque o fumo e os raios de luz do fundo se movem. O
critério 2.4.13 (nível AAA), que pede também uma área mínima à volta do elemento, não foi o
objetivo. Neste ecrã, as cruzes do menu principal não aparecem; as do próprio ecrã, quando
ligadas, ficam presas à faixa, também nas linhas de três colunas. O rato por cima de um separador não o escolhe,
para não trocar de página a caminho de uma opção. Um clique escolhe-o e deixa a seleção no
separador, como as setas; o Enter ou o A entram depois na página.
Com o rato, a faixa marca a linha que está debaixo do ponteiro, em qualquer ponto dela (o título, o
controlo ou o valor), na largura da faixa e até 10 px acima e abaixo da linha, metade do maior
intervalo entre linhas de uma página (20 px, no separador Controls), para a faixa não desaparecer
entre duas linhas; os separadores, o Reset e o Back, lado a lado, contam só com a sua largura, e as
células do Controls também, com o nome da ação a contar como a primeira célula. Cada célula tem
ainda uma moldura (`OptionsBinding` no tema), mais grossa na selecionada e na apontada, para se
distinguir das três vizinhas da mesma linha. Essa
linha recebe o foco sem o mostrar (`grab_focus(true)`, que a referência da classe `Control` do
Godot traz desde a versão 4.6), e as teclas continuam a partir dela. O rato só tira a faixa às
teclas depois de andar 8 px, para um toque na mesa não mudar a seleção de quem joga com o comando;
um clique tira-a logo. Com o ponteiro fora das linhas, num separador que não é o escolhido, ou fora
da janela, a faixa e a explicação desaparecem e nenhuma linha fica com o foco. Até 5 de dezembro de
2026, o foco ficava na última linha apontada e só a cor do texto o mostrava, quase igual à das
outras linhas, pelo que havia uma seleção que o jogador não via (#354). A primeira seta, Enter, A
ou direção do D-pad que vier depois devolve a faixa e o foco à linha onde estavam, para nenhuma
tecla mudar uma opção que o jogador não vê; a seguinte já atua.
Um botão do rato premido segura a faixa, para um slider arrastado para fora da sua linha não a
perder. Um clique no nome ou na palavra de um interruptor (‹ On ›) muda-o, como um clique no próprio
interruptor e com o mesmo som; um clique que começa no nome e acaba fora dele, ou que cai entre
duas linhas, não muda nada (`test_options.gd`).
Antes, só os botões recebiam o foco com o rato, e os sliders não; e cada slider tinha 16 px de
altura numa linha de 36 px, pelo que mais de metade da linha não apanhava o clique. Agora o slider
tem a altura da linha (`test_options.gd`), e o Godot continua a desenhá-lo ao meio, como mostram as
capturas da medida.
Os sliders andam de 1 em 1 %, de 0 a 100; o Text size mantém os seus três tamanhos. Um toque na seta
ou no D-pad anda 1. Mantida, a seta repete ao fim de 0,35 s, começa a 10 passos por segundo e
acelera, cerca de 33 passos/s², até perto de 81 passos por segundo, para atravessar o slider inteiro
em 2,5 s (OptionsMenu › Slider Hold: Hold Delay, Hold Start Rate e Hold Sweep Time). Os três valores
leem-se a cada toque, por isso afinam-se ao vivo no separador Remote. Se não deixarem acelerar (um
Hold Sweep Time mais curto do que o Hold Delay, ou um ritmo inicial que já atravessa o slider nesse
tempo), o jogo avisa na consola e repete sempre ao ritmo inicial. A repetição é do jogo, e não do
sistema operativo, que só repete o teclado e a um ritmo que muda de PC para PC: o teclado e o
comando repetem igual, os passos não dependem da frequência de imagem e as repetições do sistema
ignoram-se. A conta vive na classe pura `hold_repeat.gd`. Cada passo dá o tique do slider, que sobe
de tom com o valor, com pelo menos 35 ms entre dois tiques (MenuFeedback › Move Gap Ms), para a
repetição rápida soar a uma catraca e não a um zumbido (`test_menu_feedback.gd`). Com uma pergunta
aberta por cima, a repetição para. Antes, os passos eram de 5 % nos volumes e de 10 % nos outros
sliders (`test_slider_hold.gd`).
Dentro de cada aba, as opções agrupam-se em secções, cada uma com um cabeçalho em maiúsculas, mais
pequeno e na cor da linha de descrição (tema › OptionsSection, 29 px, o tamanho das outras linhas das opções). AUDIO tem VOLUME e SOUND; DISPLAY tem WINDOW (modo, tamanho e
Pause when unfocused), FRAMES (V-Sync e limite) e PICTURE (Brightness e Fewer particles, com o
Motion blur escondido entre os dois); CONTROLS tem PLAYING, VIBRATION e KEYS; ACCESSIBILITY tem MOTION, SCREEN e HELP. Os
cabeçalhos são linhas da própria grelha, sem foco nem rato, para as colunas continuarem alinhadas e
as setas passarem por cima deles; a ordem de cada grelha está numa lista só, no `options_menu.gd`
(`_arrange`). Medido a 1080 px, o ecrã das opções passou de 951 px para 1045 px, e tem 1019 px desde a troca de letra da #390. Para caber, o KEYS
ocupa a linha da lista dos perfis, no lugar da palavra Profile: com uma linha própria, o ecrã
chegava aos 1101 px (`test_options_sections.gd`). Os títulos das linhas, incluindo os nomes das ações
na tabela das teclas e a linha Gamepad buttons, recuam 32 px em relação ao cabeçalho da sua secção
(tema › OptionsRowTitle, com 32 px de margem à esquerda), para a hierarquia se ler sem depender só da
cor (#395). Como a coluna dos títulos tem a largura do título mais largo de todas as abas, o recuo
alargou o ecrã das opções de 1052 px para 1084 px, medidos a 1920 × 1080; a coluna central do menu,
de 960 px, já era ultrapassada antes da mudança, pela tabela das teclas. Com a Cinzel, mais larga, o
ecrã tem 1156 px. Mesmo assim, a faixa da
opção selecionada começa em x = 664 px e a arte da personagem acaba em x = 639 px
(`test_options_indent.gd`, que mede também o recuo nas quatro abas). Por
baixo das páginas, uma linha explica a opção selecionada. O Reset, o Apply e o Back ficam numa
barra à parte, em baixo e em letra mais pequena, o Reset à esquerda e o Apply e o Back à direita,
cada um com a sua tecla à frente, a do aparelho usado por último (R, F e Escape no teclado; Y, X e B
no comando; `test_options.gd`, `test_options_back_key.gd`, `test_options_apply.gd`). O Escape é uma
tecla reservada, que o ecrã dos controlos não oferece, e por isso a tecla mostra-o pelo nome dele.
O Esc ou o B saem das opções a partir de qualquer separador; com alterações por aplicar, perguntam
antes (ver Aplicar).

Reposição. O Reset da barra diz qual é o separador aberto (RESET AUDIO, RESET DISPLAY…); o R ou o
Y fazem o mesmo a partir de qualquer ponto do ecrã. Antes de repor, pergunta (`MenuDialog`), com
CANCEL selecionado e sem limite de tempo, para que um toque a mais não apague escolhas, e oferece
duas respostas, por esta ordem a partir do CANCEL: a do separador (RESET AUDIO) e o RESET ALL, que
repõe todos os separadores, incluindo o perfil de controlos, a família de botões do comando e as
teclas do perfil Custom. Quanto mais longe do CANCEL, mais a resposta repõe. O CANCEL fica do lado
que cada sistema lhe dá (à direita no Windows). O Esc e o B cancelam. A pergunta tem pelo menos
1360 px de largura, para que as cruzes ao lado da resposta selecionada não tapem a do lado, mesmo
com o nome de separador mais longo. Quando a reposição muda o modo ou o tamanho da janela, segue-se
a pergunta sobre manter o ecrã, com os mesmos 10 s da escolha na lista, porque o modo predefinido
pode não se ver no monitor do jogador. Respondidas as perguntas, a seleção volta para onde estava.
Cada separador repõe as linhas que mostra: as da sua secção do ficheiro e, no Display e no
Accessibility, as da secção `effects` que passaram para eles (`test_options.gd`, `test_settings.gd`).
A reposição vê-se logo e, como qualquer outra mudança, só se grava com o Apply.

Aplicar (#380, ADR 0086). Até aqui, como decidido no ADR 0015, cada opção gravava-se no momento em
que mudava. Agora, todas as mudanças feitas no ecrã das opções se veem e ouvem logo, mas só se gravam
no `settings.cfg` com o Apply: o jogador experimenta à vontade e decide no fim, e um volume ou um
brilho experimentados não ficam gravados por engano. Ao abrir o ecrã, o `Settings` guarda uma cópia
das escolhas gravadas (`open_draft`), e as mudanças, incluindo o Reset, o Keep do modo de ecrã e o
remapeamento das teclas, ficam num rascunho, um só para o ecrã inteiro. O APPLY da barra (F no
teclado, X ou Square no comando, ação `menu_apply`) só aparece quando o rascunho difere das escolhas
gravadas; sem alterações, o lugar fica reservado, invisível e sem foco, para a barra não se mexer.
Uma mudança desfeita à mão, como um volume que volta ao valor de antes, não conta como alteração.
Sair com alterações por aplicar, pelo Back, pelo Esc, pelo B ou pelo Start na pausa, pergunta
primeiro: APPLY, já selecionado, grava e sai; DISCARD repõe as escolhas gravadas, que se veem e
ouvem logo, e sai; o Esc e o B fecham a pergunta e ficam nas opções. Quando a pergunta veio do
Start na pausa, o jogo retoma depois da resposta, porque era isso que o Start pedia. Sem alterações,
o Back, o Esc e o B saem logo, e o Start na pausa retoma o jogo, como antes. Nas opções do menu
principal, onde não há jogo para retomar, o Start não faz nada, haja ou não alterações. O APPLY e o
RESET ALL soam como uma escolha, e o DISCARD como um regresso, para que as duas respostas da
pergunta se distingam de ouvido. Se a gravação falhar, o APPLY continua à vista e as alterações
continuam por aplicar. Se o ecrã das opções deixar de se ver
por outro caminho, o rascunho é descartado, para nunca ficar aberto e impedir que o resto do jogo
grave as opções (`test_options_apply.gd`, `test_settings_draft.gd`).

- **Fundo partilhado** (`scenes/screens/menu_backdrop.tscn`): o preto (Background Alpha), os raios
  de luz e a personagem. Os raios são um shader (`scenes/others/shaders/god_rays.gdshader`), somado
  ao que está por trás, que ondula lentamente; a cor, a intensidade, a direção, o alcance e o brilho
  junto à origem afinam-se no material do nó Rays.
- **Personagem:** pintada por Francisco Silva, do grupo, já com a luz e as sombras
  (`assets/sprites/menu/menu_character.png`). O
  `scenes/screens/builders/build_menu_art.gd` traz a personagem e a cruz para o projeto, recortadas,
  cada uma em separado ou as duas; a cruz sai com todos os píxeis brancos (ver acima).
  Com a opção Background motion ligada, como vem predefinida, o ecrã nunca está parado: a personagem respira (cresce 0,6 % a partir dos pés, a cada 4,2 s) e
  afunda até 8 px a cada 6,5 s; os dois períodos não são múltiplos um do outro, para o olho não
  apanhar a repetição. Um fogo por baixo, à esquerda, ilumina-a de baixo e solta fumo em três camadas
  e brasas em quatro (`scenes/screens/menu_embers.gd`: faíscas, cinza e discos desfocados junto à
  lente). Uma só chama comanda a luz, o brilho, o fumo e as brasas, com uma oscilação lenta, de até
  30 % da luz do fogo, e uma rápida, de 3 %. Com as opções
  abertas, a personagem recua para a esquerda e escurece, os raios de luz baixam para 30 % da força e
  do brilho (ver "Ecrã dos créditos e licenças"), e cada camada do fogo recua com a sua
  profundidade (as de trás menos, as da frente mais), o que dá relevo à cena. Tudo se afina no
  Inspector do nó MenuBackdrop (grupos Idle, Fire, Recede, Depth e Rays) e de cada camada de brasas.
  Medido a 18/11 no PC de Joaquim Martins: as brasas custam 0,34 ms de CPU por frame e o fundo inteiro 0,73 a
  0,78 ms de GPU. Medido a 19/11 em 10 s de menu gravado, com as regras de flashes das WCAG 2.2
  (`tools/accessibility/wcag_flashes.py`, que diz também como gravar os frames):
  cada brasa pode piscar num píxel, mas só 0,05 % do ecrã passa de 3 flashes por segundo (cerca de
  1100 px a 1920 × 1080). O limite são 21 824 px, 25 % de um campo de visão de 10° num ecrã de
  1024 × 768 ([técnica G176 da W3C](https://www.w3.org/WAI/WCAG22/Techniques/general/G176)). Não há
  flashes vermelhos, porque nenhum píxel chega a vermelho saturado.
- **Sons e vibração** (`scenes/screens/menu_feedback.gd`, um nó por menu): um clique ao mudar de
  opção, um golpe ao escolher e um som surdo ao voltar. A regra é a mesma em todos os menus e nas
  perguntas (#354): mudar de opção só soa, e o que se carrega soa e dá um impulso no comando em uso.
  No playtest de 3/12, uns menus reagiam de uma forma e outros de outra, e a vibração passou a
  ficar só para o que se confirma. Um interruptor e uma lista fazem um clique próprio; carregar num
  interruptor dá o impulso mais leve, que nunca corta o de uma escolha, e mover uma barra só soa
  (`test_menu_response.gd`); dentro de uma lista, mudar de item faz o clique,
  escolher faz o golpe e fechar sem escolher faz o som de voltar. Uma tecla aceite ao remapear faz o
  golpe, e o Esc que cancela a espera faz o som de voltar. Uma tecla ou o comando recusados fazem o
  som de recusa: dois golpes surdos, o segundo mais grave, 230 ms ao todo. Distingue-se do som
  de voltar pelo número de golpes e não só pela altura, porque cada som se ouve sozinho, sem o outro
  ao lado para comparar, e porque um tom ainda mais grave sairia da gama que as colunas de um
  portátil conseguem tocar. Num diálogo, como a pergunta antes de um
  jogo novo por cima de uma gravação, mudar de resposta faz o clique, como nos menus, e cada resposta
  faz só o seu som: o No dá apenas o som de voltar. A pergunta recebe as teclas na sua própria janela,
  antes do menu, e por isso o `MenuFeedback` ouve também essa janela; antes, mudar de resposta não
  soava. O Quit
  escurece o ecrã durante um tempo próprio (Main › Quit Fade Time, 0,25 s) e só depois fecha o jogo,
  para o golpe se ouvir e a janela fechar a partir do preto e não do menu aceso; os números da
  partida gravam-se antes do fade. Esse tempo é separado do das fases (Main › Fade Time), para um
  fade de fase mais lento ou mais rápido não mudar o Quit, e não desce abaixo de 0,15 s, porque a
  variante mais longa do golpe dura 140 ms e o fecho não a pode cortar (o `test_main_flow.gd`
  verifica-o). O clique e o golpe sorteiam entre variantes sem repetir a anterior
  (`AudioStreamRandomizer`), para uma série de cliques não soar a máquina. A seleção que o próprio
  jogo muda (um ecrã a abrir) não faz som: só conta a que vem até 150 ms depois de uma tecla do
  jogador. Dois cliques ficam a pelo menos 35 ms um do outro, para uma lista percorrida depressa não
  virar um zumbido. A mistura está nos ficheiros: o
  `tools/audio/make_menu_sounds.py` corta, filtra e põe cada som à intensidade do seu evento (o
  máximo de 50 ms de RMS: mudar −27 dBFS, escolher −18, voltar −22, recusa −23, barra −29,
  interruptor −25, que fica em −27,5 porque o pico não passa de −1 dBFS), e todos os volumes da cena
  ficam a 0 dB. Assim o
  clique fica 9 dB abaixo do golpe. O script reproduz os ficheiros do repositório byte a byte. Se
  faltar um som na cena, o jogo usa um feito em código (`menu_sound_synth.gd`), com a sua própria
  mistura: o clique 11 dB abaixo do golpe.
- **Respostas das falas** (#284, `test_wheel_feedback.gd`): a roda das respostas do balão soa e vibra
  como os menus, com um `MenuFeedback` próprio (`AnswerFeedback`). Apontar outra resposta faz só o clique,
  como mudar de opção num menu (#354), confirmar faz o golpe e o pulso de escolher, e voltar o stick ao centro não soa.
  A roda não usa foco nem botões, por isso avisa o balão com o sinal `pointed`, e o balão chama o
  `play_move()` e o `play_confirm()` do `MenuFeedback`, que neste caso não ouve nada sozinho (Only
  Asked). A roda tem histerese: a resposta apontada só se larga quando o stick recua mais 0,12 do seu
  curso (Aim Release Margin) para lá da zona morta ou da linha entre duas respostas. Sem ela, um
  stick parado numa linha trocava de resposta a cada frame, e o destaque, o clique e o pulso com ele
  (no teste, 10 vezes em 20 oscilações na beira da zona morta; com ela, uma). Os pulsos estão
  gravados na cena, como os dos menus, e chegam ao jogo exportado.
- **Respostas com o rato** (playtest de 5/12, `test_dialogue_wheel_mouse.gd`): o rato por cima de
  uma resposta aponta-a, com o mesmo clique, e o botão esquerdo escolhe-a, com o mesmo golpe e pulso
  do teclado. A área de cada resposta é a plataforma somada ao texto. Um clique fora das respostas
  não faz nada, nem um clique nos primeiros 0,3 s depois de a roda aparecer, voltar a aparecer ou de
  a janela recuperar o foco (DialogueWheel › Click Guard Time), para o clique que passou a fala
  anterior, ou que devolveu o foco à janela, não escolher uma resposta, que não se desfaz. Um rato parado não disputa com o
  teclado nem com o comando: quando as teclas ou o stick apontam, o rato só volta a contar depois de
  se mexer.
- **Ecrã do nome** (`test_name_entry.gd`): também com um `MenuFeedback` que só toca o que lhe pedem,
  que ganhou o `play_switch()`, o `play_back()` e o `play_refuse()`. O que soa em cada tecla está na
  secção «Abertura do nível 1 e ecrã do nome».
- **Legibilidade das respostas** (`test_wheel_legibility.gd`): num playtest, os jogadores disseram
  que as respostas se liam mal, sobretudo a apontada. Medido numa captura a 1920 × 1080: as respostas
  tinham 24 px no ecrã (17,6 px quando o texto encolhia), em letra serifada, e a apontada invertia
  as cores, texto preto com contorno branco, o que fechava o interior das letras e baixava o
  contraste contra o nível para 3,0 a 3,3:1. As diretrizes de acessibilidade da Xbox (XAG 101) pedem
  26 px de corpo a 1080p numa consola e 18 px num PC; as Game Accessibility Guidelines pedem 4,5:1.
  As respostas passaram à Atkinson Hyperlegible Next, com 32 px no ecrã (28,8 px quando encolhem, desde a #341),
  num só tamanho por roda, o maior a que todas cabem em duas linhas, e o texto fica sempre branco
  com contorno preto, com 5,0 a 5,9:1 no pior fundo medido. Cada texto fica centrado por cima da
  sua plataforma, nas duas filas, como na arte original, e, em repouso, nenhum toca noutra
  plataforma, numa ligação ou noutro texto (`test_wheel_layout.gd`). Para isso, as plataformas de
  cima afastaram-se 78 px e as de baixo 26 px, e a fila de baixo desceu 104 px (no palco); as
  ligações não mudaram e já não chegam às plataformas. A
  primeira versão empurrava o texto para fora das plataformas, até 81 px no ecrã, e as respostas
  deixavam de se ler como da sua plataforma. A apontada distingue-se pela plataforma e pela ligação
  invertidas, por uma sombra escura atrás do texto e por crescer 10 % em 0,08 s, à volta do centro.
  A sombra é uma névoa escura, como fumo: sobre a placa (as linhas de texto com 18 × 6 px de folga) é
  preta a 70 % no mínimo, e mais escura onde a névoa é densa; para fora espalha-se em grumos até 56 px,
  com o contorno a inchar e a ondular, e desfaz-se suavemente, sem borda. O ruído soma três camadas
  rodadas umas em relação às outras: com uma só, as manchas alinhavam-se numa grelha e liam-se como
  formas geométricas. Os grumos têm cerca de 70 px de largura, são mais altos do que largos e sobem
  para a esquerda, a cerca de 51° da horizontal e a 11,2 px/s com o Drift a 8 (calculado a partir do
  shader, não medido), e cada resposta lê o ruído noutro sítio, para não serem iguais. Os cantos da
  parte escura arredondam no máximo 38,7 px, o raio cuja curva passa pelos cantos das linhas de texto
  (18 + 6 + √(2 × 18 × 6)); com o raio pedido, 64 px, sem este limite, os cantos do texto ficavam até
  6,2 px fora da parte escura. A névoa só se move enquanto está à mostra (a 100 %, enquanto há uma
  resposta apontada) e pára com a pausa, porque avança com o
  tempo de jogo da roda e não com o relógio do shader, que continuava a correr na pausa. Desenha-a um
  shader (`scenes/others/shaders/soft_shadow.gdshader`) num retângulo 56 px maior do que a placa de
  cada lado. No playtest de 1/12, a caixa de borda dura lia-se como um botão, e a primeira sombra
  esbatida, uniforme, ainda se lia como um retângulo. Numa captura do plano perto da Asmodeu, a
  1280 × 720, o brilho sob a placa fica entre 0,07 e 0,13, e para fora sobe até ao do fundo, 0,44,
  entre 26 e 32 px da borda da placa na janela, conforme a altura e o momento. Nos quatro cantos do
  texto, o píxel mais escuro à volta de cada canto perde 75 % a 85 % do brilho do fundo; é uma leitura
  por cima, e o que garante os 70 % é o teste geométrico do `test_wheel_legibility.gd`. Com o texto
  a 100 %, a névoa não escurece nenhum píxel das figuras (`tests/measures/shoot_mist_over_figures.gd`,
  cada resposta apontada à vez). Nos planos normais, com a Asmodeu, a figura mais alta, e as quatro respostas mais
  compridas do nível 1, a névoa da fila de baixo chega no máximo a 5,4 px da cabeça dela. No plano
  perto do primeiro encontro, a cabeça dela sobe à altura da fila de baixo, mas fica 207 px à direita
  da névoa da terceira resposta, e a cabeça da personagem fica 20 px abaixo dessa névoa. A mesma
  leitura sobre a placa dá 0,86 a 0,88, pouco acima do máximo do shader (0,85) por causa do
  arredondamento a 8 bits dos píxeis escuros, o que mostra que a medida encontra a névoa onde ela
  existe. A névoa pára com o Drift a 0 e também com as opções do jogador Reduce motion ligada ou
  Background motion desligada, que lhe param o relógio: fica como está, com o mesmo escuro sob o
  texto (ver «Efeitos e áudio»). O relógio é um só para as quatro respostas; uma resposta apontada
  de novo com a opção ligada recebe logo a fase do relógio, por isso, quando a opção se desliga,
  avança um frame e não salta (antes, saltava 0,5 s no teste). O pulso da cruz do HUD fica fora
  destas opções, porque só responde ao toque e é a pista visual da recusa para quem não ouve
  o som. Ficaram de lado: só aumentar a letra, que mantinha o contraste baixo da apontada;
  placas de fundo em todas as respostas, que tapavam o nível durante a conversa (com o texto acima
  de 100 % a névoa passa a todas, ver «Tamanho do texto e brilho»); e esticar as
  ligações de cima até às plataformas afastadas, que punha a ponta da ligação em cima do texto. As
  respostas mais compridas do nível 1 cabem em duas linhas. Apontada, a placa pode tapar a ponta
  da ligação da sua resposta, nunca a de outra, e as linhas de texto não tocam em nenhuma ligação
  (medido nas 56 respostas dos três níveis; 63 das 112 apontadas da fila de cima tapam a ponta da
  sua). A ligação aponta para essa resposta e acende-se com ela, por isso a ponta debaixo da placa
  lê-se como a mesma peça. Esta medida é da placa, a parte escura por inteiro; a névoa que passa
  dela ainda não foi medida contra as ligações das outras respostas. Encurtar a margem dos lados da placa não chegava: mesmo sem ela, os 6 px
  de cima e de baixo tocavam na ligação em duas. O fundo da roda é o de antes da fila descer (y 871
  no palco), e a apontada só passa dele 2,6 px no ecrã, o crescer da plataforma, o que dá o zoom da
  conversa em cena (secção Câmara, Conversas em cena).
- **Roda de três respostas** (`test_wheel_of_three.gd`): com três respostas, a terceira é a única da
  fila de baixo. No playtest de 1/12, pediu-se a terceira ao meio, e não no lugar da esquerda, que
  é o seu com quatro respostas. Fica agora ao meio da fila de baixo, centrada debaixo da sua
  ligação, uma haste a direito que desce do ornamento da caixa; com quatro respostas, volta ao seu
  lugar. O stick para baixo, sozinho ou com um dos lados, aponta-a, e passar entre essas três
  direções não a larga; para a esquerda ou para a direita sozinhos apontam a fila de cima, e para
  cima sozinho não aponta nada. A arte do grupo não tem uma ligação ao meio: a haste é recortada da
  ligação da terceira (`option_link_3.png`) e virada na vertical (`Link3Alone`, no balão). O recorte
  é mais curto do que a distância até à fila de baixo. Esticado por inteiro, afinava a ponta numa
  agulha. Por isso, a haste é um `NinePatchRect`: só o troço reto estica, e a ponta mantém a forma e
  a escala do desenho, como as outras ligações. Medido: a ponta tem 18 px na roda, o comprimento do
  desenho à escala da roda (antes, 44 px); a terceira fica a 0,0 px do centro da ligação e a 1,0 px
  do meio entre as duas de cima, e cada linha desenhada da haste fica, no máximo, a 0,5 px do
  centro da resposta. Uma ligação desenhada para o meio, pelo grupo, substituirá o recorte.
- **Cruzes** (`scenes/screens/menu_crosses.gd`): seguem o foco, de teclado, comando ou rato, e
  deslizam para a opção selecionada, ou trocam-se por desvanecimento entre respostas da mesma
  linha (ver «Aspeto dos menus»); o rato por cima de um botão dá-lhe o foco, salvo no ecrã das
  opções, que escolhe sozinho a linha debaixo do ponteiro (grupo `menu_no_hover_focus`). Ficam só
  nos botões: um slider mostra a sua própria seleção.
- **Letra:** desde a #390, cada função tem a sua letra, e todas vão dentro do jogo, com licença aberta
  (SIL OFL 1.1). Até aí, o jogo pedia a Times New Roman ao sistema, porque a licença dela não permite
  incluí-la, e o aspeto dependia do computador.
  - Cinzel, com peso 500, nos menus, no ecrã do nome, nos avisos e nas legendas do nível. Tem dois
    cortes. O `themes/menu_font.tres` é a letra ao natural, para o texto grande (por omissão do
    `ui_theme.tres`). O `themes/main_font.tres` tem os desenhos 8,5 % maiores no mesmo espaço, para o
    texto pequeno (linhas das opções, teclas e avisos), e é a fonte por omissão do projeto
    (`gui/theme/custom_font`).
  - IM FELL English nas falas do balão e no nome de quem fala, com o itálico próprio
    (`themes/dialogue_font.tres` e `dialogue_italic_font.tres`).
  - Cinzel Decorative no título do menu principal (`themes/title_font.tres`), «O Deus!», em maiúsculas
    e em creme. O texto é o nome do projeto (`config/name`), que é também o da janela; a pasta dos
    saves tem nome próprio e continua a ser `P2D`.
  - Atkinson Hyperlegible Next nas respostas das falas (Answer Font, no nó `Wheel` do balão); as
    respostas de intenção usam a mesma letra, inclinada (Intent Font).
  - Tinos de reserva em todas as outras, para os caracteres que lhes faltem.

  Os dois cortes existem por causa da largura. A Cinzel é bem mais larga do que a Times: a 32 px,
  «Reset controls» mede 267 px, contra 182 px. Pela medida do
  `test_text_floor.gd`, a tinta ocupa 84 % do tamanho de letra, contra 91 %. Para chegar aos 26 px
  dessa medida (o que ela vale na Cinzel está em "Tamanho do texto e brilho"), a letra ao natural pediria
  31 px. Com o corte compacto bastam 29 px, e as opções continuam a caber no ecrã. Aplicado a tudo,
  esse corte apertava as palavras grandes do menu. A Cinzel é também mais alta por linha; os dois
  cortes tiram 4 px em cima e 4 px em baixo, e a linha fica com os 36 px que tinha (a 32 px).
- **Tamanhos:** a primeira opção visível é sempre a maior (110 px, a variação MenuFirstOption do
  tema): Continue quando há gravação por acabar, New Game quando não há, Resume na pausa. As outras têm 64 px
  (MenuOption), e o título tem 170 px (MenuTitle): a 120 px, era mais estreito do que a primeira opção
  e lia-se como mais uma. Com as seis opções à vista, o menu ocupa 886 das 1080 linhas
  (`test_menu_title.gd`). Os tamanhos vêm todos do tema, nunca de um nó, e os testes dos menus
  confirmam-no.

#### Ecrã dos créditos e licenças

O menu principal tem a opção CREDITS, entre SETTINGS e QUIT. O ecrã tem três separadores: TEAM, a
equipa; THIRD PARTY, as obras de terceiros por secção (código, fontes, arte e sons), cada uma com
autor, licença e fonte (dados em `scenes/screens/credits/credits.tres`); e LICENSES, a licença do
Godot, os componentes do motor e as suas licenças, e os textos completos das licenças das fontes e
do plugin de diálogo. As setas para os lados, Q e E, LB e RB, ou um clique no separador, mudam de
separador, com o som de mudança das opções. Cada toque ou empurrão do stick muda um só separador:
manter a tecla, ou o stick inclinado, não continua a mudar. Esc ou B voltam ao menu com um só toque, em qualquer
separador. Como nas opções, a personagem recua enquanto o ecrã está aberto.

- **Deslocação só à mão.** O texto nunca se desloca sozinho: é quem lê que controla o ritmo
  (WCAG 2.2, critério 2.2.2, «Pause, Stop, Hide»:
  https://www.w3.org/WAI/WCAG22/Understanding/pause-stop-hide.html). Com a seta mantida, a
  deslocação começa a 300 px/s e sobe até 5000 px/s em 2 s, devagar no início, para se poder ler, e
  depressa depois, para atravessar as licenças (CreditsScreen › Scroll Start Speed, Scroll Max Speed
  e Scroll Ramp Time). Page Up e Page Down saltam uma página; Home e End vão ao início e ao fim.
  Estes saltos só existem no teclado; no comando, o texto desloca-se com a cruz ou o stick
  esquerdo. Se a barra for movida por outro meio com a seta mantida (um salto, a roda do rato), a
  deslocação continua a partir daí. O ecrã fica com o foco, para as setas nunca o levarem para os
  botões.
- **Aspeto.** O ecrã não tem painel e usa as variações do tema das opções: OptionsLabel nos nomes e
  nos títulos, OptionsDescription no autor, na licença e na fonte, e OptionsSection (29 px) nas
  secções e nos títulos das licenças; o corpo das licenças tem 29 px (LicensesText). O texto das licenças mostra-se tal como
  está escrito, sem formatação, porque a licença Apache contém `[yyyy]`, que um texto formatado leria
  como etiqueta. As ligações ficam escritas por inteiro, porque a licença CC BY do logótipo do Godot
  pede a ligação. O separador escolhido só tem sublinhado quando as opções o mostram (OptionsMenu ›
  Tab Underline Shown, desligado por defeito): o menu principal passa esse valor aos créditos sempre
  que os abre, e o `test_credits_screen.gd` confirma os dois casos.
- **Alinhamento.** Ao abrir, o ecrã toma o tamanho mínimo das opções (CreditsScreen › Align With),
  para o título, os separadores e o BACK ficarem no mesmo sítio nos dois ecrãs. A página dos
  controlos das opções só preenchia as células na primeira abertura e crescia 28 px; agora
  preenche-as ao ser criada. O `test_credits_screen.gd` confirma o alinhamento com os créditos
  abertos antes e depois das opções.
- **Barra de deslocação.** Uma barra fina, cor de creme (variação CreditsScrollBar), a 24 px do
  texto (CreditsPage › scrollbar_h_separation e margem direita da LicensesText). O cursor da barra
  tem um contraste de 10,4:1 a 10,8:1 com o fundo e de, pelo menos, 7,7:1 com a calha (o píxel mais
  escuro do cursor contra o mais claro da calha), acima dos 3:1 que a
  WCAG 2.2 pede aos componentes da interface (critério 1.4.11, «Non-text Contrast»:
  https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html). Medido a 6/12, com o raio já
  recuado, nos píxeis da captura do `shoot_menu_screens.gd`.
- **Contraste do texto.** Sem painel, o texto fica por cima do fundo do menu. O autor, a licença e
  a fonte de cada obra do THIRD PARTY, a cinzento, passavam por baixo do raio de luz do canto
  superior direito: no pior caso, com 1,5:1 e 1,8:1 de contraste, em duas execuções, e, a meio da
  lista, com 12 a 17 % das zonas medidas abaixo dos 4,5:1. O mínimo da WCAG 2.2 para texto é 4,5:1
  (critério 1.4.3, «Contrast (Minimum)»:
  https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html). A causa é o raio: sem ele, o
  pior caso sobe para 7,1:1. Por isso, enquanto um ecrã está aberto por cima do menu, o raio recua
  com a personagem, na mesma transição, e fica com 30 % da sua força e do seu brilho (MenuBackdrop ›
  Receded Rays). Com 40 %, o pior caso ficava em 4,77:1, numa execução, abaixo do objetivo de 5:1,
  que dá margem à respiração do raio; com 30 %, no percentil 90 do fundo, o THIRD PARTY ficou entre
  5,3:1 e 5,7:1 em seis execuções, sem nenhuma zona abaixo de 4,5:1, e o canto continua a ler-se
  como luz, mais fraca. O TEAM fica acima de 20:1. Nas LICENSES, o corpo, cor de creme, fica entre
  7,4:1 e 10,1:1. Os títulos das licenças, no cinzento das secções, medem-se como se ocupassem toda
  a área do texto: no percentil 90, em seis execuções, ficaram entre 3,4:1 e 4,6:1, com até 0,5 % das
  zonas abaixo de 4,5:1 e nenhuma abaixo de 3:1; o pior caso está sempre na faixa de 9 px no fundo
  da página. No percentil 99, que inclui os píxeis mais claros do fundo, o THIRD PARTY fica acima de
  5,1:1 e os títulos entre 3,2:1 e 4,4:1, com três exceções, cada uma numa só execução e sem se
  repetir nas outras cinco na mesma posição: 4,13:1 no THIRD PARTY e 1,90:1 e 2,88:1 nos títulos.
  Por não se repetirem, atribuem-se às brasas que atravessam a zona medida. Os títulos aceitaram-se
  com este contraste: no percentil 90, nenhuma zona fica abaixo de 3:1, o mínimo que a WCAG pede ao
  texto grande, e, num ecrã de 1080 linhas ou mais, os títulos têm pelo menos 29 px, acima dos 24 px
  (18 pontos) a partir dos quais o critério 1.4.3 considera o texto grande. Numa janela de 720
  linhas ficam com 19 px e já não contam como texto grande. O texto está parado, quem lê controla a
  deslocação, a medida conta toda a área do texto, e não só as letras, e o pior caso só aparece
  quando um título atravessa a faixa do fundo. Para o THIRD PARTY,
  ficaram de lado três alternativas ao recuo do raio: uma sombra ou um contorno nas letras, que fecham o interior das letras serifadas; um véu escuro atrás
  do texto, que repunha o painel que o ecrã deixou de ter; e aclarar o cinzento, porque, calculado a
  partir do pior caso, o branco ficaria, no máximo, em 4,2:1. Medido a 6/12 com o
  `measure_credits_contrast.gd`; o `test_menu_backdrop.gd` confirma que, com a personagem recuada, o
  raio fica com essa parte da força e do brilho.
- **Linhas das licenças.** Os ficheiros das licenças trazem quebras de linha fixas, a cerca de 72
  colunas. No ecrã, as linhas de cada parágrafo juntam-se numa só, que o ecrã quebra à sua largura.
  Os itens de lista, as linhas de copyright e as réguas mantêm linha própria.
  Só mudam os espaços: um teste confirma que as palavras dos 27 textos ficam todas, pela mesma
  ordem. As licenças passam de 2864 para 1684 linhas.
- **Quando se monta.** As licenças montam-se na primeira vez que se abrem, e não com o menu, e ficam
  guardadas para as seguintes. A disposição do texto (cerca de 115 300 caracteres) faz-se num thread
  próprio do campo de texto (propriedade `threaded` do `RichTextLabel`). Sem ele, a primeira abertura
  leva 61 a 62 ms, quase toda num só frame, de 58 a 59 ms, e o jogo para três frames; com ele, leva
  64 a 67 ms, sem nenhum frame acima de 14 ms. A montagem do texto leva 7 a 9 ms, e o resto é a
  disposição. Medido a 16/12 com o `measure_credits.gd`, já com as letras da #390: quatro execuções
  com o thread e duas sem ele (`-- --unthreaded`).
- **Exportação.** Os sete textos de licença que não são recursos do Godot entram no pacote pelo
  filtro de inclusão da exportação (`addons/dialogue_manager/LICENSE` e `assets/fonts/*-OFL.txt`).
  Sem ele, ficavam de fora (0 ocorrências no `.pck`); um teste confirma que cada texto de licença
  que os créditos leem está no filtro. Fora do jogo, o zip publicado leva o mesmo
  texto num `LICENSES.txt`, com os mesmos títulos dos separadores TEAM e THIRD PARTY e o autor
  escrito da mesma forma (constantes do `credits_text.gd`, que o ecrã também usa), e com as linhas
  originais das licenças (2957 linhas, feito pelo
  `tests/tools/make_licenses.gd`; ver "Testes e medidas").
- **Listas que o editor apagava.** Cada vez que o editor do Godot 4.7.2 guardava o `credits.tres`,
  desapareciam a lista da equipa e o que cada licença cobre (Covers, nas 15 obras). A causa é a forma
  como o script declara a lista: num script sem `@tool`, uma variável exportada do tipo
  `PackedStringArray` com o valor inicial `[]` perde o que está no ficheiro ao guardar; com
  `PackedStringArray()`, mantém-no. Medido em cópias dos ficheiros, guardadas pelo editor: antes, 15
  listas passavam a 0; agora, ficam as 15. O mesmo acontecia aos pesos dos fogos dos níveis 1 e 2
  (`fire_scatter_rules.gd`). O `test_packed_array_defaults.gd` falha se algum script em `scenes/`
  voltar a declarar uma lista assim. Ficou de lado repor só o ficheiro, como antes, porque se perdia
  outra vez na vez seguinte em que o editor o guardasse.
- **FreeType.** O Godot desenha o texto com o FreeType, cuja licença pede que a documentação de quem
  o distribui reconheça o seu uso e sugere uma frase para isso. A página «Complying with licenses»
  do Godot exigia essa frase até à versão 3.6
  (https://docs.godotengine.org/en/3.6/about/complying_with_licenses.html); a da versão 4.7 já não
  a refere. Os componentes do motor trazem a frase, com os anos lidos do próprio motor
  (`Engine.get_copyright_info`, hoje 1996-2025), para que acompanhe cada versão do Godot; o
  `test_credits.gd` confirma-a. No texto da licença do FreeType, tal como o Godot 4.7.2 o devolve,
  o símbolo © aparece como «Â©»; o ecrã e o `LICENSES.txt` mostram-no sem alterações.

Medido com o `measure_credits.gd` (RTX 5090 Laptop, sincronização vertical desligada): três
execuções antes do ecrã, a 4 de dezembro de 2026, e quatro com o ecrã de separadores, a 6 de
dezembro de 2026. Os tempos por frame são a mediana e o percentil 95:

| Medida | Antes do ecrã | Com o ecrã |
|---|---|---|
| Menu carregado e à vista | 1,47 a 1,50 s | 1,32 a 1,35 s |
| Menu parado, ms por frame | 1,14 a 1,45 / 1,50 a 2,02 | 1,27 a 1,42 / 1,58 a 1,86 |
| THIRD PARTY a deslocar, ms por frame | — | 1,42 a 1,51 / 1,68 a 2,22 |
| Licenças a deslocar, ms por frame | — | 1,71 a 1,91 / 1,95 a 2,36 |
| Primeira abertura das licenças | — | 58 a 62 ms; frame mais longo 10,6 a 11,7 ms |
| Aberturas seguintes | — | 4,1 a 4,6 ms |

As duas colunas foram medidas em dias diferentes, e o menu carregou mais depressa no segundo; o
ecrã não atrasa o carregamento nem os frames parados. Todos os frames ficam abaixo dos 16,6 ms de um
frame a 60 fps.

#### Controlos: perfis e remapeamento

Os controlos seguem o modelo habitual nos jogos de PC: perfis predefinidos, um perfil personalizado
e remapeamento por captura da tecla ou do botão seguinte.

- Nenhum perfil predefinido usa o rato; no Custom, qualquer ação pode receber um botão do rato.
- Os perfis mudam o teclado e o rato das ações de jogo (andar, saltar, crucifixo, interagir, mapa); o
  comando é o mesmo nos perfis predefinidos e, desde a #355 (com a #249), muda-se no Custom. A
  pausa, o overlay de depuração e as ações dos menus ficam como o `project.godot` os define.
- Cada tecla está definida num único sítio. O perfil predefinido é o Input Map do `project.godot`,
  lido nas definições do projeto: uma tecla acrescentada em Project Settings ▸ Input Map passa a
  fazer parte dele. O perfil das setas está definido uma só vez, em `scenes/autoload/input_profiles.gd`, e deixa
  W, E, A, S e D livres para os upgrades. O Custom começa como cópia do predefinido.
- Uma ação acrescentada ao jogo depois de o jogador ter feito o seu Custom, como o mapa, recebe as
  teclas predefinidas que ainda estiverem livres. Quem já tinha o salto no M continua a saltar com
  ele, e a linha do mapa fica por preencher.
- O `Settings` guarda o perfil escolhido e as teclas do perfil personalizado e aplica-os ao Input
  Map. Como nenhum script lê teclas diretamente, a personagem e o crucifixo não mudaram.
- O separador Controls (`scenes/screens/controls_menu.gd`) tem uma linha por ação, com duas
  colunas, Keyboard e Controller, e duas células em cada uma (#355). No andar, as duas do comando
  são o stick esquerdo e o D-pad. Uma célula vazia mostra «—». Escolher uma célula com um perfil
  predefinido ligado passa ao Custom, como cópia desse perfil, mesmo que a espera seja depois
  cancelada, para o jogador não ter de ir antes à lista dos perfis. Se o Custom gravado for
  diferente de todos os perfis predefinidos, o ecrã pergunta antes de o substituir («Replace your
  custom controls with a copy of WASD?»): REPLACE faz a cópia e a célula fica à espera; CANCEL deixa
  o perfil e o Custom como estavam e devolve o foco à célula. Um Custom igual a um perfil
  predefinido não se perde com a cópia, e por isso não há pergunta. A célula escolhida mostra
  «Press…» e a linha de explicação, por baixo das páginas, diz o que carregar e como cancelar.
- Coluna Keyboard: a célula espera pela próxima tecla ou botão do rato. O Esc ou o B cancelam sem
  alterar nada. Uma tecla que não pode ser usada (as reservadas, como o F3 do overlay de depuração
  ou a tecla Windows) é recusada: a explicação diz qual foi, soa o som de recusa, e a espera
  continua. Um botão, stick ou gatilho do comando também é recusado («This cell takes a key or mouse
  button.»). Um modificador (Shift, Ctrl, Alt) só fica atribuído quando é largado, se entretanto
  nada mais foi carregado e o jogo não perdeu nem recuperou o foco, porque carregado pode ser o
  início de um atalho. Enquanto está em baixo, a explicação diz «Let go of Shift to use it.». Antes,
  um Alt+Tab durante a espera deixava a ação com o Alt. Shift com outra tecla atribui a outra tecla.
  A tecla Windows não conta como modificador: está reservada e é recusada logo ao ser carregada,
  porque largá-la abre o menu Iniciar e tira o foco ao jogo; atribuída, abriria o Iniciar sempre que
  fosse usada a jogar.
- Coluna Controller: a célula espera por um botão, ou por um stick ou gatilho empurrado num sentido.
  O B é um botão como os outros, por isso a espera cancela-se com o Esc ou o Start. O Start (a
  pausa) e o botão Guide (do sistema) estão reservados; uma tecla ou um botão do rato são recusados
  («This cell takes a controller button.»). Um eixo envia uma série de eventos ao longo do movimento,
  por isso conta uma só vez, quando passa de metade do curso, onde o Godot o dá como carregado, e só
  volta a contar depois de regressar abaixo de 30 % do curso. Essa folga impede que o ruído de um
  carregão lento, a oscilar à volta de metade, conte como vários carregões; na coluna Keyboard, a
  mesma regra recusa o eixo uma só vez. Um gatilho só anda num sentido, por isso só conta um valor
  positivo. Ao começar a espera, os sticks e gatilhos dos
  comandos ligados que já estão empurrados contam como carregados, para um stick em repouso fora do
  centro não ficar logo atribuído. O RT do crucifixo é um eixo e grava-se como tal.
- As células do comando mostram o nome da peça na família de botões escolhida (A, Cross, B; RT, R2,
  ZR), em texto e não em ícone, para acompanharem o tamanho do texto da #341. Cada célula tem 166 px
  (ControlsMenu › `CELL_WIDTH`), 142 px sem as margens; o nome mais largo das teclas predefinidas e
  das peças do comando nas quatro famílias mede 140 px, e o `test_controls.gd` verifica que todos cabem sem reticências.
  Os nomes dos botões do rato («Right mouse button») não cabem e são cortados com reticências. Com a
  Cinzel, o mesmo acontece às teclas de nome comprido que o jogador escolha, como CapsLock (150 px),
  BackSlash (160 px) e PageDown (165 px).
- A espera apanha a tecla antes de qualquer outro nó, pelo que o Esc não fecha a pausa.
- Conflitos: se a tecla ou o botão escolhido pertencia a outra ação, na mesma coluna, essa ação
  recebe no seu lugar o que a célula tinha (troca). Se a célula estava vazia, a outra ação fica com
  as restantes; se fosse a única dela, a escolha é recusada («Space is the only one Jump has. Give
  it another first.»). Numa célula vazia, a tecla ou o botão que a própria linha já tem também é
  recusado («Space is already one of Jump's.»), porque não mudaria nada. Nenhuma ação fica sem
  tecla nem sem botão, e por isso não há tecla para apagar uma célula. O `test_input_profiles.gd`
  faz em sequência todas as trocas que as regras aceitam (350 com os predefinidos) e verifica, depois
  de cada uma, que cada ação tem uma ou duas de cada coluna e que nenhuma é de duas ações. Preferiu-se a troca a um aviso de conflito, porque não deixa o jogador num
  estado em que uma ação não funciona.
- O `settings.cfg` guarda o perfil pelo seu identificador (por exemplo `arrows_and_qweasd`) e, na
  secção `bindings`, a lista de cada ação como texto legível, com o nome da tecla ou da peça (por
  exemplo `key:Q`, `key:Ctrl`, `mouse:left`, `pad:a`, `pad:rt` ou `pad:ls_left`), e nunca como
  números nem como objetos do Godot. Assim, o ficheiro lê-se e corrige-se à mão, acrescentar ou
  reordenar perfis não troca o perfil de quem já o tinha escolhido, e um ficheiro alterado à mão não
  cria objetos arbitrários. A lista guarda só as colunas que diferem do perfil predefinido; uma
  coluna em falta é a predefinida, pelo que um ficheiro anterior à #355 mantém o comando predefinido,
  sem secções nem chaves novas e sem mudar de versão. Cada coluna guarda no máximo duas, pela ordem
  das células, e o Input Map recebe-as nessa ordem, porque os avisos mostram a primeira. Um perfil
  ou uma tecla inválidos dão os valores predefinidos. O Reset do separador Controls e o RESET ALL das
  opções repõem o perfil, a família de botões do comando e as teclas e botões do perfil Custom.
- O `Settings` só altera uma ação no Input Map quando as teclas mudam: retirar uma tecla a uma ação
  solta essa ação, o que largaria uma tecla que o jogador estivesse a premir.
- Nos testes, o `Settings` guarda as opções só em memória e não lê nem escreve o ficheiro do
  jogador (`GameSettings.ignore_player_file`, ver "Testes e medidas").

O tamanho da letra e os espaços entre elementos de quase todo o texto estão num único tema,
`themes/ui_theme.tres`; as legendas e os avisos do nível têm tamanho próprio. A opção Text size não altera o tema: amplia os textos lidos
durante o jogo (ver "Tamanho do texto e brilho").

#### Avisos do tutorial: faixa em baixo e último aparelho

Os avisos do tutorial do nível 1 (andar, saltar, saltar mais alto, salto na parede e crucifixo) aparecem numa faixa em
baixo, ao centro, e não no cenário. O sítio, as letras e as medidas resultam de uma pesquisa e de
capturas das quatro zonas do tutorial no nível com luz.

- Sítio. A faixa (`scenes/levels/prompt_band.tscn`) fica a 40 px do fundo do ecrã e tem 80 px de
  altura. Nas quatro zonas, em duas capturas, fica 41 a 82 px abaixo dos pés do homem, sobre o preto
  por baixo do chão, sem tapar o homem nem os buracos.
- Placa de fumo (#395). No playtest de 12/12, a caixa escura atrás do aviso destoava do resto do
  jogo, e passou a usar a névoa das respostas das falas: o mesmo shader (`soft_shadow.gdshader`) e os
  mesmos valores. A névoa é uma peça partilhada, `scenes/others/mist_plate/` (nó MistPlate: Darkness
  0,7, Feather 56 px, Corner 64 px, Grain 70 px, Ragged 1, Drift 8 px/s), um contentor que desenha a
  névoa por trás do que tem dentro, 56 px para fora de cada lado, sem mudar o tamanho da faixa. Por
  baixo do texto escurece pelo menos 70 %. Tem relógio próprio: pára na pausa, com o Reduce motion e
  com o Background motion desligado. Como a faixa fica a 40 px do fundo, os últimos 16 px da névoa
  caem fora do ecrã, onde já quase desapareceu. Custo, com a faixa sozinha numa janela de
  1920 × 1080 sem vsync, na média de três rondas (`tests/measures/measure_prompt_band.gd`): com um
  aviso, a GPU passa de 0,089 para 0,104 ms por frame, a CPU de desenho fica nos 0,094 ms e as draw
  calls ficam em 6. Testes: `test_mist_plate.gd` e `test_prompt_band.gd`. O aviso do agarrão usa a
  mesma peça (ver "Pancada e agarrão"). A roda das respostas mantém por agora a sua própria
  cópia da névoa. A névoa está na máscara de luz 0, para as luzes do nível não a acenderem, e o
  pré-aquecimento dos shaders só prepara o `soft_shadow` sem luz. Medido no nível com luz, sem cache
  de shaders (`tests/measures/measure_shader_warmup.gd`): mostrar o aviso do agarrão não compila
  nenhum shader e o pior frame dessa fase é de 13,3 ms; com a névoa na máscara 1, o controlo, o
  aviso compila à vista a versão com luz do shader, num frame de 82,4 ms.
- Um aviso de cada vez: o primeiro, da esquerda para a direita, que a câmara vê e que o homem ainda
  não passou. Cada aviso fica pelo menos 0,5 s (`min_show_time` do nó Tutorial), para não piscar
  numa corrida. Com 2 s, a correr, o aviso de saltar nunca aparecia ou o de saltar mais alto chegava
  tarde (ver a sala 1.1). Este valor é
  uma estimativa, a confirmar num playtest. Enquanto a Velvet fala, e na
  abertura do nível 1, do escuro até ao fim das falas do homem, a faixa esconde-se, para não ficar
  por baixo do balão. Na lição do crucifixo, esconde-se durante as falas do homem e, enquanto a lição
  espera, mostra só o aviso do crucifixo.
- Chamar a atenção (#354; no playtest de 3/12, um aviso parado podia passar despercebido). Quando
  um aviso aparece, a faixa sobe 10 px e desce três vezes, 0,7 s de cada vez (2,1 s ao todo), e
  repete-o depois de 8 s em que o jogador não carregou em nenhuma tecla do aviso (nó PromptBand:
  Pulse Count, Pulse Time, Pulse Rise e Idle Repeat Time). Só se move: não pisca nem muda de
  opacidade. Cada série dura menos de 5 s, mas repete-se enquanto o aviso espera, e por isso o
  Reduce motion deixa a faixa parada. Move-se a camada inteira e não a placa, pelo que a posição da
  placa, que outros testes medem, não muda (`test_prompt_band_attention.gd`).
- Leitura. Desde a #380, a legenda (36 px) e o nome da tecla (42 px) usam a letra dos menus, e a
  tecla tem o contorno das teclas da aba Controls (2 px creme a 55 %, sem fundo), para que todos os
  avisos tenham o mesmo desenho. Antes, os avisos usavam a Atkinson Hyperlegible Next, uma letra
  desenhada para leitores com baixa visão, que continua nas respostas das falas, onde há texto
  corrido. Num aviso, o texto é uma letra ou uma palavra, grande e com contraste alto, e a coerência
  com o resto da interface pesou mais. Para que a troca não custe legibilidade, os avisos cumprem três
  mínimos: o texto tem pelo menos 4,5:1 contra a placa, o mínimo que a WCAG recomenda para texto; o
  contorno da tecla tem pelo menos 3:1 no pior caso, com um ecrã branco atrás da placa, o mínimo da
  WCAG para elementos gráficos (`test_prompt_look.gd`); e o nome da tecla não desce abaixo de 26 px
  de altura de letra (`test_text_floor.gd`). Com esta letra, o nome da tecla passou de 40 para 42 px:
  a 40 px, no zoom mais afastado (0,70), as teclas do cenário ficavam com 25,5 px. O contorno estava
  a 30 % e dava 2,2:1; subiu para 55 %, também na aba Controls, onde o desenho é o mesmo. Medido numa
  captura do início do nível 1, a 12/12, já com a placa de fumo e ainda com a Times New Roman (`tests/measures/shoot_prompt_band.gd`):
  a legenda e o nome da tecla dão 16,6:1 contra a placa, e o contorno 5,1:1 (com a caixa de 6/12,
  16,2:1 e 5,1:1). Com um ecrã branco atrás da placa, que é semitransparente, a legenda dá 7,7:1 na
  captura e 6,7:1 no pior caso calculado, com a névoa no mínimo de 70 %; o contorno, calculado, dá
  3,3:1.
- Teclado e comando. No teclado, o aviso desenha uma tecla com o nome da tecla do perfil escolhido.
  No comando, mostra o ícone do botão (Kenney Input Prompts, tingido com o bege da interface). Um
  botão sem ícone mostra o nome numa tecla. As letras, as cores e as molduras estão no tema
  (`themes/ui_theme.tres`, variações `Prompt*`); o tamanho do ícone (56 px) está no
  `scenes/levels/prompt_glyph.tscn`. Os ícones são lidos da pasta de cada família pelo nome do
  ficheiro (`Projeto/assets/ui/prompts/<família>/Double/`); a arte do grupo pode substituí-los
  mantendo os nomes, sem mexer no código.
- Família do comando. Os botões funcionam da mesma forma em qualquer comando: o Godot numera-os
  pelo sítio, e o botão de baixo tem sempre o índice do A da Xbox, seja a Cruz da PlayStation ou o
  B da Switch. O que muda é o desenho, e os avisos mostram o do comando em uso, em quatro famílias:
  Xbox, PlayStation, Nintendo Switch e Steam Deck. O `LastDevice` reconhece a família pelo nome que
  o Godot dá ao comando (por exemplo "PS4 Controller", "Nintendo Switch Pro Controller" ou "Steam
  Deck"); um nome desconhecido fica com o desenho da Xbox, que a maioria dos comandos de PC copia.
  A opção "Gamepad buttons", no separador Controls das opções, fixa a família à mão. É necessária
  quando o nome do comando não a revela: com o Steam Input ligado, a Steam apresenta um DualShock
  como se fosse um comando Xbox. O único botão sem ícone no pacote é o PS da PlayStation, que
  mostra o nome numa tecla.
- Ícones importados. Do pacote do Kenney só se importam os PNG de 128 px (`Double/`): as pastas
  `Default/`, `Vector/` e `Fonts/` de cada família têm um ficheiro `.gdignore`, que o Godot respeita
  ao importar.
- Troca automática. O autoload `LastDevice` (`scenes/autoload/last_device.gd`) guarda o último
  aparelho usado, porque o Godot 4.7 não tem uma função para isso. Conta apenas o que faria uma
  ação: uma tecla, botão ou gatilho premido, ou um stick inclinado para lá da zona morta dessa ação
  (0,2 no andar). Ecos, teclas largadas, o rato a mexer e um stick em repouso não contam, para que um
  stick com folga não faça os avisos trocar. Ligar um comando passa ao comando; desligar o último
  comando usado volta ao teclado.
- O `LastDevice` ouve o sinal `window_input` da janela, que recebe todos os eventos antes de qualquer
  nó, também em pausa, antes de qualquer menu os tratar. A alternativa, o `_input` de um nó, perdia
  os eventos que outro nó marcasse como tratados e os que uma lista aberta engolisse.
- Custo medido por evento: 0,5 a 0,7 µs com o aparelho em uso, porque um evento desse aparelho não
  pode mudar nada e sai logo; cerca de 11 µs para um stick em repouso com o teclado em uso, que tem
  de ser comparado com todas as ações.
- No `project.godot`, a opção `ignore_joypad_on_unfocused_application` está ligada, para que um
  comando pousado não mexa no jogo com a janela em segundo plano.
- A tecla da Velvet e a do portão continuam no cenário, com o desenho da faixa e a mesma troca: o
  `KeyPrompt` usa o mesmo `PromptGlyph`. Por isso, todas as teclas do cenário passaram de 80 px para 56 px. No
  cenário não há névoa por trás, e por isso a tecla leva dentro do contorno um fundo escuro a 72 %, o
  da antiga caixa da faixa: o nome fica a 6,8:1 sobre um fundo branco (`test_prompt_band.gd`). Sem faixa, o `TutorialHints`
  desenha os avisos no cenário, como antes, e é o que acontece nas cenas antigas do nível 1.
- Testes: `test_last_device.gd` (o que conta, o que não conta, a pausa e os comandos) e
  `test_prompt_band.gd` (a tecla e o ícone, o sítio da faixa, o contraste, um aviso de cada vez e a
  Velvet).

#### Registo moral: escondido, uma soma e dois limiares

O jogo julga o homem pela forma como se joga, sem o mostrar. O autoload `Moral` guarda esse registo
num único sítio, e nada no ecrã o lê. As falas (ficheiros `.dialogue`) e as ofertas dos demónios
comunicam com ele apenas por sete nomes: aceitar uma tentação, recusá-la, o tom de uma resposta
(humilde ou arrogante), o tempo que o homem ouviu uma proposta antes de a recusar, se já aceitou uma
dada tentação, o estádio atual e o aviso de que o estádio mudou. Uma recusa fica contada para o
julgamento, mas não soma nem retira pontos.

Tudo o que o homem faz soma pontos a um único total. Uma tentação aceite soma o valor indicado para
ela, contando uma só vez, mesmo que volte a ser aceite. Cada portagem roubada no nível 3 vale menos
do que um atalho, porque esse nível tem três. Uma resposta arrogante soma meio ponto e uma humilde tira meio ponto à soberba. Ouvir uma proposta
só conta a partir de alguns segundos, e cada proposta tem um máximo; ouvida outra vez, por exemplo
depois de recomeçar a fase, conta apenas a escuta mais longa. Por agora, ouvir não soma pontos
(ver abaixo). Dois limiares transformam o total no
estádio 0, 1 ou 2, que escolhe as respostas que a alma ainda pode dar: quanto mais alto, menos
respostas humildes aparecem.
Cada resposta conta sempre que é dada. Por isso, uma conversa com respostas não se repete quando a
fase recomeça; essa regra pertence ao estado do jogo (`GameState`), que guarda as conversas já
ouvidas, e não ao registo moral.

Uma resposta humilde retira 0,5 pontos, e é a única coisa que retira pontos, mas só aos pontos das
respostas arrogantes. Assim, a humildade compensa a soberba, mas nunca uma tentação aceite nem o
tempo a ouvir uma proposta, e um homem sem nada a pesar não fica com pontos negativos. Antes, uma
resposta humilde só ficava contada; o grupo decidiu que a humildade deve pesar tanto como a
soberba. Depois, a humildade passou a abater apenas a soberba: no nível 1, as duas conversas com
tom vêm antes da primeira oferta, e duas respostas humildes apagavam o atalho, o que deixava trocar
palavras por uma tentação; nos níveis 2 e 3, uma portagem aceite com a resposta humilde chegava a
baixar o total. O abate é um saldo e não depende da ordem: respostas humildes dadas antes abatem as
arrogantes que vierem depois. Uma resposta humilde que leva o total abaixo de um limiar faz descer
o estádio, e o registo avisa a descida (`stage_changed`) como avisa a subida. A soma única foi
preferida a contar apenas as tentações, que
ignoraria a soberba nas respostas, e a ter um limiar por categoria, que daria seis valores difíceis
de afinar e de explicar.

O tom regista-se em poucas escolhas de conversa e nunca nas ofertas, que só têm não e sim. No
nível 1 são três: à porta, com a Velvet; na conversa da Asmodeu sobre as almas que cederam, antes da
primeira oferta; e na pergunta do presente. Cada uma tem uma resposta sem tom. Com os valores
atuais, duas respostas arrogantes chegam ao estádio 1, e as três juntas somam 1,5 pontos, longe
do estádio 2: só as palavras não levam a alma ao pior estádio no nível 1.

O tom também escolhe respostas diretamente. Na pergunta do presente da Asmodeu, a resposta humilde
deixa de aparecer se o estádio já subiu ou se a alma deu mais respostas arrogantes do que humildes
(`Moral.leans_arrogant()`). Assim, quem respondeu sempre com arrogância perde a resposta humilde,
mesmo antes de os pontos chegarem ao estádio 1. Contar as respostas não soma pontos. Como a alma,
fora das escolhas, só reage (#277), a degradação vê-se no que ela já não consegue dizer, e nunca em
falas que o jogador não escolheu. O estádio 2 pede 3 pontos e quase não é atingido no nível 1 (o
atalho vale 1 e cada resposta arrogante 0,5), por isso o presente usa já o estádio 1.

O tempo a ouvir uma proposta está desligado (Listening Points Per Second a 0). Conta desde que a
proposta é feita, antes das falas que a explicam, e por isso media sobretudo a leitura: no registo
das ofertas de 20/11, à hora do evento, as recusas chegaram 9,4 a 20,4 s depois da proposta, e
cada recusa somava o máximo de 0,5 pontos. Quem recusasse o atalho e o presente sem responder com
tom nenhum chegava ao estádio 1, e quem lê devagar era penalizado. O tempo continua guardado para o
julgamento e no registo dos playtests, e o código e os testes da escuta mantêm-se. Volta a contar
quando for medido só a partir do momento em que as respostas aparecem.

| Valor | Referência |
|---|---|
| Atalho de um demónio (Moral Weight, no ficheiro da oferta em `scenes/autoload/offers/`) | 1 ponto |
| Dom de um demónio, como o charm (idem) | 2 pontos |
| Cada portagem roubada (idem) | 0,4 pontos |
| Tentação sem ficheiro de oferta (`scenes/autoload/moral_stats.tres`, tal como os seguintes) | 1 ponto |
| Resposta arrogante | +0,5 pontos |
| Resposta humilde | −0,5 pontos, só aos das respostas arrogantes |
| Ouvir uma proposta | desligado: 0 pontos por segundo (antes 0,1 por segundo além de 3 s, até 0,5 por proposta) |
| Estádio 1 / estádio 2 | a partir de 1 / de 3 pontos |

São valores de referência, a afinar em jogo. Com eles, um atalho basta para a alma perder a resposta humilde do presente, quaisquer que sejam as respostas antes, o atalho
e o dom juntos chegam ao estádio 2, e as três portagens juntas pesam pouco mais do que um atalho.
As regras estão numa classe sem nós
(`MoralRecord`), testada isoladamente; o autoload limita-se a disponibilizá-la. O `reset()` limpa o
registo para um jogo novo, e o registo entra na gravação do jogo.

#### Ofertas: tentações em dados

Todas as tentações do jogo passam por um único sistema, o autoload `Offers`. Cada oferta é um
ficheiro de dados (`OfferData`, em `scenes/autoload/offers/`) com quem a faz, o que oferece, o custo tal como o
demónio o diz, o efeito de a aceitar e o peso moral. O catálogo (`scenes/autoload/offers/offer_catalog.tres`)
reúne-as todas. Os níveis 2 e 3 acrescentam ficheiros e falas, sem código novo.

As falas usam três chamadas: `Offers.present` quando a proposta é feita, e `Offers.accept` ou
`Offers.refuse` com a resposta. Aceitar conta a tentação no registo moral uma só vez e emite o sinal
`accepted`. Recusar conta a recusa e o tempo que o homem ouviu a proposta, e emite `refused`. Quem
precisa de reagir ouve estes sinais, e o `Offers` não conhece nenhum deles: o `Main` muda de fase
num atalho e o nível retira o crucifixo das mãos do homem.

O efeito de uma oferta aceite só se aplica quando o balão de diálogo fecha. Assim, um atalho nunca
muda a fase com uma conversa aberta. Há dois tipos de efeito: ir para outra fase, que é o atalho,
e receber um upgrade, que são os dons. O atalho de Asmodeu leva ao fim do nível 1, com a mesma
passagem a preto das saídas de fase, e põe o homem no ponto de chegada (`ArrivalPoint`) junto à
tenda, na sala da Asmodeu, onde ela lhe oferece logo o dom. A gravação guarda esse ponto, pelo que uma morte ou o Continue o
devolvem à tenda, e não ao início da fase: um save point já alcançado não o leva para o seu ponto de
renascimento quando ele chega por um ponto de chegada. Perder o crucifixo não é o custo de uma oferta em
particular: é uma regra do jogo, guardada no `GameState`. O primeiro upgrade aceite, seja ele qual
for, tira o crucifixo.

Foi preferido um sistema único com dados a um script por oferta, porque, com sete níveis, cada
tentação nova obrigaria a escrever e testar código. O peso moral passou do `MoralStats` para o
ficheiro de cada oferta, para que cada valor exista num só sítio. Cada resposta acrescenta ainda
uma linha a `user://offers_log.csv`, com a oferta, a escolha, os segundos de escuta e o tempo de
jogo. Serve os playtests: permite verificar se quem aceita o atalho é quem está a ter
dificuldades.

Para cruzar com esse registo, cada morte acrescenta uma linha a `user://deaths_log.csv`. A linha
leva a hora, o nível, a fase, a zona, a causa da morte, o sítio (a fiada de picos, ou a causa) e a
posição, as mortes nesse sítio até então e se a morte trouxe
uma oferta do atalho. Os dois registos usam o mesmo código (`scenes/autoload/csv_log.gd`). Os testes não
escrevem em nenhum deles. O `test_deaths_log.gd` verifica o cabeçalho, uma linha por morte, a
marcação da morte que trouxe a oferta e que um caminho vazio não escreve nada.

O `test_offers.gd` verifica aceitar, recusar, aceitar duas vezes, uma oferta inexistente, o efeito
adiado até o balão fechar e o crucifixo perdido com o primeiro upgrade. O `test_offer_catalog.gd`
verifica os dados: ids únicos, todos os ids das falas presentes no catálogo, e um atalho que aponta
para uma fase e um ponto de chegada que existem. O `test_offer_shortcut.gd` percorre o atalho no
jogo, e o `test_dialogue_calls.gd` confirma que todas as funções chamadas pelas falas existem.

#### Balão de diálogo: retrato e saltar falas

As falas aparecem no balão do próprio jogo (`scenes/screens/dialogue_balloon.tscn`), feito a partir do balão
de exemplo do Dialogue Manager, como o plugin recomenda. O `addons/` fica como veio. Além do que o
exemplo já fazia (as falas a escrever-se, as respostas e o toque que mostra a fala inteira), o
balão mostra o retrato de quem fala. Até a arte chegar (S3), o retrato é provisório: um quadrado
com a cor da personagem e a inicial do nome. Os retratos finais entram no Inspector (Portraits), um
por personagem, sem mudar código.

O retrato da Asmodeus é um recorte de 190 × 230 da imagem dela, a proporção do retrato no balão, e
começa em (74, 6), para a cara ficar ao centro; o primeiro, a partir de (0, 0), apanhava o braço e
cortava a cara. O `test_asmodeus_portrait.gd` mede na imagem onde estão a cabeça e os cornos e
falha se a cabeça sair do meio da moldura ou se um corno ficar de fora.

Ritmo e voz das falas. Nos playtests, as falas foram consideradas rápidas demais, e os gestos em
itálico foram confundidos com a fala. O texto saía a cerca de 60 letras por segundo, medidas a 60
fotogramas por segundo, sem pausa nas vírgulas: o valor pedido era de 50, mas o plugin conta duas vezes
o tempo que sobra de cada fotograma. O `typing_label.gd` conta-o uma só vez, e o ritmo ficou igual a 30,
60 e 144 fotogramas. Passou a sair a cerca de 29 (`seconds_per_step`, no nó `DialogueLabel`), com pausas de 0,22 s nas
vírgulas, 0,36 s no fim das frases e 0,5 s nas reticências, contadas uma só vez. Cada personagem tem o
seu ritmo (Speaker Paces, no balão) e o seu tom (Pitches, no nó `LetterVoice`). O texto dos ficheiros
`.dialogue` não muda, e um toque continua a mostrar a fala inteira.

- `typing_label.gd` estende o `DialogueLabel` do plugin, para o `addons/` ficar como veio, e decide as
  pausas. Um gesto entre parênteses aparece de uma vez, mais apagado e sem som.
- `letter_entrance.gd` é um `RichTextEffect`: cada letra sobe 12 px e clareia em 0,18 s, e as palavras
  acabadas em «!» sobem 26 px. Com 138 letras no ecrã, custa 0,06 ms por fotograma.
- `letter_voice.gd` toca um som curto, gerado em código, com pelo menos 0,06 s entre sons, no bus da
  interface. Um ficheiro gravado pode substituí-lo no Inspector (Letter Stream).
- `talking_portrait.gd` estica o retrato até 3,5 % enquanto saem letras, com a base fixa.

Com Reduce Motion, as letras só clareiam e o retrato fica parado. O `test_typing_label.gd` mede o
ritmo, as pausas e o movimento, e o `test_dialogue_voices.gd` confirma-os no balão.

Manter o Espaço premido durante 0,6 s (Skip Hold Time) salta as falas até à próxima com respostas,
ou até ao fim da conversa. Uma barra fina enche-se enquanto se mantém a tecla. O salto nunca escolhe
uma resposta pelo jogador e corre na mesma o que as falas saltadas fazem, como apresentar uma
oferta. Um toque curto continua só a avançar uma fala. Enquanto as falas esperam por uma ação que
demora, como o ecrã do nome, a tecla mantida não conta, e a que estiver premida nessa altura só volta
a contar depois de solta: sem isto, manter o Espaço com o ecrã do nome aberto voltava a pedir o nome,
apagava o que estava escrito e saltava as falas seguintes. Conta também a tecla que desce com a
própria resposta: no comando, o A é ao mesmo tempo o Jump e a tecla que carrega no Done, e mantido
saltava a fala que diz o nome. Um salto que já ia a meio quando o ecrã abriu pára na fala a seguir,
como pararia numa fala com respostas: o ecrã pediu uma coisa ao jogador, e a fala seguinte é a
resposta ao que ele deu, que ele não decidiu saltar e que, de outro modo, contaria como saltada. O Dialogue Manager não tem esta função: o seu
autor recomenda acrescentá-la no balão, que é o que se fez. O número de falas saltadas fica nas
estatísticas da partida, para o julgamento final, e não conta para a moral.

Respostas como intenção. No guião do nível 1, cada resposta diz o que o homem quer fazer, entre
parênteses, como «(Ask who she is)», e as palavras dele vêm a seguir, numa fala normal dita pelo
nome que o jogador lhe deu (`{{GameState.player_name}}`). O balão não escreve uma resposta toda entre
parênteses (`DialogueBalloon.is_intent()`) e passa logo à fala seguinte; uma resposta com palavras,
como as dos níveis 2 e 3, continua a ser escrita como fala do homem. Assim, o menu fica curto e a
frase só se lê depois de escolhida. Os parênteses foram preferidos a uma etiqueta do Dialogue
Manager porque se leem no guião; na roda, passam a itálico (#353). A roda tem quatro lugares, e a Velvet chega a ter
cinco respostas. Com mais de quatro, a roda mostra as três primeiras e a última, e a saída é a
última resposta da Velvet: fica sempre na roda e sempre no último lugar, e as perguntas do meio
entram à medida que as já feitas se escondem. Antes, a saída era a quarta e a roda cortava as
respostas a mais com um aviso; a regra na roda serve qualquer conversa com uma saída no fim. Com as
quatro perguntas feitas, o homem pede a saída sem escolher. O
`test_dialogue_intents.gd` verifica as duas formas de resposta, o `test_dialogue_wheel.gd` a roda
com cinco e seis respostas e o `test_dialogue_lines.gd` a roda com as respostas da Velvet. O
`test_wheel_overflow.gd` garante que nenhuma resposta fica cortada: em cada bloco do nível 1 com
mais de quatro respostas, enquanto houver respostas escondidas, cada resposta à vista, menos a
saída, escolhida na roda, volta ao bloco sem ela; um bloco novo nestas condições faz o teste falhar
até ser acrescentado. O
`test_lust_script.gd` verifica o
guião do nível 1: a saída sempre na roda, ninguém diz o nome da Asmodeus antes de o homem perguntar
quem «ela» é, as ofertas só com recusar e aceitar, o tom registado só na conversa, o dom que só fala
do crucifixo depois de aceite, a pista de que ali não se morre só com a primeira oferta depois das
mortes, as falas do homem com o nome dele e as falas cortadas a 1 de dezembro, que já não existem.

O `test_dialogue_skip.gd` verifica que o salto para nas respostas sem escolher nenhuma, que a oferta
das falas saltadas é apresentada, que um toque curto não salta, que uma conversa sem respostas
termina e que o retrato provisório mostra a inicial.

Leitura das respostas e confirmação das ofertas (#353). Na roda, uma resposta de intenção aparece sem
os parênteses e em itálico; uma resposta com palavras fica direita. No guião, os parênteses
continuam a marcar a intenção. O itálico é uma inclinação de 0,2 da Atkinson Hyperlegible Next
(`assets/fonts/answer_intent_font.tres`), o que evita um ficheiro de fonte novo; a variante itálica
da mesma família pode substituí-la no Inspector (Intent Font), sem mudar código. Sem os parênteses,
a primeira linha de uma resposta longa passou a ocupar a caixa inteira, e a caixa de 300 px,
ampliada 1,1 vezes quando apontada, tocava em 2 píxeis do desenho da sua ligação. As caixas passaram
a 280 px, e as respostas mais longas da Velvet descem de 37 para 34 px (27,2 px no ecrã). Na #341,
o mínimo passou a medir-se pela altura de tinta, e 34 px davam só 24,8 px de tinta; o mínimo subiu
para 36 px e as caixas para 290 px (ver "Tamanho do texto e brilho").

Depois de a fala ficar inteira, avançar não conta durante 0,3 s (Whole Line Guard Time), e a seta
de avançar só aparece quando esse tempo acaba. Assim, um
duplo toque, em que o primeiro toque mostra a fala inteira, já não salta a fala seguinte por ler. Um
toque durante a escrita continua a mostrar a fala inteira, e manter a tecla continua a saltar.

Aceitar uma oferta pede confirmação («Are you sure?»), com o NO em foco. A pergunta é a dos menus
(`MenuDialog`), com o desfoque por trás e os mesmos sons. NO volta à roda, sem nenhuma resposta
apontada; YES segue. Responde-se com as teclas dos menus ou com as da conversa (as de apontar na
roda e a de avançar, remapeadas ou não). Se o jogo entrar em pausa com a pergunta aberta, ela
esconde-se e volta quando a pausa acaba. As outras respostas não pedem confirmação. No guião, as respostas que aceitam uma oferta levam
a etiqueta `[#confirm]`. Reconhecer a aceitação pelo texto («Accept») foi posto de lado, porque
falharia em respostas como «Take it.» ou «Steal again.», dos níveis 2 e 3. O `test_offer_confirm.gd`
verifica a pergunta e, nos três guiões, que cada resposta que aceita uma oferta, e só essas, leva a
etiqueta (16 respostas). O `test_dialogue_double_tap.gd` verifica o duplo toque e o
`test_dialogue_intent_look.gd` o itálico.

Conversa em cena (#284). O balão avisa do início e do fim de cada conversa os nós do grupo
`talk_watchers`, e passa o nó onde foi colocado, que é quem fala. O `TalkFraming` da câmara pertence
a esse grupo. Assim, qualquer personagem que abra um balão recebe as barras e o enquadramento sem
ligações na cena do nível. Ligar os sinais de cada personagem no nível obrigaria a repetir a ligação
em cada personagem e em cada nível, e foi posto de lado. A conversa também não é um modo de câmara
(`CameraBrain`): os modos entram na troca da tecla F10, e a conversa é um momento passageiro, como as
cenas de câmara, com o mesmo `direct()` e `release()`. As contas do plano estão numa classe sem nós
(`TalkShot`), testada sozinha. O espaço livre por baixo da roda mede-se no ecrã, a partir dos lugares
das respostas: o palco do balão, com a caixa e a roda, está desenhado a 80 % do tamanho, a partir do
centro de cima, e o fundo da roda, as plataformas de baixo, fica em y 696,8 num ecrã de
1080 px, e não em y 871, como as
coordenadas da cena sugerem. Uma cena de câmara pede à câmara a posição a que deve voltar
(`get_home_centre()`): enquanto volta do plano da conversa e durante dois frames de física depois de
devolvida, a câmara dá a posição que tinha sobre a personagem antes da conversa, e não o plano da
conversa. No regresso, a câmara fica livre para ser tomada (`let_be_taken()`): uma cena de câmara que a
peça nesse momento recebe-a no sítio onde está, e o regresso pára. A proteção contra golpes é um
só interruptor na hurtbox, partilhado com as cenas de câmara e com o agarrão; a conversa só o desliga
se foi ela a ligá-lo e se nenhuma cena de câmara tiver a câmara nesse momento. O `test_talk_framing.gd`
verifica as contas, a conversa com a Velvet (barras, zoom, plano parado, desvio para cada lado,
proteção e regresso), o fundo da roda e o seu limite com a Asmodeu, o Reduce Motion, as barras
desligadas, a conversa durante uma cena de câmara, a cena de câmara no fim da conversa e a proteção
que já estava ligada.

No playtest de 1/12, a câmara ficava às vezes na personagem enquanto a Velvet falava. Havia duas
causas. A primeira: a vez passava para a personagem logo que a fala tinha respostas, mas a roda só
aparece depois de a fala ser escrita, e muitas falas da Velvet e da Asmodeu acabam em respostas. A
vez passa agora para a personagem quando a roda aparece. A segunda: depois de cada desvio, a câmara
esperava 2 s antes do seguinte, e a resposta dela logo a seguir às palavras dele passava com a câmara
nele. Agora só o primeiro plano espera; depois, a câmara segue a vez logo que ela muda, em 0,7 s. O
`test_talk_turns.gd` monta uma conversa com essas falas e mede o desvio 0,7 s depois de cada mudança
de vez, com a fala ainda a ser escrita. Antes de cada correção, o teste deu −96 px (na personagem)
onde devia dar +96 px (na Velvet). Depois, deu +96 px enquanto ela pergunta, −96 px nas respostas e
+96 px na resposta dela. Seguir a vez logo que ela muda trouxe outro problema: com as falas saltadas
depressa, a vez muda a cada fala, e a câmara ia de um lado para o outro sem parar. Medido com uma
fala saltada a cada 10 frames: entre desvios, a câmara ficava parada 8 frames em cada lado. Agora fica
pelo menos 0,5 s no lado onde chegou (Min Side Time, no `TalkFraming`) antes de se desviar outra vez,
e uma resposta que chegue antes disso espera por esse tempo. A exceção são as respostas no plano perto
da Asmodeu: só aparecem depois de a câmara se desviar para a personagem, por isso esse desvio começa
logo, sem esperar pelo primeiro plano nem pelo Min Side Time, mesmo a meio de outro movimento (ver
«Conversas em cena», na secção Câmara). O segundo caso do teste salta 24 falas
assim: cada lado ficou 31 a 39 frames (o mínimo, 0,5 s, são 30; o teste aceita 29, a contar com o
frame em que o desvio começa) e, quando o salto acaba, a câmara chega a quem
tem a última fala (a 0,0 px do desvio).

Um movimento que começa a meio de outro (o desvio para a personagem quando as respostas chegam, ou o
regresso a ela quando a conversa acaba) parte da velocidade que a câmara leva e trava-a: à curva do seno
soma-se o termo de Hermite `t(1 - t)²` (`TalkShot.carry_along`), que sai a essa velocidade e chega parado.
Antes, a câmara parava num frame e invertia: a velocidade das figuras no ecrã mudava até 7,4 px por frame
de um frame para o outro. No primeiro desvio muda agora no máximo 1,5 px, abaixo do limite do teste para ele
(um quarto da sua velocidade máxima, 1,8 px), medido nos cantos das figuras em três momentos
(`test_talk_close_shot`).
Ao inverter, a câmara avança ainda no sentido antigo enquanto trava. O avanço cresce com a velocidade e com a
duração do movimento novo. Medido perto do meio de cada desvio para a Asmodeu, entre 0,48 e 0,55 do seu
tempo (`test_talk_close_shot`):

| Desvio que se inverte | Porquê | Velocidade no ecrã | Maior mudança por frame | Avanço (px do nível) |
|---|---|---|---|---|
| Primeiro, do meio para ela | As respostas chegam | 7,1 px/frame | 1,50 px | 5,8 |
| Primeiro, do meio para ela | A conversa acaba | 7,1 px/frame | 1,13 px | 17,4 |
| De um lado para o outro | As respostas chegam | 14,3 px/frame | 1,81 px | 29,9 |
| De um lado para o outro | A conversa acaba | 14,3 px/frame | 1,37 px | 52,2 |

O desvio de um lado para o outro percorre o dobro no mesmo tempo, por isso vai ao dobro da velocidade. Com a
mudança limitada a 1,8 px por frame, travá-lo exige pelo menos cerca de 25 px do nível (calculado com a
velocidade medida, a 60 frames por segundo), acima dos 22,3 px que o teste aceita no primeiro desvio. Os
limites do teste seguem, por isso, o desvio que se inverte e o movimento novo: a mudança fica abaixo de um
quarto da velocidade máxima desse desvio (1,8 px por frame no primeiro, 3,6 no de um lado para o outro) e o
avanço abaixo do pico do termo de Hermite a essa velocidade, no tempo do movimento novo (22,3 a 76,6 px). Este
segundo limite é uma guarda contra regressões (uma velocidade ou um tempo errados), não um limiar de
conforto, que se avalia a jogar. A curva ficou como
está: travar em menos tempo reduz o avanço mas aumenta a mudança de velocidade, e cortar a velocidade herdada
faria a câmara voltar a mudar de velocidade num só frame. Com o Reduce Motion não há desvios, e nada disto
se aplica.

Perto de um limite da câmara, como a parede de uma sala, esse avanço podia levar a câmara para lá do limite.
O Camera2D prende a imagem ao limite, por isso a imagem parava de repente enquanto a câmara continuava.
Mediu-se com o limite no px inteiro antes de onde acaba o desvio para a Asmodeu e a conversa a acabar perto
do fim desse desvio: a velocidade das figuras chegou a mudar 2,99 px por frame no primeiro desvio (limite 1,8)
e 6,74 no de um lado para o outro (limite 3,6), com a câmara até 41 px do ecrã para lá do limite. Agora,
quando o avanço não cabe no espaço até ao limite, dura menos. O `TalkShot.carry_time_within` procura, em cada
eixo, o tempo mais longo em que o avanço, somado ao caminho do movimento novo, fica dentro do limite em todos
os frames. Uma parede num eixo não encurta o avanço no outro, e o zoom avança durante o regresso inteiro.
Onde o caminho do movimento novo já passa o limite no primeiro frame, como numa sala mais estreita do que o
ecrã, o avanço não encurta, porque o Camera2D segura a imagem de qualquer forma. O `TalkFraming` prende ainda
a câmara aos limites a cada passo, para o que o primeiro frame não prevê, como o homem a andar durante o
regresso: com o avanço forçado a durar o regresso inteiro, a imagem fica 33 frames no limite e a câmara nunca
o passa (sem esta guarda, passa 12 px do ecrã). Longe dos limites, nada muda. Numa sonda fora do
repositório, em 48 viragens entre 0,48 e 0,98 do desvio, a câmara nunca passou o limite e a maior mudança
ficou em 1,63 px no primeiro desvio e 2,21 px no de um lado para o outro. Três destes casos, mais o do
avanço forçado, estão no `test_talk_close_shot`. No nível 1 isto não acontece: os limites são as bordas do
nível, e a Asmodeu está a cerca de 7000 px do limite direito. Conta em salas mais pequenas e junto às bordas
de um nível. A GameCamera guarda o intervalo onde o centro do ecrã pode estar pelos dois cantos,
e não por posição e tamanho. Com um limite deixado no valor do Godot (10 milhões de px), um
tamanho tão grande só guarda px inteiros em float32, e a câmara ficava até 1 px para lá ou aquém
do limite do outro lado (0,60 px do ecrã para lá, medidos ao zoom 1,3). Para lá, o Camera2D segura
a imagem no limite; aquém, a imagem parava antes dele, até 0,6 px do ecrã (calculado ao zoom 1,7).
Pelos dois cantos, a câmara fica a menos de 0,001 px do ecrã do limite (`test_game_camera`, nos
quatro lados e a seguir o homem). Os quatro casos com uma parede do lado da Asmodeu, no
`test_talk_close_shot`, correm por isso com o limite esquerdo no valor do Godot.

#### Abertura do nível 1 e ecrã do nome

Um jogo novo começa no escuro. O ecrã sai do preto em 3 s (Fade Time), já com as barras da conversa
em cena, e o homem, parado onde acordou, fala sozinho (cue `opening` do `lust.dialogue`). As barras
entram de uma vez enquanto o ecrã está preto, para não se verem a deslizar. A câmara corta para um
plano perto dele e afasta-se devagar até ao plano normal (ver «Planos de cena», na secção Câmara):
o nó da abertura (`LevelOpening`, em `scenes/levels/opening/`, que é o nó `Tutorial/Opening` do
`level1.tscn`) diz ao enquadramento das conversas que trata das suas próprias conversas, como a
Asmodeu já fazia, pede-lhe só as barras e pede o plano ao `SceneFraming`. Enquanto a abertura
dura, o homem não anda, não salta nem ergue o crucifixo, e a faixa dos avisos do tutorial
esconde-se. A barra de alma também não aparece, do preto à última fala. Depois da última fala, as
barras saem; quando a câmara volta a ser dele, ele fica livre, a barra de alma entra com um fade de
0,5 s (Fade In Time do `SoulHud`) e o jogo grava. O `SoulHud` esconde-se pela opacidade e por nome de quem o esconde (aqui, a
abertura), e não pela visibilidade, que é do balão: se a visibilidade servisse aos dois, o fim de
uma conversa mostrá-lo-ia de uma vez, a meio da abertura. O crucifixo
continua em baixo até à lição do crucifixo (secção seguinte). A abertura só toca num New Game: o `GameState`
regista que está por ver (`opening_due`) e a gravação guarda-o, por isso quem sai antes da última
fala volta a vê-la no Continue. Um nível aberto de outra forma, com F6 ou pelos testes, começa com o
homem livre.

O nome dá-se na primeira conversa com a Velvet (cue `velvet_first`). Ela acorda-o (`waking`),
pergunta-lhe o nome e o ecrã do nome abre-se no lugar do balão dela, que se esconde enquanto o ecrã
espera; por isso o ecrã diz, num título, o que pede («Your name»). Com um nome, ela repete-o
(`named`) e segue para o resto da conversa (`velvet`); sem nada, responde (`name_empty`) e volta a
perguntar, as vezes que forem precisas. As falas abrem o ecrã através da abertura do nível
(`$> ask_name()`), que a Velvet recebe na lista Game States do Inspector; assim, a Velvet não precisa
de saber que o ecrã existe. O jogo grava no fim desta conversa (sinal `met` da Velvet): sem isso,
uma morte na fase 1 perdia o nome e repetia a conversa.

O ecrã do nome (`scenes/screens/name_entry/`, `NameEntry`) mostra o título, o nome escrito, uma linha que diz
o que está errado e um teclado no ecrã, em grelha QWERTY, com as letras, o hífen, o apóstrofo,
Shift, Space, Delete e Done. O teclado físico escreve a qualquer momento, seja qual for a tecla em
foco; o Backspace apaga e o Enter confirma. No comando, o A carrega na tecla em foco e o B apaga;
mantidos premidos, repetem ao fim de 0,4 s, de 0,08 em 0,08 s (grupo Gamepad repeat). O Shift
liga-se sempre que o nome fica vazio e desliga-se depois de cada carácter, para a primeira letra
sair maiúscula. Não há limite de tempo, e o Esc e o Start abrem a pausa, como no resto do jogo. A
tecla que fechou a fala da Velvet pode ainda estar premida, por isso há duas esperas. A abertura só
abre o ecrã quando o Jump, a ação que avança as falas, está solto, para a repetição da tecla mantida
não escrever no nome. Já aberto, o ecrã só começa a ouvir quando as ações de confirmar e de voltar
(`ui_accept` e `ui_cancel`) estão soltas, para o A do comando não carregar logo na tecla em foco, e
volta a esperar por isso depois de uma pausa.

O ecrã soa e vibra como os menus, com os mesmos sons e impulsos: mover o foco faz o clique da
seleção; escrever um carácter, o espaço ou o Shift faz o clique mais agudo dos interruptores; apagar
faz o som surdo de voltar; o Done faz o golpe de escolher; e uma recusa faz os dois sons surdos do
ecrã dos controlos. Assim, o ecrã não precisou de sons novos. Os movimentos de foco que o próprio ecrã
faz, como ao abrir, ficam calados, tal como apagar quando não há nada escrito. Uma recusa soa uma vez
por cada toque: no comando, a tecla mantida deixa de repetir quando é recusada; no teclado físico, a
repetição do sistema não se pode parar, por isso as repetições da mesma recusa ficam caladas. Sem
isto, uma tecla mantida no limite dos 12 caracteres dava nove recusas só no primeiro segundo, cada uma com o som
e a vibração. Nada depende do som: o campo, a linha da mensagem e o foco mostram o mesmo.

O teclado é do jogo porque o jogo também se joga com comando (ADR 0063) e o Godot 4.7.2 só abre o
teclado virtual do sistema em Android, iOS e Web: a versão para Windows não o tem (documentação do
`DisplayServer`, `FEATURE_VIRTUAL_KEYBOARD` e `virtual_keyboard_show`). Um campo só para o teclado
físico deixaria de fora quem usa comando, e um seletor que roda as letras uma a uma pediria muitos
toques por letra e afastaria as letras acentuadas para o fim de listas longas. Fica um limite: o
teclado do ecrã só tem as 26 letras sem acento, o hífen e o apóstrofo. As letras acentuadas que as
regras aceitam, como em «João» ou «Zoë», só se escrevem com o teclado físico, e com o comando não há
forma de as escrever. Uma tecla de acentos fica para uma tarefa à parte.

As regras estão numa classe sem nós (`NameRules`). Os espaços das pontas saem, e o nome fica com
até 12 caracteres: letras do alfabeto latino (até ao fim do bloco Latin Extended-B, U+024F, o que
cobre as línguas escritas nesse alfabeto), espaços, hífenes e apóstrofos, com pelo menos uma letra.
Os parênteses retos e as chavetas ficam de fora, porque abririam uma etiqueta de formatação ou uma
expressão nas falas que dizem o nome. Recusa-se também o nome de qualquer personagem que fale nos
níveis, em maiúsculas ou minúsculas (hoje Velvet, Asmodeus, Beelzebub, Mammon, Crumb, Chip e Tally,
lidos dos próprios `.dialogue`): o balão reconhece as falas do homem pelo nome, e quem escrevesse
«Velvet» veria as falas dela tratadas como dele. Um nome recusado mostra o motivo e o ecrã espera;
um nome só de hífenes, apóstrofos e espaços tem um motivo próprio, a falta de uma letra, porque os
seus caracteres são permitidos. O Done sem nada é aceite, e é a Velvet quem volta a perguntar.

O ecrã segue o aspeto do balão das falas: uma placa preta com linha dupla clara e os ornamentos do
`dialogue_box.png`, e teclas que são placas pequenas. A tecla em foco inverte-se, com a placa clara e
a letra escura: distingue-se das outras pela claridade e não pela cor, o que também serve a quem não
distingue cores. O Shift ligado ganha um contorno de 6 px. A letra é a dos menus (Cinzel, com a Tinos de reserva). Medido no teste: contraste de 16,6:1 entre a letra e a placa, também na tecla em
foco com o Shift ligado; letra mais pequena com 36 px, num ecrã de 1080 px; os 456 caracteres que as
regras aceitam estão todos desenhados. Os tamanhos das teclas ajustam-se no Inspector (grupo Keys).

O `test_name_rules.gd` verifica as regras, carácter a carácter, o nome sem letras e os nomes das
personagens. O `test_name_entry.gd` verifica o ecrã: abre vazio, ignora a tecla que vem da fala,
escreve com qualquer tecla em foco, diz porque recusa, aceita o vazio, repete só no comando, o Shift,
a pausa, o som de cada ação, a recusa que soa uma vez por toque, o título, a leitura e o desenho de
todas as letras, e que conhece todos os `.dialogue`. O `test_level1_opening.gd` verifica a abertura
com as barras desde o preto e a câmara no plano da abertura, e o homem livre no fim, quando a câmara
volta a ele, com as barras já fora, a
pergunta repetida enquanto não há nome, o nome guardado, dito e
gravado, com a conversa a seguir, o Jump mantido no ecrã, que não salta falas nem apaga o nome, o A
do comando mantido desde o Done, o salto que pára na fala depois do ecrã, e o Continue a meio das
falas do homem, que repete a abertura.

#### Lição do crucifixo

No corredor do tutorial, um cão tapa o caminho, e o homem aprende ali a erguer o crucifixo contra
ele. Ao chegar perto do cão, o homem pára e diz duas falas (cue `dog_blocking` do `lust.dialogue`).
Depois, a faixa dos avisos mostra só a tecla do crucifixo, e o jogo espera, sem limite de tempo, com
o homem parado. Um toque no crucifixo atira o cão 200 px para trás. Um segundo depois, o homem diz a última
fala (`dog_cleared`) e fica livre quando a câmara volta a ser dele. Da primeira à última fala, a
câmara mostra o homem e o cão no mesmo plano, mais perto (ver «Planos de cena», na secção Câmara),
e a faixa esconde-se enquanto ele fala. As barras da conversa entram com a primeira fala e só saem quando ele fica livre, por isso
ficam também durante a espera, e a tecla do crucifixo aparece por cima da barra de baixo. Antes, as
barras ficavam por cima da interface, e a barra de baixo, com 138 px num ecrã de 1080 px, tapava a
faixa, que fica a 40 px do fundo.

O cão vê o homem a 360 px, e o crucifixo só o alcança a 200 px: sem mais nada, o cão atacava antes de
a lição começar. Por isso, a lição impede o cão de reparar no homem até ao fim, e a zona onde o homem
pára fica dentro do alcance do crucifixo. No teste, o homem pára a 197 px do cão. Ficaram de lado
duas alternativas: baixar a visão do cão do tutorial, que prendia o sítio da zona a um valor de
afinação e mudava o cão também fora da lição; e deixar o homem livre à espera de que o cão viesse ao
crucifixo erguido, o que não garantia o momento, porque o crucifixo erguido gasta a carga antes de o
cão chegar (ADR 0084).

Antes da lição, desde o início do nível, o crucifixo fica em baixo e a faixa não mostra o seu
aviso: o primeiro uso é o da lição, e nada o ensina antes. Na barra de alma, a cruz só aparece
depois do primeiro uso (ver «Barra de alma: o que mostra e como reage»). Daí em diante, fica
escurecida (a 40 % do brilho, Blocked Tint no `SoulHud`) sempre que alguma coisa mantém o crucifixo
em baixo: o agarrão ou uma cena de câmara. Escurecida, e não de outra cor, porque o cinzento já diz
que o crucifixo está gasto e a recarregar; a forma não muda, e a cruz escura lê-se como
indisponível. Numa recarga bloqueada, a cruz cinzenta escurece e os segundos ficam como estão. O
`test_soul_hud.gd` verifica que a cruz bloqueada fica escura e não conta como pronta, e que volta a
acender-se ao desbloquear. Premir o crucifixo bloqueado toca o som de recusa da recarga e dá um
pulso à cruz: cresce 15 % à volta do centro e volta, em 0,18 s (Refuse Pulse Scale e Refuse Pulse
Time, no `SoulHud`). Antes, a tecla não tinha resposta nenhuma. Nas conversas (as falas
do homem sozinho, a Asmodeu e o demónio do tutorial) e nas cenas de câmara, o bloqueio é calado: a
tecla não faz som nem pulso, porque aí ninguém espera nada dela, e a recusa ficaria como um erro no
meio da fala. O bloqueio calado ganha a um bloqueio audível ao mesmo tempo, e o último bloqueio de
cada fonte diz se ela é calada. O `test_crucifix_sounds.gd` verifica uma recusa por toque, também
com a tecla mantida, nenhuma com um bloqueio calado, e as regras de cada fonte (calada e depois
audível, calada duas vezes e solta uma); o `test_crucifix_lesson.gd` verifica uma recusa antes da
lição e nenhuma em três toques durante as primeiras e as últimas falas dela; o `test_asmodeus.gd`, o
`test_tutorial_room.gd` e o `test_camera_cutscene.gd` verificam que nenhum toque é recusado nas
conversas da Asmodeu e do demónio do tutorial e numa cena de câmara (cada um fica vermelho se a
chamada deixar de ser calada); o `test_tutorial_room.gd` verifica também que, com o crucifixo
perdido, o demónio do tutorial abre a conversa na mesma; e o `test_soul_hud.gd` verifica o pulso,
que acontece com o crucifixo bloqueado e, desde o playtest de 3/12, também na recarga: antes,
premir durante a recarga só tocava o som, e a barra não respondia (os segundos diziam porquê, mas não
que a tecla tinha sido recebida). Nenhum cão vem
antes deste. Nas posições
do `level1.tscn`, os cães a menos de 3000 px de altura do chão do tutorial começam em x 6792, depois
do fim do tutorial (x 4440), e os 13 de x mais pequeno estão pelo menos 4080 px acima, noutras
fases. A
zona da lição sobe 400 px a partir do chão do corredor, e o salto mais
alto do homem sobe 240 px, por isso não se passa por cima dela. O crucifixo fica em baixo também
durante as falas e livre durante a espera. Uma
tecla premida durante as falas, e mantida depois delas, não ergue nada: tem de ser solta e premida
outra vez. Sem isto, a tecla segurada desde as falas atirava o cão logo que elas acabassem, antes de
o aviso se ler. A lição toca uma vez por partida: no fim, o `GameState` regista o acontecimento
`crucifix_lesson` e o jogo grava, como no fim da abertura, por isso uma morte ou um Continue depois
dela não a repetem, e o crucifixo fica livre desde o início do nível. Não toca sem crucifixo nem sem
o cão, e aí o crucifixo também fica livre. Se o cão desaparecer, ou o crucifixo se perder, enquanto a
lição espera, ela acaba ali, sem registar nada: o crucifixo fica livre, o homem segue quando a câmara
volta a ele e só então o cão, se ainda existir, volta a reparar nele. Solto antes, o cão empurrava o
homem ainda parado durante a volta da câmara (255 px para trás no teste). Em qualquer fim, esta lição
deixa de impedir o cão. No jogo completo, a lição do mapa passa logo a impedir todos os cães até ela
própria acabar (ver "Lição do mapa").

A lição é o nó `Tutorial/CrucifixLesson` do `level1.tscn` (`scenes/levels/crucifix_lesson/`), uma
área de 160 × 400 px. O intervalo entre o arremesso e a última fala é o Cleared Delay, de 1 s, uma
estimativa a confirmar num playtest, para que o voo do cão se veja antes da fala. O código do homem
a falar sozinho (prendê-lo, baixar o crucifixo, pôr as barras, pedir o plano, abrir o balão, tirar
as barras, esperar que a câmara volte e soltá-lo) passou para uma peça que a abertura e a lição
partilham (`SoloTalk`, em `scenes/levels/solo_talk/`). As barras pedem-se à câmara pelo mesmo grupo das conversas
(`talk_watchers`): o `TalkFraming` aceita quem as segure sem balão (`hold_bars` e `release_bars`,
com o nome de quem pede) e mantém-nas enquanto alguém as segurar ou houver conversa. Assim, a espera
entre as duas falas da lição fica com barras, sem um balão aberto. O `test_talk_bars.gd` verifica
estas regras sozinhas: seguras de uma vez, as barras entram nesse frame; de outra forma, deslizam;
ficam enquanto houver quem as segure, e quem as segura duas vezes, ou quem as larga sem as ter
seguras, não muda nada; seguras antes de a câmara estar pronta, como faz a abertura, já aparecem;
uma conversa que acaba não as tira a quem as segura, e quem as larga durante uma conversa também
não; sem barras (Show Bars desligado no Inspector) não aparece nenhuma, e com a opção Cinematic
bars do jogador desligada também não, seguras de uma vez, a deslizar ou antes de a câmara estar
pronta; com Reduce Motion, entram por fade, com a altura toda. O cão passou a poder ser
impedido de reparar no homem (`Demon.keep_from_noticing`). Cada pedido tem um nome, e o cão só volta a
reparar nele quando todos os pedidos acabam.

A lição arranca quando o homem chega a um sítio, possivelmente a meio de um salto, e o salto é a tecla que avança as falas. Por isso, o balão das falas passou a
ignorar, para saltar falas, uma tecla que já estava em baixo quando ele abriu: só conta depois de
solta e premida outra vez. Sem isto, quem entrasse na zona com o salto mantido perdia as duas falas,
e o jogo contava-as como saltadas nos números da partida. A regra vale para todas as conversas,
também para as da Velvet e da Asmodeu.

A lição também conta como feita com o evento do ponto de gravação do tutorial (`tutorial_done`), que
põe o homem 1880 px depois da zona: uma gravação feita antes de a lição existir, ou um salto de fase
de depuração, não têm a marca da lição, e sem esta regra o crucifixo ficava em baixo o resto da
partida. O aviso do crucifixo continua a contar como não passado (`get_shown()`); é a faixa que o
salta até à lição.

O `test_crucifix_lesson.gd` verifica que, antes da lição, o crucifixo não sobe, premido de 4 em 4
frames debaixo do seu aviso e a caminho do cão, e que a faixa nunca mostra o aviso; que o homem pára
junto ao cão, sem que o cão o persiga, e fala preso, com as barras, sem o plano das conversas comuns,
a faixa escondida e o crucifixo em baixo (o plano a dois verifica-o o `test_scene_framing.gd`); que a espera passa dos 10 s com as barras e a faixa só no crucifixo, por cima
delas; que a tecla mantida desde as falas não ergue nada até ser premida outra vez; que um toque
atira o cão e a última fala vem 1 s depois, com o crucifixo outra vez em baixo; que o homem segue
livre quando a câmara volta e as barras saem; que nada toca com a lição já feita, sem crucifixo, sem cão ou com o
crucifixo perdido a caminho, e que o cão fica livre; que o salto mantido ao entrar não salta nenhuma
fala; que o cão desaparecido ou o crucifixo perdido durante a espera soltam o homem, que anda para a
frente quando a câmara volta; e, num jogo
novo, que o crucifixo continua em baixo depois da abertura, que o fim da lição grava e que, depois de
uma morte, ela não volta a tocar.

#### Lição do mapa

Depois da lição do crucifixo, o homem volta a andar, sai da cova que vem a seguir ao cão e, 1050 px
depois da zona dessa lição, pára e diz duas falas (cue `a_maze` do `lust.dialogue`): aquilo parece um
labirinto, e ele tem de encontrar o caminho ou de decorar por onde passou (#431). Com a última fala, saem
as barras, a barra de alma volta ao ecrã, o minimapa aparece pela primeira vez e a faixa dos avisos mostra
só a tecla do mapa. O homem fica parado, sem limite de tempo, até o jogador abrir o mapa grande; quando o
fecha, o homem segue. Como na lição do crucifixo, a tecla aprende-se ao usá-la. A primeira versão tinha
600 px, e num playtest as duas lições pareceram coladas; 1050 px é quase o máximo antes do ponto de
gravação do tutorial, que começa aos 1184 px. Quem passa o sítio a saltar pode gravar ainda no ar: a lição
espera que ele aterre e toca aí.

Até essa fala não há minimapa, e a tecla do mapa não abre nada, tal como a cruz do crucifixo só aparece
no primeiro uso. Ficou de lado mostrar o minimapa com a tecla bloqueada: uma tecla que não responde parece
um erro. O que o homem andou até ali já vem desenhado, porque a descoberta nunca pára. O minimapa entra em
1,2 s (Arrive Time), com o fumo a rodar como na abertura do mapa grande. Uma lição que acaba sem tocar
entrega o mapa na mesma.

Desde o fim da lição do crucifixo até ao fim desta, nenhum cão repara no homem
(`Demon.keep_from_noticing`): durante a lição ele está parado e sem defesa, e no troço entre as duas um
cão em perseguição chegava com ele à conversa. Por isso, o cão atirado na lição do crucifixo não volta
a atacar nesse troço. O crucifixo fica em baixo enquanto o homem está preso. No fim, o `GameState`
regista o acontecimento `map_lesson` e o jogo grava, por isso não se repete.

A lição não toca em gravações que já passaram o tutorial (`tutorial_done`), num nível sem mapa nem
quando o mapa não tem tecla no teclado, o que acontece com umas opções antigas em que todas as teclas
dele já estavam ocupadas. Se o mapa perder a tecla durante a espera, por uma troca de perfil na pausa, a
lição acaba ali sem registar nada e o homem segue. Sem estas regras, o jogador ficava preso.

A lição é uma cena (`scenes/levels/map_lesson/`) que o `main.gd` junta ao nível que tiver uma lição do
crucifixo, e não um nó do `level1.tscn`. Precisa do mapa grande, que é da cena principal, e assim o
nível não tem de o conhecer; em troca, o nível aberto sozinho no editor não a mostra. Usa a mesma peça
do homem a falar sozinho (`SoloTalk`) e tem uma faixa de avisos sua, para não disputar a do tutorial.

| Valor | Onde | Agora |
|---|---|---|
| Distância entre as duas lições | `MapLesson`, no `map_lesson.tscn` (Walk First) | 1050 px |
| Tempo que o minimapa leva a aparecer pela primeira vez | `Minimap`, no `minimap.tscn` (Arrive Time) | 1,2 s |
| Texto da faixa, falas | o mesmo (Caption, Cue) | «Press to open the map.», `a_maze` |

O `test_map_lesson.gd` verifica, com a cena principal, que nada toca antes da lição do crucifixo; que,
feita essa, ele fala no sítio certo sem nenhum cão atrás; que até ao fim das falas não há minimapa nem o
mapa abre, e que depois o minimapa entra sem saltos, já com o caminho andado; que,
10 s depois, ele continua à espera, só com a tecla do mapa na faixa; que fechar o mapa o solta, grava
e deixa os cães reparar outra vez; que uma morte não a repete; que a pausa e a saída para o menu
funcionam a meio; que, sem tecla para o mapa ou depois do tutorial, ela não toca; e que a tecla perdida
durante a espera, ou a gravação do tutorial alcançada antes dela, a acabam e libertam os cães.

#### Barra de alma: o que mostra e como reage

No início da partida, a barra de alma mostra só a vida (#356). A cruz do crucifixo aparece no
primeiro uso, e as setas de troca só quando há dois poderes para trocar (`count_powers()` do
`GameState`, a partir de 2); como a troca de poderes ainda não existe, no nível 1 as setas nunca
aparecem. O primeiro uso fica no `GameState` como o acontecimento `crucifix_raised`, que o
`level.gd` marca quando o crucifixo sobe, e a gravação guarda-o: depois de uma morte ou de um
Continue, a cruz já está lá. A cruz também aparece logo numa partida que já passou a lição
(`crucifix_lesson` ou `tutorial_done`), como uma gravação de antes desta versão ou o salto de fase
da depuração (Cross Shown After, no `SoulHud`). A barra só lê os acontecimentos, porque a interface
não altera o estado do jogo.

O primeiro uso acontece sempre na lição do crucifixo, e a lição esconde a barra desde que o homem
entra na zona dela, junto ao cão, até ao fim, com o mesmo esconder por nome da abertura do nível. Por isso, a entrada da cruz
espera pelo fim do fade de 0,5 s: a cruz cresce de zero até 1,2 vezes o seu tamanho e volta, em
0,3 s, com uma luz dourada atrás (abaixo). Feita durante o fade ou com a barra escondida, a entrada
não se via.

Gasta, a cruz fica a preto e branco. É a cruz dourada com um shader de dessaturação
(`desaturate.gdshader`, com os pesos de luminância 0,299, 0,587 e 0,114), em vez da segunda imagem,
`cross_spent.png`, que deixou de ser usada. Assim, a forma e o lugar são os mesmos nos dois estados,
e a cor pode voltar aos poucos. Os segundos da recarga ficam centrados no desenho da cruz e não no
centro da imagem, porque o desenho não está centrado nela: ocupa x 26 a 266 e y 15 a 261 da imagem
de 300 × 300 px, com o centro em (146, 138) (Cross Centre). Antes, o centro dos segundos ficava
12 px abaixo do centro do desenho, num ecrã de 1920 × 1080.

| Acontecimento | Reação | Com Reduce motion |
|---|---|---|
| Dano | a barra brilha (a 1,8 vezes, de volta em 0,12 s); uma barra clara fica na largura de antes durante 0,4 s e desce até à nova em 0,4 s; a barra de alma desloca-se 5 px para a direita, 2,5 px para a esquerda e volta, em 0,15 s; 4 brasas sobem do pedaço perdido e apagam-se em 0,6 s; enquanto a barra clara desce, a ponta dela arde, dentada, com uma borda quase branca por fora e uma faixa azul quase preta por dentro, que mudam continuamente; um golpe que só tira SP extra (o pedaço laranja do estômago) não mexe na barra: fica só o deslocamento, e uma barra clara que já esteja a arder continua | ficam o brilho e a barra clara, que desce sem arder; no golpe que só tira SP extra, nada |
| SP baixo (25 SP ou menos) | a barra passa a um azul mais escuro (`#1a86a6`) e o brilho desce 8 % e volta, uma vez por segundo | fica a cor |
| Em repouso | dentro do enchimento, uma faixa um pouco mais clara em cima, com a fronteira a mexer e a correr devagar para a direita; de 4 em 4 s, um brilho inclinado atravessa o enchimento em 1,3 s | a faixa fica parada, sem o brilho |
| Regeneração | a ponta brilha por dentro do enchimento, com uma força que segue a taxa; o trecho ganho nos últimos 0,3 s fica mais claro, mais perto da ponta; sobem 10 faíscas da ponta; o brilho do repouso apaga-se em 0,25 s e volta quando a regeneração pára | a ponta fica com um brilho fixo, sem faíscas nem trecho mais claro |
| SP cheio outra vez | um reflexo de 20 px atravessa a barra em 0,3 s, e 10 partículas claras saltam da ponta direita e sobem, como as brasas e as faíscas | a barra brilha, como no dano |
| Primeiro uso | a cruz cresce de zero até 1,2 vezes e volta, em 0,3 s; atrás dela, uma luz dourada com raios sobe em 0,15 s, fica 0,4 s e apaga-se em 0,5 s | a cruz aparece pela opacidade, em 0,3 s, com a mesma luz e os raios parados |
| Fim da recarga | a cor volta à cruz em 0,25 s; a cruz cresce até 1,2 vezes e volta, em 0,22 s, com a mesma luz a 45 %, que fica 0,15 s | a cor volta, com a luz e os raios parados |
| Recusa (bloqueado ou na recarga) | a cruz cresce 15 % e volta, em 0,18 s | a cruz brilha (a 1,6 vezes, de volta em 0,18 s) |
| Últimos 3 s da recarga | cada número novo entra a 1,3 vezes o tamanho e encolhe em 0,2 s | os números mudam sem crescer |
| Sempre | a aura anima a 12 fps | a aura fica no primeiro desenho |

Os valores da barra estão no nó `BarFeedback` da cena da barra (grupos Hit, Low e Full), e os da
cruz no `SoulHud` (grupos Power e Cross light). Com Fewer particles, as partículas passam a metade, 2 brasas no dano,
5 faíscas na regeneração e 5 na ponta quando a barra enche. Cada reação guarda um sinal parado (a cor, a barra clara, o brilho ou os números; a
recusa e o fim da recarga têm também som), por isso o Reduce motion tira o movimento sem tirar a
informação. O pulso do SP baixo
repete-se enquanto o SP estiver baixo e pode passar dos 5 s; o critério 2.2.2 das WCAG 2.2 pede uma
forma de o parar, e aqui é o Reduce motion. O pulso também não conta como clarão: a luminância
relativa da barra do SP baixo desce de 0,200 para 0,167, menos do que a variação de 0,1 a partir da
qual o critério 2.3.1 conta um clarão, e uma vez por segundo, abaixo do limite de três
([Understanding 2.3.1](https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html)).
Os brilhos (no dano, no SP cheio com Reduce motion e na recusa com Reduce motion) ficam no máximo
um a cada 0,4 s, contados em conjunto (Hit Gap, no `BarFeedback`, que o Inspector não deixa baixar
de 0,34 s), por isso nunca passam de três por segundo, nem numa perda contínua de SP, como as silvas
ou o vómito, que tiram SP em cada frame. No mesmo intervalo ficam o solavanco e as partículas do
dano; a barra clara acompanha a perda em todos os frames. Antes desta regra, uma perda contínua
reiniciava as reações 60 vezes por segundo: a barra ficava deslocada e acesa enquanto a perda
durasse. Os brilhos ficam também numa área pequena, com 262 × 14 px num ecrã de 1920 × 1080, muito
abaixo da área a partir da qual o mesmo critério conta clarões (um quarto de um campo de visão de
10°, que as WCAG dão como 341 × 256 px num ecrã de 1024 × 768). As partículas são nós
da cena, disparados de novo a cada acontecimento (`restart()`), sem criar nada durante o jogo, e
param na pausa, como a barra clara.

A faixa do repouso e o brilho da ponta vêm de um shader no enchimento (`soul_bar_ink.gdshader`), sem
textura nova: o ruído é calculado no próprio shader. O tempo contava-se em passos de 12 por segundo,
como a aura; depois do playtest da demo de 5/12, em que as animações em passos se liam como saltos, a
fronteira passou a mexer-se em todos os frames. A faixa fica sempre 7 % mais clara do que o resto do enchimento, em
luminância, qualquer que seja a cor da barra (Band Lift, no material do `BarFill`). Medida na
imagem com o `shoot_soul_bar.gd`, a diferença máxima foi de 6,9 % no ciano e de 6,7 % no laranja do
SP baixo de então, abaixo dos 10 % decididos para a faixa não competir com o valor, e de 6,4 % no azul
do SP baixo, com o Reduce motion. De 4 em 4 s (Sweep Period), um brilho inclinado (Sweep Slant 0,6),
com 90 px de arte para cada lado da linha central (Sweep Width), 180 px no total, atravessa o
enchimento da esquerda para a direita em 1,3 s (Sweep Travel). Clareia o enchimento 10 % (Sweep Lift)
e, onde passa sobre a faixa, que já é mais clara, chega a 17,9 % acima do resto, medido em 24
capturas ao longo de 4 s. Fica acima do limite de 10 % usado para a faixa em repouso, por decisão
de 12/12, tomada sobre as capturas: com cerca de 17 %, o brilho lê-se a passar.
Os 3600 s ao fim dos quais o tempo do motor volta a zero são um múltiplo do período, por isso nenhuma
passagem é cortada a meio. A fervura da faixa não tem esse cuidado: quando o tempo volta a zero, a
fronteira muda de forma num só frame, até cerca de 2 px num ecrã de 1920 × 1080, uma vez por hora
de jogo. Ficou assim porque o salto é pequeno e raro; evitá-lo pedia uma deriva e um ruído com
período de 3600 s. Enquanto a ponta brilha, na regeneração, o brilho apaga-se em 0,25 s (Sweep
Fade Time, no `BarInk`) e volta quando ela pára; com o Reduce motion, não aparece. A ponta da barra não muda
de forma, por isso o valor lê-se como antes. O script `soul_bar_ink.gd` (nó `BarInk`, grupo Gain)
guarda a largura da barra nos últimos 0,3 s, uma por passo de física, para saber onde começa o
trecho ganho, e deixa de correr quando a barra está parada. Custo medido com o
`measure_soul_bar.gd` (janela de 1920 × 1080, três rondas de 600 frames por estado, a mesma
máquina): a barra visível custa cerca de 0,03 ms de CPU e 0,03 ms de GPU de render acima da barra
escondida, antes e depois desta mudança, com as diferenças dentro da variação entre rondas. As draw
calls passam de 3 para 4 em repouso, porque o enchimento, com material próprio, passa a ser
desenhado à parte, e para 5 a regenerar, com as faíscas. Com a barra clara a arder, a barra custa
até mais 0,03 ms de CPU e até 0,02 ms de GPU de render do que parada, com 6 draw calls: a barra
clara, com o material da queima, e as brasas desenham-se à parte. Depois de a queima passar a
receber a ponta do enchimento (abaixo), a mesma medida deu até mais 0,01 ms de CPU e de GPU. Com o brilho que passa, a paleta azul e as
partículas em todos os frames (12/12), a barra visível custa 0,016 a 0,028 ms de CPU e 0,016 a
0,035 ms de GPU de render acima da escondida (médias de três rondas por estado), contra 0,017 a
0,024 ms e 0,017 a 0,026 ms antes; as diferenças, até 0,011 ms, ficam abaixo da variação da barra
escondida entre rondas (0,017 ms), e as draw calls não mudam. Com a luz da cruz acesa no pico do
primeiro uso, na mesma medida, a barra custa entre 0,006 ms a menos e 0,008 ms a mais de CPU e entre
0,012 ms a menos e 0,015 ms a mais de GPU de render do que parada (três rondas), dentro da variação
entre rondas, com mais uma draw call (5 em vez de 4). Os shaders e as partículas entram no
pré-aquecimento, e a luz da cruz também está na lista. Na medida a frio do `measure_shader_warmup.gd`,
o primeiro uso da cruz não compilou nenhum shader. O pior frame da fase da barra foi de 13,2 ms numa
corrida em que a barra ficou escondida (opacidade 0) e de 9,9 ms numa em que se viu, contra 12,5 ms
na versão anterior, também com a barra escondida, medida na mesma sessão e pelo mesmo método. Todos
ficam abaixo dos 16,7 ms de um frame a 60 fps. A medida passou depois a acender também a luz da cruz,
com o sinal de o crucifixo estar pronto. Nas duas corridas de 12/12 a luz acendeu e a fase não
compilou nada (pior frame de 12,3 ms nas duas), mas a barra ficou escondida, e a luz, filha da arte
da barra, não se viu. Por isso a medida ainda não prova que a luz não compila: isso só se apoia em ela
estar na lista do pré-aquecimento. O `shoot_soul_bar.gd` guarda também uma folha com 18 capturas da barra em
sequência (repouso, regeneração, cheio, dano e queima, SP baixo, dano com o SP baixo e Reduce
motion) e outra com a ponta da barra clara ampliada 8 vezes nos seis tiros dos danos, para rever o
efeito, e conta os píxeis da ponta que arde encostados ao enchimento e à barra vazia (abaixo). As
variáveis de ambiente `SHOOT_LOW_COLOR` e `SHOOT_RIM_COLOR` trocam a cor do SP baixo e a da faixa
escura, para comparar paletas sem mudar a cena.

A queima da barra clara é outro shader (`soul_bar_burn.gdshader`), com o mesmo ruído, que os dois
partilham (`value_noise.gdshaderinc`). O `BarFeedback` só lhe dá o material durante a descida (Trail
Burn), por isso a barra clara parada, em repouso ou durante os 0,4 s em que mostra o que se perdeu,
desenha-se como antes. Antes, o dano lançava 16 quadrados ciano que caíam com gravidade; passaram a
4 brasas que sobem. As partículas da barra passaram a discos de borda dura, de uma textura
gerada na própria cena, sem ficheiro de imagem. Mexiam-se a 12 fps (Fixed FPS), como a aura, para
acompanharem o desenho à mão da moldura; depois do playtest da demo de 5/12, passaram a mexer-se em
todos os frames, como a fervura da faixa e da queima.

Desde 12/12, depois do playtest da demo, a barra é só azul: o ciano do enchimento (`#2ee6df`) fica, e
o vermelho, o laranja e o amarelo deram lugar a azuis mais claros ou mais escuros, no SP baixo
(`#1a86a6`), na barra clara (`#cdeeff`), nas brasas (de `#e8fbff` a `#2e99d9`) e na ponta que arde.
O pedaço do SP extra, depois do fim da barra (`ExtraBar`, do estômago), mantém o laranja
(`#ff8949`) e ficou fora desta mudança. As faíscas e as partículas da ponta desenham-se por cima
dele, para não desaparecerem por baixo quando a barra enche com SP extra.
Esta tem, de fora para dentro, uma borda quase branca (Core Color, `#e8fbff`) e uma faixa azul quase
preta (Rim Color, `#010f18`), no material Trail Burn, pela ordem de um papel a arder: a linha
incandescente, o carvão e o papel. A faixa escura separa a ponta do enchimento pela luminância, e não
só pela cor: 4,01:1 contra o azul do SP baixo no ponto mais escuro do pulso, 4,62:1 sem o pulso e
12,5:1 contra o ciano. Fica a 15,9:1 da barra clara e a 18,2:1 da borda clara, que fica a 19,7:1
do fundo preto. O alvo de 3:1 foi tirado do critério 1.4.11 das WCAG, que o pede aos gráficos
necessários para perceber o conteúdo
([Understanding 1.4.11](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html)): a
queima é decorativa, mas a ponta do enchimento diz quanto SP resta.

Para a borda clara nunca tocar no enchimento, o `BarFeedback` passa ao material a ponta do
enchimento (Fill Edge) sempre que o enchimento muda de largura, e o shader só desenha a borda clara
a mais de uma largura da faixa (Rim Width) dessa ponta. Nos últimos píxeis de cada descida, a borda
clara encolhe primeiro, e a faixa escura fica sempre entre ela e o enchimento. Sem isso, nesses
píxeis, a borda clara tocaria no enchimento, a 1,46:1 do ciano e a 3,93:1 do azul do SP baixo. A barra
clara, essa, toca no enchimento a 1,28:1 do ciano e a 3,45:1 do azul do SP baixo, nos 0,4 s parados e,
durante a descida, nas linhas em que passa da faixa escura: separa-se dele só pela cor, como antes
da queima. A borda clara é uma linha fina colada à ponta, que muda continuamente e fazia a ponta do
enchimento parecer mexer-se; a barra clara é um bloco parado. O
`shoot_soul_bar.gd` conta os píxeis em todos os frames de duas descidas, um dano de 30 SP com o
ciano e um de 10 SP com o SP baixo: antes desta regra, 0 e 47 px da borda encostados ao
enchimento, o mais próximo a 0,5 px; depois, nenhum, o mais próximo a 3,2 px, e também nenhum com a
paleta azul (o mais próximo a 3,2 e a 3,5 px). Como as brasas nascem com a cor da borda clara, a
contagem, que separa os píxeis pela cor, esconde-as durante as descidas. A faixa escura fica a 1,08:1
do preto da barra vazia e confunde-se com ele onde lhe toca (8 e 31 px nas mesmas duas descidas, numa
execução). Aí, as duas cores são o que já não é barra, e a
fronteira que se lê continua a ser a da ponta do enchimento com a faixa escura.

A primeira versão tinha a faixa laranja, a 1,14:1 do laranja do SP baixo: num dano com o SP baixo, nos
últimos píxeis de cada descida, a ponta confundia-se com o enchimento. A ponta que arde
também não conta como clarão: ocupa cerca de 9 × 14 px num ecrã de 1920 × 1080, muito abaixo da área
do critério 2.3.1 referida acima. Ligar o Reduce motion a meio de uma descida apaga a queima no mesmo
frame, também com o jogo em pausa, e desligá-lo antes do fim acende-a de novo. Na pausa, a barra
clara pára, mas a ponta continua a mudar, como a aura, porque o shader conta o tempo do motor, que
não pára na pausa. Pelas contas (as larguras do material vezes a escala da arte), a borda clara
tem cerca de 1,5 px e a faixa escura 2,5 px num ecrã de 1920 × 1080, e 1 px e 1,7 px numa janela de
1280 × 720. As capturas são só a 1920 × 1080.

A luz da cruz é um shader (`cross_light.gdshader`) num retângulo de 420 × 420 px de arte atrás da
cruz (`CrossLight`, no `SoulHud`), somado ao cenário, com os raios da luz do menu
principal: a conta dos raios passou do `god_rays.gdshader` para um ficheiro que os dois partilham
(`light_rays.gdshaderinc`), com as mesmas operações no menu. A luz é mais forte no centro e apaga-se
antes da borda do retângulo, e os raios mexem-se devagar. É o primeiro nó da arte da barra, por isso
tudo o resto se desenha por cima: a barra, a moldura, as setas com as teclas de troca e a cruz não
mudam de cor nem de contraste com a luz acesa. Desenhada depois delas, somava-se à parte vazia da
barra e às teclas, e os contrastes medidos acima deixavam de valer durante a luz. Substituiu as 12 partículas douradas da
entrada e do fim da recarga (`PowerRing`), que no playtest da demo de 5/12 se liam como quadrados
amarelos. Um Tween sobe e desce a força da luz (Strength); fora disso, o nó fica escondido e não se
desenha. Com o Reduce motion, a luz acende-se com os raios parados, porque é o sinal de a cruz estar
pronta; a opção Flashes multiplica-lhe a força e, a 0, a luz não aparece. As duas opções leem-se ao
acender: mudadas com a luz acesa, só valem na luz seguinte, no máximo 1,05 s depois, e as faíscas da
regeneração que já estão no ar acabam de subir (até 0,7 s). Acende-se uma vez no
primeiro uso e uma no fim de cada recarga, muito abaixo de três clarões por segundo. Um pedido mais
fraco não corta uma luz mais forte enquanto ela sobe ou se mantém: se a recarga acabar durante a luz
do primeiro uso, esta chega ao fim inteira. Os tempos e as
forças estão no `SoulHud`, grupo Cross light (Reveal Light Peak 1, Ready Light Peak 0,45, Light Rise
Time 0,15 s, Reveal Light Hold 0,4 s, Ready Light Hold 0,15 s, Light Fall Time 0,5 s); a cor, os
raios e o alcance, no material do `CrossLight`. O `shoot_hud_motion.gd` corre com janela e não
verifica resultados: mostra a barra num fundo escuro, espera 5 s e sobe o crucifixo pela primeira
vez, o que revela a cruz com a luz. Corre-se com `--write-movie`, para gravar o brilho que passa e a
luz da cruz. O `test_soul_hud_light_and_extra.gd` verifica a ordem de desenho (a luz antes da barra,
das setas e da cruz; as partículas da ponta depois do SP extra), o golpe que só tira SP extra, a luz
do primeiro uso com a recarga a acabar a meio, dois fins de recarga seguidos, a luz com a barra
escondida, os raios parados com o Reduce motion e a ausência de luz sem crucifixo.

A aura continua a mudar de desenho a 12 fps: são 8 desenhos feitos à mão, e passá-la a contínua
pedia uma transição entre desenhos, que os misturaria. Fica como a única animação em passos da
barra, com o ritmo da moldura desenhada.

Ficaram fora desta versão uma vinheta nos cantos do ecrã com o SP baixo e a barra a desvanecer
quando nada muda. A arte nova da barra é decisão do grupo.

O `test_soul_hud_reveal.gd` verifica que, antes do primeiro uso, só a barra se vê, sem cruz, sem o
marcador e sem setas; que a cruz aparece no primeiro uso, cresce e volta ao seu tamanho; que um uso
de antes mostra a cruz logo, sem crescer, e uma partida que já passou a lição também; que um uso
com a barra escondida espera pelo fim do fade; que, com Reduce motion, a cruz entra pela opacidade
sem mudar de tamanho; que a cruz desenha a imagem posta em Cross Ready; e que as setas só aparecem
com dois poderes, também numa barra nova; que o primeiro uso acende a luz atrás da cruz e a apaga,
com os raios parados no Reduce motion; e que a opção Flashes a metade dá metade da força e, a 0,
nenhuma luz. O `test_soul_hud_reactions.gd` verifica as outras linhas
da tabela, com e sem Reduce motion (no fim da recarga, a luz a 45 %), o pulso que pára quando o Reduce motion se liga a meio, a barra
clara parada na pausa, os segundos centrados no desenho a menos de 1 px, as partículas a metade e,
num segundo de perda contínua, entre dois e três brilhos, com a barra de volta ao lugar entre os
solavancos. O `test_soul_bar_ink.gd` verifica que o enchimento tem a sua própria cópia do material
do shader e que, em repouso, nada brilha e o script da barra dorme; que o brilho da ponta segue a
taxa de regeneração; o comprimento do trecho mais claro; que um dano apaga o brilho e as faíscas no
mesmo frame; a explosão na ponta e o assentar ao encher; que, depois de um dano, as brasas sobem e
a barra clara fica lisa enquanto parada e arde só enquanto desce; que a faixa escura fica a pelo
menos 3:1 do enchimento, ciano ou azul do SP baixo, da barra clara e da borda clara, e a borda clara do
fundo preto; que a queima recebe a ponta do enchimento depois de um dano e de uma cura a meio da
descida; que um dano a meio da descida a apaga no mesmo frame e a acende de
novo depois dos 0,4 s parados; que uma pausa a meio da descida segura a barra clara, ainda a arder;
que o Reduce motion ligado a meio da descida, com o jogo a correr ou em pausa, apaga a queima no
mesmo frame, e desligado a acende de novo; que as faíscas mudam de cor quando a regeneração passa o
limite do SP baixo; que mudar o Gained Time durante o jogo (no separador Remote) muda o comprimento do
trecho mais claro; que as partículas da barra são discos de borda dura, movidos em todos os frames;
que o brilho do repouso dá um número inteiro de passagens até o tempo do motor voltar a zero, se
apaga enquanto a ponta brilha e volta com a barra cheia; e as
linhas do Reduce motion, em que a barra clara não arde, e do Fewer particles. O `test_lesson_hides_hud.gd` joga a lição do nível 1 e
verifica que a opacidade da barra fica a 0 do início ao fim dela e que, depois, a barra volta com a
cruz no seu tamanho.

#### Minimapa e mapa grande: o que mostram e como se descobrem

No canto superior direito, o minimapa mostra o contorno dos caminhos que o homem já descobriu, com
ele sempre ao centro (#431). Não tem moldura nem fundo: atrás fica o próprio nível, desfocado e
escurecido, que se desfaz até nada antes da borda. As plataformas não se desenham, porque o mapa
serve para saber por onde se vai e não onde se salta. O contador de moedas desceu de 32 para 244 px
do topo, para ficar por baixo dele.

O desenho vem das pedras de cada nível: o `RockMap` lê o `TileMapLayer` e diz que células são rocha,
e nenhum mapa é feito à mão. Um nível sem `TileMapLayer` não tem minimapa, e passa a tê-lo quando as
pedras passarem a tiles, sem alterar o código.

**Descoberta.** O `MapDiscovery` guarda, por célula, a distância mais curta a que o homem já esteve
dela, medida pelo espaço aberto e não em linha reta: do outro lado de uma parede, nada aparece. Um
passo direito custa 5 e um diagonal 7, que aproxima a distância real com números inteiros (a razão é
1,4, e a raiz de 2 é 1,414), e um diagonal não passa entre duas pedras que se tocam no canto. O
alcance é de 16 células (Reach), e as últimas 7 vão apagando (Fade). Como a distância guardada só
diminui, o que foi visto nunca se perde. Ao entrar numa célula nova, só se percorrem as células cuja
distância melhora, em vez das 142 113 da grelha do nível 1 (373 × 381). Um portão fechado não trava a
descoberta, porque não é feito de tiles.

**Memória.** O `LevelMaps` guarda um mapa por nível, fora do `GameState`, porque uma morte repõe o
`GameState` e o mapa tem de lhe sobreviver. Vai no ficheiro das estatísticas da partida (ver
"Gravação do jogo"), comprimido com FastLZ. Cada mapa leva a origem e o tamanho da sua grelha: se o
nível mudar de tamanho numa versão nova, o mapa antigo é ignorado e o nível começa por descobrir, sem
erro. Uma célula que entretanto passou a rocha deixa de contar como vista. Se o nível mudar sem mudar
de tamanho, como uma passagem que se abre, uma marca das pedras guardada com o mapa dá pela diferença,
e as distâncias voltam a espalhar-se a partir do que ele já viu.

**Desenho.** O mapa é uma textura com um texel por célula: um canal diz se está aberta, o outro
quanto já se vê. O que o homem descobre entra aos poucos (Reveal Speed, 5 por segundo), e ao abrir o
nível o que ele já sabia aparece logo inteiro. O `cave_map.gdshader` tira dela o contorno: pesa as 16
células à volta de cada píxel com uma B-spline cúbica, que arredonda os degraus dos tiles, e divide o
valor pela sua inclinação, para a linha ter a mesma grossura em todo o lado. No mesmo retângulo, o
shader desfoca o ecrã com 40 amostras em espiral, escurece-o e junta-lhe o fumo. O contorno
desenha-se no shader, e não como linhas, porque assim o custo não cresce com o que já foi descoberto.

O fumo muda de forma em vez de deslizar, como o do menu: as camadas de ruído que o fazem sobem a
velocidades e em direções diferentes, e a orla rasgada do mapa mexe-se com elas. Com o mapa a abrir ou
a fechar, a volta é mais rápida (Opening Swirl, 0,8 voltas a somar ao longo do caminho), para o fumo
parecer empurrado pelo mapa que cresce. Entre duas imagens a meio segundo uma da outra, no corredor do
início do nível 1, 19 a 25 % dos píxeis do mapa grande mudam mais de 4 níveis em 255, e 13 a 16 % dos
do disco do minimapa. No minimapa, um fumo mais fraco (Smoke 0,34) e com rolos maiores (Curl Size
130 px) mudava só 2 %, e a olho parecia parado.

**Ícones.** Sobre o contorno ficam os portões (fechado ou aberto), as estátuas que os abrem (apagada
ou acesa), os pontos de gravação (`SavePoint`) a que ele já chegou, a Velvet e a tenda da Asmodeu. A
gravação que o modo Easy faz ao passar um portão não tem ícone próprio. Cada um só
aparece quando o homem já viu o sítio onde está, e vem dos nós do próprio nível (`MapMarks`): pôr um
portão num nível basta para ele entrar no mapa. Quando um portão abre ou uma estátua se acende, o
ícone velho apaga-se e o novo aparece no mesmo lugar, em 0,5 s. Os desenhos são polígonos em ficheiros
`.tres` (pasta `icons/`), com contorno preto, e por isso mantêm-se nítidos em qualquer tamanho.

**Inimigos.** Cada cão que o homem vê é um ponto vermelho; quando deixa de o ver, o ponto some. O
`MapEnemies` usa a opacidade que o `SightReveal` já dá ao cão, pelo que o ponto aparece e some com ele,
e só conta cães dentro do ecrã, também com a opção Show hidden dangers ligada. Os espinhos também têm
`SightReveal`, mas ficam de fora, porque não são inimigos. O ponto é o único círculo liso do mapa:
distingue-se pela forma, e não só pelo vermelho, para quem não distingue bem as cores. Os imps e o
Glutton não têm `SightReveal` e ainda não aparecem.

**Mapa grande.** O M (Back / View ou o touchpad, no comando) pára o jogo e abre o mapa. Não é um
segundo mapa: é o minimapa, que cresce e desliza do canto até ao centro, com o raio, a célula, a
linha, o desfoque e o fumo a passarem dos valores pequenos para os grandes (Big Look, no
`minimap.tscn`), sem trocar de imagem. Ao fechar, faz o caminho inverso. O movimento é o de uma mola
amortecida com solução exata (`map_spring.gd`), igual a 30, 60 e 144 fps; fechar a meio da abertura
aproveita a posição e a velocidade que o mapa leva, sem salto. Fecha-se com a mesma tecla, com o Esc,
o B ou o Start, e o jogo retoma um pouco antes de o mapa chegar ao canto (Resume At). A dica Back mostra
a tecla do mapa e a de voltar atrás dos outros menus, Esc ou B (#447). As teclas de
andar deslocam o mapa, até ao limite do que já foi descoberto; uma direção que já vinha premida ao
abrir só conta depois de largada. Ao fechar, uma direção ainda premida põe o homem logo a andar. A
legenda só mostra os ícones que se veem a mais de metade da opacidade (Named From), para não anunciar
o que o homem ainda mal viu, e os botões desenhados são os do perfil e do comando em uso.

Com o jogo parado, o vento e o fogo que o homem já ouvia continuam, 10 dB mais baixos (Ambience Hush). O
volume desce e sobe com o próprio movimento do mapa, para não haver corte. O resto do nível cala-se:
trovões, estalidos, cães e passos dizem que algo acontece, e com o jogo parado nada acontece. A descida
soma-se ao volume escolhido nas opções, no bus Ambience, sem o alterar. No menu de pausa pára tudo. Se a
janela perder o foco com o mapa aberto, o vento e o fogo continuam baixos, salvo com a opção do som em
segundo plano desligada.

Para o mapa grande, o shader lê o ecrã numa versão reduzida (mipmap, Blur Level 3,5), porque as 40
amostras espalhadas por um raio maior deixavam grão à volta das zonas claras. O minimapa usa o nível
0, e o seu desfoque não mudou.

O mapa não abre antes da lição do mapa, na pausa, numa cena de câmara, numa conversa, na passagem de fase, com o homem morto
nem enquanto o minimapa está escondido. Se a janela perder o foco com o mapa aberto e não o recuperar
até ele se fechar, o jogo não retoma sozinho: fica no menu de pausa (opção Pause when unfocused). Com Reduce
motion, o mapa não viaja: o pequeno apaga-se no canto e o grande aparece no centro, em 0,35 s.

**Custo.** Medido com o `measure_minimap.gd`, no nível 1, no Godot 4.8 e com a RTX 5090 Laptop, em três
execuções, já com os ícones, os pontos e o mapa grande (medianas de 25 rondas de 100 frames, cada ronda
comparada com a mesma sem minimapa ou, no mapa grande, com o jogo parado). As quatro primeiras linhas
são de 16/12, com o fumo em movimento; as outras, que não dependem dele, são de 15/12:

| Medida | Resultado |
|---|---|
| Frame com o minimapa, a mais do que sem ele | 0,18 a 0,64 ms, num frame de 6 a 12 ms |
| Desse custo, render no GPU | 0,14 a 0,34 ms |
| Frame com o mapa grande a abrir, a mais do que o jogo parado | 0,52 a 0,58 ms, num frame de 5 a 8 ms |
| Frame com o mapa grande aberto, a mais do que o jogo parado | 0,24 a 0,37 ms |
| Célula nova que o homem pisa | 27 a 50 µs em média, 0,32 ms no pior caso |
| Frame em que o mapa está a aparecer | 67 a 104 µs em média, 2,7 ms no pior caso |
| Ler as pedras, ao entrar no nível | 76 a 95 ms |
| Abrir o mapa outra vez depois de uma morte | 26 a 38 ms |
| Escrever o ficheiro da partida com o nível 1 todo andado (35 361 células) | 2,8 a 4,0 ms, em vez de 1,2 a 1,7 ms sem o mapa; 58 KB |

Antes dos ícones e do mapa grande, o minimapa somava 0,04 a 0,37 ms por frame, e abri-lo depois de uma
morte levava 11 a 17 ms. O frame continua muito abaixo dos 16,6 ms, por isso o desfoque manteve-se.
Falta medir na 4.7.2, a versão do projeto, e numa placa gráfica fraca. A leitura das pedras e a
reabertura depois de uma morte acontecem com o ecrã a preto. Como uma
morte monta o mesmo nível outra vez, o `LevelMap` guarda a última leitura e só a repete se os tiles
forem outros; antes disso, cada morte pagava os 126 ms.

O minimapa usa a opacidade da barra de alma: esconde-se com ela na abertura do nível, na lição do
crucifixo e nas conversas. Num jogo novo, só aparece na lição do mapa. Pára na pausa. Com Reduce motion
ligado, ou Background Motion desligado, o fumo fica parado; o mapa continua a seguir o homem, porque é
informação.

| Valor | Onde | Agora |
|---|---|---|
| Alcance da descoberta, fim a apagar, rapidez com que aparece | `LevelMap`, no `main.tscn` (Reach, Fade, Reveal Speed) | 16 células, 7 células, 5 por segundo |
| Raio do mapa, zona em que as linhas se apagam, tamanho de uma célula | material do `Cave`, no `minimap.tscn` (Radius, Radius Fade, Cell Size) | 96 px, 58 px, 4,4 px |
| Grossura da linha, força do interior dos caminhos | o mesmo (Line Width, Fill Alpha) | 1,8 px, 0,15 |
| Desfoque, escurecimento | o mesmo (Blur, Veil) | 12 px, 0,66 |
| Fumo: força, tamanho dos rolos | o mesmo (Smoke, Curl Size) | 0,55 e 90 px (0,65 e 430 px no mapa grande) |
| Movimento do fumo: minimapa, mapa grande, e a mais ao abrir e fechar | `Minimap`, no `minimap.tscn` (Smoke Speed, Big Smoke Speed, Opening Swirl) | 0,6 e 0,4 voltas por segundo, 0,8 voltas |
| Ícone do homem | `Man`, no `minimap.tscn` (Icon Size) | 21 px |
| Ponto de um inimigo: raio, contorno, cor | `Enemies`, no `minimap.tscn` (Dot Radius, Edge, Color) | 0,2 e 0,09 do ícone, (1; 0,31; 0,25) |
| Troca de um ícone por outro, opacidade a que entra na legenda | `Marks`, no `minimap.tscn` (Turn Time, Named From) | 0,5 s, 0,5 |
| Os mesmos valores do mapa, em grande | `Minimap`, no `minimap.tscn` (Big Look) | raio 620 px, célula 7 px, linha 2,3 px |
| Abrir, fechar, aparecer sem viajar | `BigMap`, no `big_map.tscn` (Open Time, Close Time, Still Time) | 0,5 s, 0,4 s, 0,35 s |
| Quando o jogo retoma, ao fechar | o mesmo (Resume At) | a 10 % do caminho do canto |
| Deslocar o mapa: velocidade, suavidade | o mesmo (Pan Speed, Pan Sharpness) | 900 px/s, 10 |
| Quanto baixam o vento e o fogo com o mapa aberto | o mesmo (Ambience Hush) | −10 dB |

O `test_map_discovery.gd` verifica as regras em grelhas pequenas escritas em texto: uma parede trava a
descoberta, o visto nunca volta atrás, guardar e repor dá o mesmo mapa, e uma gravação de antes de
uma passagem se abrir mostra o que se vê por ela. O `test_level_maps.gd`
verifica a memória por nível, com gravações estragadas e grelhas de outro tamanho. O
`test_level_map.gd` verifica, com a cena principal, que uma morte e um Continue mantêm o mapa, que uma
gravação antiga abre e que um jogo novo o apaga. O `test_minimap.gd` verifica a textura, a entrada
contínua, que o mapa segue o homem, se esconde com a barra e pára na pausa, o fumo parado e, em três
formatos de ecrã, o lugar do minimapa e do contador de moedas.

O `test_map_icons.gd` verifica que cada ícone só aparece depois de visto o seu sítio, que o portão e a
estátua mudam quando abrem e se acendem, que os pontos vermelhos são exatamente os cães que o homem
vê, sem saltos de opacidade, e que uma parede e a opção Show hidden dangers não os deixam a mais. O
`test_big_map.gd` verifica a mola a 30, 60 e 144 fps, o crescimento contínuo (cerca de 8 % do
caminho no frame mais rápido), o fecho a meio, a volta que a abertura dá ao fumo (nenhuma com Reduce
motion), o som que continua mais baixo e o que pára, as teclas que abrem e fecham, o M em todos os perfis, o
jogo parado, os limites ao deslocar o mapa, a legenda, o Reduce motion sem viagem, a perda de foco, os
casos em que o mapa não pode abrir e umas opções antigas com o M já ocupado.

#### Só se vê o caminho onde o homem está

Nos níveis 1, 2 e 3, o que está para lá da parede fica preto: só se veem o caminho onde o homem está e
os que ele alcança em poucos passos (#462). Antes, o ecrã mostrava também os corredores do lado de lá
da rocha, com chão, cães e fogos a que não se podia chegar dali, e não se percebia qual era o caminho.
O preto levanta-se em 0,3 s quando o homem se aproxima de um caminho novo.

**Os troços.** O espaço aberto de cada nível está dividido em troços: 259 no nível 1, 113 no 2 e 288 no
3. Um troço é uma sala, um corredor ou um poço, e vê-se inteiro ou não se vê, para que nenhum fique
cortado a meio. A divisão, as ligações entre troços e o que se vê de cada célula calculam-se uma vez e
ficam gravados num recurso por nível (`level1_stretches.res`, `level2_stretches.res` e
`level3_stretches.res`, de 137 a 450 KB). Calcular tudo ao abrir o nível não era opção: o cálculo
demora 5 a 10 s por nível.

**Depois de mudar a rocha ou um portão de um destes níveis, é preciso gravar os troços de novo**, com um
só comando, que demora cerca de 20 s:

```
godot --headless --path Projeto --script res://scenes/others/path_cover/builders/build_level_stretches.gd
```

O comando lê as cenas que se jogam, `level1_lit.tscn`, `level2_lit.tscn` e `level3_lit.tscn`. Se alguém
se esquecer, o `test_level_stretches.gd` falha e diz que comando correr. No jogo, o nível abre sem preto
nenhum e o erro aparece na consola, porque um preto no sítio errado esconderia o caminho certo.

**O que se vê.** Um troço abre quando está a 9 tiles a pé ou menos, ou quando o caminho até ele não é um
desvio grande: no máximo 1,5 vezes a distância em linha reta, mais 8 tiles. Fecha só depois dos 12 tiles
ou de um desvio com mais 11, para não piscar quando o homem anda para trás e para a frente no limite. Como
o desvio pode saltar mais do que isso de uma célula para a do lado, um troço que abre numa célula mantém-se
sempre nas que lhe tocam; o `test_path_rule.gd` atravessa todos os pares de células dos três níveis. As
distâncias medem-se pelo espaço aberto e não através da parede. Um portão fechado tapa o que está atrás
dele; a descer, só tapa quando chega ao fundo, para se ver se um cão ficou do outro lado. Se o homem
renasce a mais de 8 tiles, o preto muda de repente, sem os 0,3 s.

**Porque é justo.** Em 700 sítios de cada nível, com os portões abertos, a câmara centrada no homem e um
zoom de 1,3, nenhuma célula de chão escondida que estivesse no ecrã, ao alcance da visão dos cães
(1100 px), tinha linha de vista para ele. Nessas condições, um cão escondido não começa uma perseguição.
Um troço abre a 8,4 tiles a pé, no mínimo, que o homem percorre em cerca de 0,7 s a correr; a cair, demora
menos.

**Cenas de câmara e moedas.** Quando uma cena corta para um portão, mostra-se também o lado dele a que o
homem chega, e o preto muda no mesmo frame que a imagem. Uma cena sem portão mostra o troço mais perto do
centro do plano. O brilho das moedas do nível 3, que se desenha por cima do escuro dos labirintos, não
aparece num troço escondido, nem nas moedas que os imps largam.

**Como se desenha.** O `path_cover.tscn` tem dois passos. Uma máscara pequena, com 4 texels por tile
(128 × 96 texels na maior parte dos ecrãs), junta e suaviza os troços à vista, e só se volta a desenhar
quando a câmara avança um texel ou um troço muda. O ecrã inteiro lê essa máscara com quatro leituras.
Com um passo só, cada pixel do ecrã precisava de 36 leituras duplas. Em 42 sítios dos três níveis, em
16:9, 16:10 e 21:9, a diferença entre as duas formas nunca passou de 5 em 255.

O custo mede-se com o `measure_path_cover.gd`, numa janela de 1920 × 1080:

| O que se mede | RTX 5090 (portátil) | Intel Arc 140T |
|---|---|---|
| Placa gráfica, por frame, com a câmara parada | 0,01 a 0,03 ms | 0,08 a 0,15 ms |
| O mesmo, com a máscara a redesenhar-se em todos os frames | sem diferença mensurável | mais 0,03 a 0,04 ms |
| Script, por frame | 3 a 4 µs | 3 a 4 µs |
| Script, num frame em que o preto muda | 8 a 10 µs | 5 a 7 µs |
| Abrir o nível pela primeira vez, com a verificação da rocha | 59 a 72 ms | 23 a 76 ms |
| Recomeçar depois de uma morte | 2,2 a 3,0 ms | 0,6 a 0,7 ms |

Na Arc mede-se em Vulkan (`--rendering-method mobile --rendering-driver vulkan --gpu-index 1`), porque o
renderizador do jogo usa sempre a placa que o Windows escolher. Na RTX, em OpenGL, o tempo que o Godot dá
à máscara (1,2 a 1,7 ms) é espera pelo frame anterior: uma máscara com um shader vazio dá o mesmo valor,
e o frame completo não o mostra.

| Valor | Onde está | Predefinição |
|---|---|---|
| Ligar e desligar o preto | `PathCover`, no `path_cover.tscn` (Enabled) | ligado |
| Tempo que o preto demora a mudar | o mesmo (Fade Time) | 0,3 s |
| Distância a que muda de repente | o mesmo (Jump Tiles) | 8 tiles |
| Quando um troço abre e fecha | constantes do `stretch_reach.gd`; pedem o comando de cima | 9 e 12 tiles a pé, ou desvio de 8 e 11 |

Não há uma opção para o jogador, porque o preto faz parte do desenho dos níveis; o mapa continua a
mostrar o que ele já descobriu. Um nível novo só tem preto quando recebe os seus troços, no campo
Stretches do `Level`.

O `test_stretch_splitter.gd` verifica a divisão em mapas pequenos escritos em texto. O
`test_level_stretches.gd` verifica, nos três níveis, que os troços são os da rocha e dos portões de hoje e
que todas as células a que o homem chega têm troço. O `test_path_rule.gd` verifica a regra, e o
`test_path_cover.gd`, o que muda no ecrã: a transição, o renascer longe, os portões, as cenas de câmara,
quem fala com o homem e o desligar com troços antigos. O `test_coin_glint.gd` verifica que uma moeda só
brilha à vista.

#### Estatísticas da partida: mortes, zonas e tempo

O autoload `RunStats` conta as mortes do homem por fase e por zona de cada nível. Estes números
servem as falas dos demónios (por exemplo, "morreste tantas vezes no mesmo sítio") e o julgamento
final, que mostra ao homem o que fez, com números. Nas falas, os números saem por extenso
(`RunStats.opening_words`, regras na classe `NumberWords`, `test_number_words.gd`): "Three falls on the way
to me" soa a uma voz, e "3 falls" a um contador. Não entram no registo moral: só as decisões
contam para a moral, e morrer não é uma decisão. Nada disto aparece no ecrã durante o jogo.

A fase é dada pelo próprio nível. Cada nível começa na fase indicada em First Phase, que
normalmente é 1. Os pontos de gravação que abrem uma fase têm o número dela em Starts Phase. No
nível 1, a fase 2 começa no `Phase2Save` e a fase 3 no `Phase3Save`. Ao arrancar, o nível fica na
fase do ponto mais avançado já alcançado. A zona de uma morte é a zona de câmara mais pequena que
contém o homem. Os níveis já estão divididos nestas zonas, com nomes de sítios, por isso não é
preciso marcar nada à parte. Fora de todas as zonas, a morte conta numa célula de 768 px
(Death Cell Size). A zona só se procura no momento da morte, e não em cada frame. Os números de cada
nível guardam-se em separado, para que a fase 1 do nível 2 não some às mortes da fase 1 do nível 1.

Cada morte guarda também a causa. Os picos chamam-se `spikes`. Um agarrão leva o nome da cena do
cão que agarrou (`demon`, `big_demon`, `biggest_demon`), ou o valor Cause do seu Hitbox, se estiver
preenchido. Com vários cães a agarrar, conta o primeiro. "O mesmo sítio" é a mesma zona e aquilo
que o matou. Cada fiada de picos conta por si (`Spikes1`, `Spikes2`...), porque há saltos mais
difíceis do que outros: quem morre sempre nos picos 2 não deve ouvir falar dos picos 1. Os cães
contam como uma matilha, pelo tipo, seja qual for o que o agarrou. Os picos e um cão na mesma zona
são, portanto, sítios diferentes, e as falas não os confundem. O mesmo critério pesa na pressão das
ofertas por mortes.

O `RunStats` mede também o tempo passado em cada fase, contado a partir do momento em que a fase
começa. O tempo não volta a zero quando o homem morre e para durante a pausa, porque o nível fica
parado. Não há relógio no ecrã: o tempo serve as falas (por exemplo, "já cá andas há dez minutos")
e o julgamento final. Um relógio visível daria ao jogo um ar de corrida contra o tempo, o que não
condiz com o tom nem com o pilar "julgado sem saber".

O `RunStats` fica fora do `GameState` porque a morte repõe o `GameState` como estava na última
gravação, e uma morte tem de ficar contada. As regras estão numa classe sem nós (`RunRecord`),
testada isoladamente no `test_run_record.gd`. O `test_level_run_stats.gd` verifica, no nível 1, a
fase ao arrancar e ao entrar no `Phase2Save`, a zona de uma morte e o tempo, que para durante a
pausa e se mantém quando a fase recomeça, e o aviso de uma oferta por mortes.

#### Ofertas por mortes: cada vez mais seguidas

Durante um nível, a única oferta é o atalho: saltar o resto do nível e ir diretamente ao fim. O
demónio do nível oferece-o no início das fases 2 e 3 e também quando o homem vai morrendo. A fase 1
faz-se sempre, por isso as mortes nela não trazem ofertas. O upgrade (o dom do demónio) só é
oferecido no fim do nível.

Cada morte nas fases 2 e 3 acrescenta "pressão": 1, mais 0,5 por cada morte que ele já teve no
mesmo sítio (a mesma zona e a mesma fiada de picos, ou o mesmo tipo de cão). Morrer sempre no mesmo
sítio traz a oferta mais cedo. Quando a pressão chega ao limiar, a zona dessa morte fica marcada, e a
pressão volta a zero. O primeiro limiar é sorteado entre 4 e 7, e cada limiar seguinte é 70 % do
anterior, nunca abaixo de 1,5, com uma variação sorteada de 15 % para cada lado. O jogador nunca
consegue contar até à oferta, mas sente que ela aperta à medida que falha.

As mortes contam sempre, mesmo com uma zona marcada. Podem estar várias zonas marcadas ao mesmo
tempo, por exemplo uma no início, onde ele morreu muitas vezes, e outra mais à frente, onde está a
sofrer agora. Cada uma espera por ele: quando volta a estar nessa zona, a Asmodeu aparece e fala
dessa zona, com as mortes e o tempo que ele lá passou. Uma zona já marcada não volta a ser marcada,
porque o limiar seguinte fica para outra zona. O jogo mede, por isso, também o tempo passado em cada
zona. Depois de ele aceitar o atalho, acabam as ofertas nesse nível.

| Valor (`scenes/autoload/offers/death_offer_stats.tres`) | Referência |
|---|---|
| Primeira fase com ofertas | 2 |
| Primeiro limiar | sorteado entre 4 e 7 |
| Peso de cada morte anterior na mesma zona | +0,5 |
| Cada limiar seguinte | 70 % do anterior |
| Limiar mínimo | 1,5 |
| Variação sorteada | ±15 % |

Com uma morte em cada zona, as ofertas chegam ao fim de 4, 3, 2, 2… mortes. Morrendo sempre no
mesmo sítio, a primeira chega à terceira morte. A regra vive numa classe sem nós
(`DeathOfferPacer`), testada no `test_death_offer_pacer.gd` com números fixos, sem sorteio. O
`RunStats` alimenta-a com cada morte, avisa quando há uma oferta à espera e guarda-a com as
estatísticas, para que a morte não a apague. Morrer não conta para a moral; só a resposta à oferta
conta.

A Asmodeu é um nó próprio (`scenes/characters/demon/asmodeus.tscn`), desenhada com a figura dela da
visual novel de CDJ, com 150 px de altura, e com o nome por cima. Não combate. Quando fala, aparece ao lado do homem, prende-o
como a Velvet (sem correr, saltar nem erguer o crucifixo), fala no balão do jogo e desaparece.
Enquanto fala, os cães do nível ficam parados (Asmodeus › Stills), para que nenhum morda o homem
preso. A paragem fica para o fim do passo (#436): a
conversa da saída começa numa área, a meio da física, e o Godot recusava pôr os corpos dos 98 cães
estáticos, com um erro por cada um (`test_asmodeus.gd`). O que acontece a seguir decidem as falas, através das ofertas.

Atrás da figura há uma aura cor-de-rosa, a menos de 16 em 255 da cor do fogo do nível 1 (`fire`, na `LevelPalette`),
pedida no playtest de 3/12 e feita depois do de 5/12 (#378): um brilho radial (`GradientTexture2D`),
somado à imagem e desenhado sem luz, pelo que a escuridão do nível não o escurece. Respira num ciclo
de 2,8 s, entre 60 % e 100 % da opacidade, e cresce até 6 % (Aura › Period, Faintest e Swell, em
`aura_pulse.gd`). Com Reduce motion fica parada a 92 % da opacidade (Still Strength = 0,8 da
respiração). Não tem shader próprio: o material, aditivo e sem luz, é a mesma combinação do halo das
fogueiras (`LightingRig`) e do brilho das brasas (`EmberLook`), e o `test_shader_coverage.gd` só
conta ficheiros `.gdshader`. O
`test_asmodeus_aura.gd` verifica a cor, a mistura, que fica atrás dela e mais larga do que ela, e
que respira, ou fica parada com Reduce motion.

Quando é que ela fala decide outro nó do nível 1, o `AsmodeusDirector`, que só escolhe o cue:

| Momento | Cue |
|---|---|
| Primeira chegada ao início da fase 2 (o save point com Starts Phase 2) | `asmodeus_offer` |
| Primeira chegada ao início da fase 3 | `asmodeus_second_offer` |
| Com uma oferta por mortes à espera, ao entrar na zona dela (ou ao renascer lá dentro) | `asmodeus_deaths` |
| Ao entrar na sala dela, no fim do nível, aceite ou não o atalho | `asmodeus_gift` e depois `stairs` |

A zona de uma morte, do tempo e das ofertas é a zona que a câmara mostra, isto é, a última em que o
homem entrou. Antes era a zona mais pequena à volta dos pés dele, e as duas regras discordavam onde
as zonas se sobrepõem: num percurso do nível 1, em 1182 de 11168 frames (11 %). Por isso a Asmodeu
falava às vezes antes de ele entrar na zona que via, ou só depois de a ter passado. Durante uma cena
de câmara, que não segue o homem, vale a zona mais pequena.

Nas conversas fora da sala dela, a Asmodeu aparece no chão do homem, virada para ele: à frente dele a
180 px, ou mais perto, até 90 px, numa plataforma pequena; sem espaço à frente, atrás dele, e ele
vira-se. Só pisa rocha, nunca plataformas, e nunca fica sobre picos, perigos, um poço ou do outro lado
de uma parede. Se ele estiver numa plataforma ou onde ela não cabe, ela espera que ele avance. Dos
4998 pontos de rocha onde o homem pode estar no nível 1, ela não cabe ao lado dele em 210 (4,2 %),
sobretudo rebordos de um a dois tiles e fundos de poços estreitos.

A oferta por mortes só é verificada enquanto há uma à espera; sem ela, o diretor não faz nada a
cada frame. Uma conversa só conta como tida quando o homem responde à oferta. Nesse momento, o
diretor marca-a no `GameState` (`answered_` e o nome do cue), e a oferta por mortes deixa de estar à
espera. Se o jogador sair antes de responder, a conversa do início de uma fase volta assim que ele
pousa no chão depois do Continue, e a oferta por mortes continua à espera da sua zona. Aceitar o atalho fecha as ofertas por mortes.

A conversa do início de uma fase começa no ponto de gravação dessa fase (o sinal `reached`) e
espera que o homem pouse no chão. Até à #284, o `Phase2Save` só tinha uma caixa, à esquerda da boca
do poço por onde se chega à fase 2. Quem entrava pela boca ou caía direto na saliência não gravava a
fase 2 nem ouvia a Asmodeu, e uma morte levava-o de volta à fase 1. A caixa nova, `MouthAndLedge`
(232 × 96 px), cobre a boca e a saliência. Começa 8 px dentro do poço, para não apanhar o homem no
sítio onde renasce. O `test_phase2_save_entry.gd` verifica quatro entradas: pela beira esquerda, na
saliência, na boca ainda no ar (a gravação acontece e a conversa espera pelo chão) e o sítio onde
renasce, que não conta como chegada. A saída do nível (`PhaseExit` sem fase
seguinte e com Walk In Leads On desligado) só termina o nível depois da última fala de `stairs`;
nessa altura o diretor marca o nível como feito (`lust_done`), com a tenda como ponto de chegada,
e o Main passa ao nível 2 e grava-o (ver "Menus, pausa e opções"). Numa versão só com o nível 1, o
Main grava, escurece o ecrã e volta ao menu principal, e esse save fica concluído: já não se
continua (ver "Gravação do jogo"). Numa versão com nível 2, esse
mesmo save leva, pelo Continue, ao início do nível 2.

O nível 1 acaba numa sala da Asmodeu, depois do corredor de baixo da fase 3, com cerca de 27 × 19
tiles. Entre conversas, ela está lá de pé, à vista, num ponto próprio (`AsmodeusHome`, que o diretor
recebe em Home). As falas finais dizem-se desse ponto, e não ao lado do homem. As outras conversas
trazem-na para junto dele e, no fim, devolvem-na à sala. A saída do nível cobre o chão da sala
inteira (1296 px), para que o fim comece tanto ao entrar como ao chegar à tenda pelo atalho, que
fica dentro da sala. A sala tem zona de câmara própria (`ZoneP3AsmodeusRoom`, zoom 1,1), que mostra
o túnel de entrada e a sala do chão ao teto, sem mostrar o corredor de onde ele vem.

O `test_asmodeus.gd` verifica que o homem fica preso enquanto ela fala e é largado no fim. O
`test_lust_asmodeus.gd` joga o nível 1 dentro do Main: a Asmodeu à vista na sua sala desde o início e o dom dito de lá, a oferta do início da fase 2 recusada, uma
oferta por mortes que espera fora da zona e aparece ao entrar nela, o atalho aceite até à tenda, o
dom, as escadas e o regresso ao menu, e a oferta do início da fase 3. Os testes de percurso do
nível 1 retiram o diretor, tal como já não deixavam a Velvet falar, porque verificam o mapa e não as
conversas.

#### Gravação do jogo

O jogo tem três gravações automáticas, os slots, sem pontos de gravação visíveis no cenário:
chegar ao fim de uma fase é o checkpoint. Um jogo novo e cada entrada numa fase gravam no slot em
jogo, e o tutorial conta como uma fase: ao passar dele para a sala inicial, o nó `SavePoint` grava,
e dali em diante a fase 1 começa nessa sala. O fluxo está no `main.gd`; cada slot é um
`ConfigFile`, o mesmo recurso do Godot que guarda as opções.

| Guarda-se | Porquê |
|---|---|
| A cena da fase | É o ponto para onde o Continue regressa. |
| O número da fase e a hora da gravação | O menu mostra a hora no slot, e ela decide qual foi o último slot jogado. O número da fase já não aparece no slot. |
| O registo moral | O julgamento final depende de tudo o que o homem fez. |
| Se ainda tem o crucifixo | Perdê-lo é definitivo. |
| Os upgrades aceites | Os dons dos demónios ficam para os níveis seguintes. |
| O ponto de chegada na fase, se houver | Depois de um atalho, a morte e o Continue voltam lá, e não ao início da fase. No Easy, é também o último portão passado, com o sítio onde o homem parou (`arrival_spot`). |
| Os acontecimentos únicos, como já ter falado com a Velvet | Não se repetem, nem contam duas vezes. |
| A dificuldade | Escolhe-se no New Game e não muda até ao fim da partida. |
| O nome da alma | As falas do homem são ditas por ele. Dá-se na primeira conversa com a Velvet, e o jogo grava logo no fim dela, para uma morte na fase 1 não o perder. |
| Se a abertura do nível 1 ainda está por ver | Um New Game marca-a; quem sai antes do fim das falas do homem volta a vê-la no Continue. |

As estatísticas da partida (`RunStats`: mortes e tempo por fase) são a exceção no sentido contrário:
uma morte tem de ficar contada, por isso a morte nunca as repõe. Guardam-se num ficheiro próprio, ao
lado da gravação do slot (`save_run.cfg` ao lado do `save.cfg`), com a hora da escrita, em cada
gravação, em cada morte e ao sair para o menu ou fechar o jogo. O Continue repõe-nas e um jogo novo
apaga-as. Ficam fora da gravação para que a morte continue a não a alterar: o que lá está volta a
ser exatamente o que estava no último checkpoint.

Os mapas descobertos (#431) seguem a mesma regra e vão no mesmo ficheiro, na chave `maps`: o homem
morre, mas o que já viu do nível continua no mapa. Uma gravação anterior a esta versão não tem essa
chave e abre com os mapas vazios. O que se guarda de cada mapa está em "Minimapa e mapa grande: o que
mostram e como se descobrem".

Não se guardam os SP, os demónios, a câmara nem as tolerâncias do movimento: cada fase é uma cena
nova e reconstrói-os. As opções do jogador ficam em ficheiro próprio, porque não pertencem a uma
partida.

Até à gravação seguinte, o que o homem faz conta como não feito. A morte não grava: recomeça a fase
e repõe o autoload `GameState` e o registo moral tal como estavam na última gravação, e sair e usar
o Continue tem o mesmo efeito. As fases são curtas, pelo que não se perde muito. No Hardcore, a
morte não recomeça a fase: acaba a partida (ver Dificuldade, abaixo). A exceção é um
upgrade aceite: não se pode desfazer, por isso o jogo grava logo que o homem o recebe, e uma morte
antes do checkpoint seguinte não o tira nem devolve o crucifixo. Uma resposta a uma oferta também
grava logo, porque é uma decisão: sair depois dela não faz repetir a conversa. Se a oferta aceite
tiver efeito (um upgrade, ou o atalho), a gravação fica para quando o efeito se aplica, no fim das
falas. Gravar o "sim" antes do efeito permitiria sair no intervalo e ficar com a oferta aceite sem o
que ela dá. Sair antes de responder não guarda nada, nem as respostas de tom dadas antes, e a
conversa repete-se no Continue. O fim da abertura do nível 1 e o fim da primeira conversa com a
Velvet, onde o homem recebe o nome, também gravam logo. Um nível que não
inicia o jogo, como o Test room, fica fora disto: não grava nem repõe nada.
A gravação escreve primeiro uma cópia e só depois a coloca no lugar da anterior, para que um jogo
fechado a meio não destrua a última gravação. Uma gravação danificada, de uma versão mais recente
do que a do jogo ou de uma cena que já não existe não se pode continuar.

**Slots.** O slot 1 é o ficheiro que o jogo já usava antes dos slots, `user://save.cfg`; os slots 2
e 3 são o `save_2.cfg` e o `save_3.cfg`, cada um com as estatísticas ao lado. Por serem ficheiros
separados, um slot danificado não esconde os outros. Ficou de lado um ficheiro de índice com o
resumo dos três: seria uma segunda fonte da mesma informação, que um jogo fechado a meio podia
deixar desatualizada, e um índice danificado esconderia os três slots.

- **Continue:** aparece quando algum slot tem uma gravação utilizável e abre o último slot jogado,
  isto é, o da hora mais recente, seja a da gravação, seja a da última escrita das estatísticas.
  Quem joga sem chegar a um checkpoint e sai volta assim a esse slot, e não a outro gravado depois.
  A partir daí, tudo o que o jogo grava vai para esse slot. Na versão só com o nível 1, um slot com
  o nível acabado não conta: o Continue abre o último dos outros e, sem nenhum, desaparece com o
  Load, e o New Game passa a ser a primeira opção.
- **Load:** aparece por baixo do Continue e lista os três slots, cada um com o título do nível, a
  data e a hora em que foi jogado e o tempo de jogo. A data escreve-se como 2026-11-19 17:40, para se
  ler da mesma forma em qualquer país. Abre com o último slot jogado selecionado (na versão só com o
  nível 1, o último por acabar). Além disso, um slot só diz o estado que muda o que se pode fazer com
  ele: «Empty», sem gravação; «Unreadable save», com um ficheiro que não se lê, por estar estragado,
  por ser de uma versão mais recente ou por a cena já não existir; «Fallen», a seguir ao título, numa
  partida Hardcore perdida; e «Complete», na versão só com o nível 1, quando o nível está acabado.
  Nestes quatro casos, o Load mostra o slot, mas não o deixa escolher. O número do slot, a fase, a
  dificuldade e as mortes ficaram de fora, para a lista se ler de relance.
- **New Game:** mostra os slots, com o primeiro vazio selecionado, e pergunta a dificuldade (ver
  abaixo) depois de escolhido o slot. Um slot ocupado, ou com um ficheiro que não se lê, pede
  confirmação entre os dois passos, com a opção de o manter já selecionada. Sem nenhum ficheiro de
  gravação não há slot a escolher: pergunta logo a dificuldade e começa no slot 1.

**Versões.** O ficheiro guarda a versão do formato. A versão 2 é a dos slots e acrescenta a fase e
a hora. Uma gravação da versão 1, de antes dos slots, continua a abrir como slot 1: sem fase, e com a
data da alteração mais recente dos seus dois ficheiros, a gravação e as estatísticas. Se for do nível 1 sem luz, abre no nível 1 com luz, que o
substituiu no menu. A gravação seguinte passa-a à versão 2. A data mostra a hora deste computador
com o desfasamento de hoje em relação ao UTC, pelo que uma gravação feita do outro lado de uma
mudança de hora aparece com uma hora de diferença.

**Dificuldade.** É o último passo do New Game, numa janela com o aspeto das outras perguntas dos
menus (`difficulty_dialog.tscn`, uma variante do `menu_dialog.tscn`), com o Normal selecionado. A
confirmação de substituir uma gravação vem antes, junto à escolha do slot a que diz respeito, e a
gravação antiga só é substituída depois de escolhida a dificuldade: até lá, voltar atrás não perde
nada. O Back, o Esc e o B do comando voltam ao slot escolhido ou, sem slots, ao New Game. A escolha
fica na gravação e não muda até ao fim da partida; a possibilidade de a baixar a meio fica como
proposta ao grupo.

- **Easy:** passar um portão aberto grava. Numa porta, o jogo espera que o homem fique 0,3 s vivo e
  em rocha do outro lado, e grava esse sítio, logo a seguir a ela. Num alçapão (Slide Way em Left ou
  Right; só há dois, na fase 3 do nível 1), grava no momento em que ele passa o vão a descer, ainda
  no ar, e o sítio onde renasce é outro: o `safe_floor.gd` procura, a partir do vão e pelo espaço
  aberto, o primeiro chão com três tiles de largura, sem picos nem demónios a nascer em cima. Se não
  encontrar nenhum, vale a regra das portas. Ao renascer junto a um portão, fica 4 px acima do chão (`ARRIVAL_LIFT`),
  porque o chão só entra na física um frame depois, e fica protegido dos demónios enquanto
  não se afastar 144 px (`Shield Radius`), sem limite de tempo, para quem não está a olhar não
  morrer. Ao afastar-se, tem mais 1 s (`Leave Grace`), nunca menos de 2 s no total
  (`Arrival Grace`), e a proteção não volta. Os picos matam na mesma. Também não grava a menos de
  96 px do sítio onde nasce um demónio (`Demon Distance`). O `test_checkpoints_are_safe.gd`
  verifica todos os checkpoints dos três níveis.
  Conta só a passagem pelo vão: a mudança de lado tem de acontecer dentro do
  retângulo do portão fechado, alargado 48 px (`Reach`), e não grava se o portão voltar a fechar
  antes dos 0,3 s nem se o chão for uma plataforma em movimento. Voltar para trás pelo vão antes
  de gravar anula a passagem. A morte e o Continue voltam lá,
  com o portão aberto e a estátua que o abriu acesa, e o checkpoint de fase seguinte volta a
  mandar; se a gravação apontar para um portão que já não existe no nível, o homem volta ao último
  checkpoint de fase. O portão aparece já aberto também no motor de física: o `Gate.open_now()`
  passa o corpo a estático, coloca-o na posição aberta e volta a pô-lo cinemático, o que o deixa lá
  sem velocidade (comportamento do motor de física 2D do Godot, verificado no 4.7.2). Mudar só a
  posição de um corpo cinemático faz o motor deslocá-lo num passo, com a velocidade correspondente:
  o homem encostado à esquina de baixo do portão contava-o como chão, herdava 14 400 px/s
  (240 px em 1/60 s) e subia 143 px, valores medidos antes da correção, numa sonda e no
  `test_difficulty_runs.gd`.
  O nó `Checkpoint` faz parte da cena do
  portão (`gate.tscn`), pelo que todos os portões de todos os níveis o têm, sem trabalho em cada
  nível. Ficou de lado gravar ao acender a estátua, porque a estátua fica longe do portão e o
  homem teria de refazer o caminho até ele.
- **Normal:** grava como antes, nos checkpoints de fase.
- **Hardcore:** a primeira morte acaba a partida, incluindo no tutorial. O slot fica marcado
  «Fallen» no momento da morte, com o tempo e as mortes, pelo que sair para o menu ou fechar a
  janela antes do preto não salva a partida; sai do Continue e do Load, e um jogo novo pode
  substituí-lo.
  Depois da morte, o ecrã fica preto com «The climb ends here.» durante 2,5 s, e o jogo volta ao
  menu. Um reinício com o homem vivo, como o salto de fase da depuração, não acaba a partida.

As gravações de antes da dificuldade abrem como Normal, e a versão do formato continua a 2, porque as
chaves novas (`difficulty`, `arrival_spot` e `fallen`) só acrescentam. O `test_difficulty_menu.gd`
mede as linhas mais compridas dos slots, com os três níveis que gravam, e as das descrições dos
modos, e falha se alguma não couber. Os testes são o `test_difficulty_save.gd`, o
`test_difficulty_menu.gd` e o `test_difficulty_runs.gd`; o último passa o portão B do nível 1 no
Easy e no Normal, cai pelo alçapão da fase 3 e prova que atravessar a linha longe do vão, com o
portão a fechar ou para voltar para trás, não grava, e que o homem renasce encostado ao portão sem
ser levantado. Cobre ainda a morte no Hardcore: acaba a partida, mesmo durante a entrada no nível,
e depois dela nada grava.

#### Sala de treino

A sala de treino (`scenes/levels/gym/gym.tscn`) permite experimentar cada mecânica isoladamente, sem
atravessar um nível. É composta por estações, cenas próprias em `scenes/levels/gym/stations/`, colocadas
lado a lado. Cada estação respeita o mesmo contrato:

- tem 1920 px de largura (um ecrã) e começa em x = 1920 · n, pela ordem de `Stations`;
- o topo do chão fica em y = 1000, nas coordenadas da estação;
- a placa (`GymHint`) fica em (90, 360), e o marcador `Start` é o ponto onde a personagem começa;
- a placa não pode cobrir nada com que se jogue, e tem de caber inteira no ecrã a partir do início,
  com a câmara já aproximada (o `test_gym.gd` verifica as duas condições).

Para acrescentar uma estação: instanciá-la em `Stations`, juntar o seu `Start` à lista `starts` do
nó `GymStations` e deslocar a parede direita (`WallRight`) e o `limit_right` da câmara mais 1920 px.

As placas usam texto claro sobre um painel opaco, com contraste de 17:1, acima do mínimo de 4,5:1
da norma WCAG AA, e letra de 36 px. Ficam baixas no ecrã: quando a personagem está parada, a
câmara aproxima-se e corta a parte de cima. Nas estações com cães, a personagem começa num patamar
200 px acima do chão, fora do alcance dos ataques (24 px de altura): pode ler a placa em segurança,
e o cão mostra o comportamento de quem não alcança o alvo.

Quem morre na sala recomeça no início da estação onde estava, e não no início da sala. Como o
recomeço cria uma cópia nova do nível, a estação fica guardada numa variável estática do
`GymStations`, que sobrevive à troca. A estação só é guardada quando o nível pede para recomeçar:
quem morre e sai para o menu antes disso volta a entrar na primeira estação. Este comportamento
pertence apenas à sala, e não é o checkpoint do jogo. As teclas 1 a 9 levam a personagem ao início
da estação correspondente, e o 0 à décima, mantendo os SP; não funcionam durante um agarrão, depois da morte, nem
quando a tecla está atribuída a uma ação no perfil Custom. Lêem as teclas diretamente, sem ações no
mapa de controlos, porque servem apenas para depuração; por isso não há equivalente no comando.

A estação 10 mostra os cães que saltam (ADR 0042), com os valores de `scenes/characters/demon/jumping_demon_stats.tres`:
o cão sobe um degrau de 96 px e não chega ao pilar de 144 px. O degrau vai até ao fim da estação,
porque os chãos se distinguem só pela altura: um cão que passasse para outro chão à mesma altura
do seu posto ficava preso à parede ao voltar. A queda de 240 px não aparece na sala, porque é mais
funda do que o salto e não tem volta. Esse ficheiro é uma cópia dos valores do cão da luxúria com
o salto ligado, usada só pela sala de testes e por esta estação, e não acompanha as mudanças do
original.

Ficam de fora as armadilhas, o checkpoint, que ainda não existe, e o diálogo, que ainda não é
iniciado por nada no jogo. A estação de cada uma acrescenta-se quando a mecânica entrar no jogo.

#### Atividade fora do ecrã

O nível 1 tornou-se mais lento noutro computador. O Godot já não desenha o que está fora do ecrã:
cada desenho, e cada bloco de tiles, só é enviado à placa gráfica quando aparece. O que continua a
custar em cada frame, esteja onde estiver, é o que se processa: os scripts e a física de cada cão e
de cada desenho do fundo com paralaxe. Na altura, antes da fase 3, o nível 1 tinha 86 cães e 850
desenhos com paralaxe. Mediu-se com o `measure_level1.gd` em cinco pontos do percurso, sem janela,
em nenhum dos quais havia cães no ecrã (2026-11-11, um computador ligado à corrente, uma execução):

| Nível 1, por frame | Frame inteiro | Scripts de física | Scripts de processamento |
|---|---|---|---|
| Como estava | 5,3 a 5,7 ms | 2,5 a 2,8 ms | 2,1 ms |
| Sem o processamento dos cães | 2,1 a 2,3 ms | 0,3 ms | 1,5 a 1,7 ms |
| Sem o da paralaxe | 3,9 a 4,1 ms | 2,6 a 2,7 ms | 0,6 a 0,7 ms |
| Sem nenhum dos dois | 0,37 a 0,50 ms | 0,2 a 0,3 ms | 0,05 ms |

Os cães, parados fora do ecrã, custavam cerca de 3,2 ms por frame, e a paralaxe cerca de 1,4 ms: em
conjunto, mais de 90 % do frame. A cena antiga da fase 2, com 33 cães e sem paralaxe, ficava abaixo
de 1,1 ms. Com janela, no ponto de partida, o mesmo computador desenhava a fase 2 e o nível 1 ao
limite de 144 imagens por segundo do ecrã, pelo que a diferença estava no processador e não na placa
gráfica.

A decisão foi adormecer o que está em repouso e longe do ecrã, e acordá-lo quando o ecrã se
aproxima. Fá-lo o `ActivityTracker` (`scenes/others/activity/activity_tracker.gd`), um nó da câmara
do jogo (`scenes/others/camera/game_camera.tscn`): qualquer nível com essa câmara o tem, sem mudar a
cena do nível. As regras são estas:

- A zona é o retângulo do ecrã, com o zoom das zonas de câmara, e não um círculo. O ecrã é
  retangular (16:9), e um círculo que lhe cobrisse os cantos manteria acordada uma área 1,84 vezes
  maior do que o ecrã.
- Um membro acorda quando o seu retângulo chega a 480 px do ecrã (Wake Margin) e adormece quando
  fica a mais de 960 px (Sleep Margin). Entre as duas distâncias, mantém o que estava, pelo que nada
  fica a alternar junto à margem. A diferença de 480 px corresponde a 0,67 s de corrida (720 px/s).
- Só adormece o que está em repouso. Um cão parado ou em ronda no seu chão pode adormecer; em
  qualquer outro estado (a perseguir, à procura, a voltar ao posto, no ar, projetado, a agarrar, e
  qualquer estado que se acrescente), continua a ser processado, esteja a que distância estiver. Um
  cão que persegue a personagem não para porque ela se afastou.
- Adormecer é o modo de processamento Disabled do Godot: o membro deixa de correr os scripts, as
  animações e os temporizadores, e as suas áreas saem da física, mas continua a ser desenhado se
  estiver no ecrã. Ao acordar, recupera o seu próprio modo. O corpo de um cão adormecido fica como
  obstáculo fixo (Disable Mode Make Static), pelo que um cão acordado nunca o atravessa.
- Cada membro é verificado dez vezes por segundo, repartidos pelos frames, e todos de uma vez no
  primeiro frame e quando o ecrã salta mais de 480 px num só frame, como num recomeço.
- Sem câmara, como nos testes, tudo fica acordado, a mesma regra dos sentidos dos demónios.
- Um ecrã inteiro à volta da personagem também conta como ecrã, esteja a câmara onde estiver. A
  câmara entrega a personagem ao rastreador. Quando a personagem é colocada noutro sítio, como ao
  escolher uma estação na sala de treino, a câmara desliza até ela, e durante esse tempo a
  personagem está fora do ecrã. Sem esta regra, num teste que põe a personagem dentro do anel do cão
  maior, a câmara ainda estava a mais de 5 400 px dela 30 frames depois, o cão continuava a dormir
  e o portão não abria; com ela, o portão abre no segundo frame.
- Numa cena de câmara, o caminho de cada deslocação também conta como ecrã. No início de cada
  deslocação, a cena entrega ao rastreador os ecrãs por onde a câmara vai passar, espaçados de meio
  ecrã, e o rastreador verifica todos os membros nesse frame. Com cortes, entrega logo no início o
  ecrã de cada enquadramento, e os membros têm o arranque para acordar. Uma deslocação rápida percorre mais de
  480 px em menos de dez frames, e um cão nesse caminho só seria verificado depois de já estar no
  ecrã, parado. Assim, os cães do caminho já se movem, e a paralaxe já desliza, quando aparecem. No
  fim da cena, o caminho deixa de contar, e o que ficou longe volta a adormecer.

O cão da luxúria (`lust_demon_stats.tres`) só começa uma perseguição no ecrã e desiste a 160 px
fora dele (ADR 0032 e 0038). Por isso, adormecê-lo quando está parado longe do ecrã não muda nada do
que o jogador vê. Um cão sem Chases Only On Screen fica acordado enquanto a personagem puder estar
dentro do seu alcance de visão. O campo Activity Reach do demónio alarga a zona de um cão que atue
sobre a personagem para lá do corpo. O cão maior da fase 3 junta à sua zona o anel que abre o portão
3, que chega a 736 px do centro: na vertical, o corpo e a margem de 480 px só cobririam 704 px, e um
cão adormecido não daria pela personagem dentro do anel. Como a zona segue o alcance do anel, um
anel maior continua coberto sem mais nenhum ajuste. O `test_biggest_dog.gd` verifica que a zona
contém o anel inteiro; sem esta regra, falhava.

Um desenho com paralaxe adormecido fica onde estava ao adormecer, que não é onde estaria com a
câmara atual. Por isso, a sua zona junta os dois sítios. Com uma profundidade baixa, o ecrã, ao
voltar, encontraria primeiro o sítio onde o desenho parou, e este apareceria parado no lugar errado.
No `test_parallax_activity.gd`, com profundidade 0,3, uma versão que só usava o sítio certo mostrava
o desenho parado em 53 frames, e a que junta os dois em nenhum.

Com o rastreador, o `measure_level1.gd` mediu o mesmo nível, antes da fase 3, com ele desligado e
ligado, em alternância, nos cinco pontos, em seis execuções seguidas (30 comparações), no mesmo dia,
com o computador a trabalhar com a bateria. Com a bateria, o processador trabalhava a cerca de dois
terços da frequência máxima, e os valores absolutos variaram mais do dobro de uma execução para
outra. Por isso, conta a comparação dentro de cada par (ADR 0048):

| Nível 1, por frame, com a bateria | Média | Pior frame |
|---|---|---|
| Rastreador desligado | 5,3 a 13,9 ms | 6,8 a 20,0 ms |
| Rastreador ligado | 0,7 a 2,8 ms | 1,4 a 5,2 ms |
| Sem o processamento de cães e paralaxe | 0,3 a 1,2 ms | |

Com o rastreador ligado, cada frame custou, na mediana dos 30 pares, 17,5 % do que custava desligado
(de 8,6 % a 38 %), menos 5,4 ms por frame. Ficaram acordados 32 a 105 dos 937 membros, conforme o
ponto. Sem o rastreador e com a bateria, o pior frame chegou a 20 ms, mais do que os 16,6 ms de um
frame a 60 imagens por segundo; com ele, não passou de 5,2 ms.

Ficaram de lado três alternativas:

- Zonas de atividade a partir das zonas de câmara (113 no nível 1, antes da fase 3). Nada mudaria a
  meio de uma sala, mas as zonas têm tamanhos muito diferentes, cada nível novo teria de as mapear,
  e o cão em perseguição precisaria na mesma de uma exceção.
- O `VisibleOnScreenEnabler2D` do Godot, que depende do desenho do ecrã. Esse desenho não existe
  nos testes sem janela, a mesma razão por que os sentidos dos demónios não o usam.
- Esconder o que está longe. O Godot já não desenha o que está fora do ecrã, pelo que não se
  ganharia nada.

O rastreador não tem uma lista do que adormece nem de exceções: cada membro diz onde atua e se pode
adormecer. Qualquer demónio (`Demon` ou uma cena que o herde) e qualquer `ParallaxSprite` é membro
sem código novo. Para tornar membro outra coisa, como uma plataforma que se move ou uma personagem
com lógica própria, o script chama `ActivityTracker.join(self)` no `_ready` e tem um método
`get_activity_rect()`, com o retângulo do mundo onde está ou atua, incluindo as áreas com que deteta
a personagem, porque essas saem da física enquanto dorme. Se tiver de continuar a ser processado
fora do ecrã em certos estados, tem também um `can_sleep()`, que devolve falso nesses estados. O que
tem de funcionar longe do ecrã, como um portão aberto por um desbloqueador distante, não deve ser
membro. O overlay de depuração mostra quantos membros estão acordados. O campo Enabled do
`ActivityTracker`, no separador Remote, desliga-o durante o jogo, para comparar.

O `test_activity_tracker.gd` verifica as regras com membros de teste, incluindo que um membro junto
da personagem, com o ecrã longe, acorda no frame seguinte e não volta a dormir enquanto ela lá
estiver. O `test_demon_activity.gd`
verifica que um cão a perseguir continua a mais de 7 800 px do ecrã, que um cão parado longe do ecrã
adormece e está acordado em todos os frames em que aparece, e que um cão a voltar ao posto só
adormece quando lá chega. Com o repouso mal definido, de modo a que tudo pudesse adormecer, o cão a
perseguir parava, e o teste falhava. O `test_parallax_activity.gd` verifica que um desenho
adormecido nunca está no ecrã. A verificação do `test_level1.gd` que põe os cães a patrulhar com a
personagem longe desliga o rastreador enquanto corre: ligado, adormeceria os cães longe do ecrã, e
estes não patrulhariam. Com todos os testes, antes e depois do rastreador, falham as mesmas
verificações (12 testes, das fases 1 a 3, já falhavam antes dele).

#### Som ambiente: camadas de sons soltos, fundos e o bus Alerts

O som ambiente de um nível (trovões, rajadas de vento, vozes) não é uma faixa em ciclo, porque um
ciclo, por mais longo que seja, acaba por ser reconhecido. Cada tipo de som é uma camada, um nó
`AmbienceLayer` (`scenes/others/ambience/ambience_layer.tscn`), que toca um som de cada vez, em
momentos e pontos escolhidos ao acaso:

- O intervalo entre o início de um som e o do seguinte é sorteado entre Min Gap e Max Gap (por
  omissão, 8 e 25 s).
- Cada som parte de um ponto ao acaso à volta do centro do ecrã: por omissão, até 900 px para cada
  lado e até 300 px para cima ou para baixo. O lado decide em que coluna se ouve mais, e a distância
  decide o volume. Enquanto toca, o som mantém o seu lugar no ecrã (Follow Screen): antes ficava no
  ponto do mundo onde começara, e, com a personagem a correr, ficava para trás, mais baixo e de lado.
- Os sons vêm de um `AudioStreamRandomizer` do Godot, no campo Sounds, que escolhe um som diferente
  do anterior e lhe varia o tom e o volume.

Assim, com poucos ficheiros, a sequência de sons não se repete. As camadas ficam dentro do nível, pelo
que a pausa as suspende com o resto do jogo; `start()` e `stop()` ligam-nas e desligam-nas por zona
ou por acontecimento. Ficaram de lado o `AudioStreamPlaylist` do Godot, que baralha faixas longas
mas não controla o espaço entre elas (dois trovões podem seguir-se) e acaba por as repetir, e o
FMOD, uma ferramenta externa, com licença e aprendizagem próprias, desproporcionada para três níveis.

Alguns sons trazem já a sua própria imagem estéreo, e o Godot não os deve colocar nem mover para um
lado: uma rajada cujo trajeto de um lado ao outro já vem no ficheiro, ou um ronco misturado ao
centro. Estes ficam no campo Unpanned Sounds da camada e tocam tal como estão, num leitor sem
posição (um `AudioStreamPlayer`, e não 2D), a −6 dB, o volume a que o Godot toca um som 2D ao
centro do ecrã. Quando uma camada tem os dois tipos, Unpanned Share é a parte dos sons que sai dos
não posicionados (por omissão, 0,33, um em cada três), e dois destes nunca tocam seguidos; em 3 000
sorteios, com três sementes, a parte medida foi de 0,325 a 0,341. Uma camada só com sons não
posicionados toca-os todos assim. Cada som diz também para que lado atravessa o ecrã: um não
posicionado, o lado que diz Unpanned Travel; um posicionado, do seu lado para o outro, porque uma
rajada que se ouve à esquerda sopra para a direita.

Por baixo das camadas tocam os fundos: sons longos e contínuos, como o vento, cada um num nó
`AmbienceBed` (`scenes/others/ambience/ambience_bed.tscn`). Um nível tem dois ou mais fundos, de
durações diferentes, que tocam ao mesmo tempo; como as durações diferem, a combinação dos dois
raramente se repete. Um fundo não repete o ficheiro em ciclo: toca-o em passagens, de Loop Start a
Loop End, e a passagem seguinte começa no outro dos seus dois leitores Crossfade segundos antes do
fim da anterior (por omissão, 3 s), numa transição de potência constante (seno e cosseno). Assim,
as entradas e saídas graduais e o silêncio no fim de um ficheiro ficam de fora, e o ficheiro não
precisa de ser um ciclo perfeito. O volume de cada fundo varia devagar entre Quiet dB e Loud dB,
segundo um ruído suave (FastNoiseLite), para que o vento respire em vez de ficar num nível fixo. A
primeira passagem começa num ponto ao acaso, pelo que o nível, e cada recomeço depois de uma morte,
abre num ponto diferente do som. O fundo conta o tempo real e não o do jogo, porque o som continua
durante o hitstop de uma morte; um frame conta no máximo 0,1 s, porque, no frame em que a escala de
tempo muda, o delta ainda traz a escala anterior.

No nível 1, a cena `scenes/levels/lust/lust_ambience.tscn` (o nó Ambience do `level1.tscn`) tem dois
fundos, `amb_layer_1.ogg` (68,5 s) e `amb_layer_2.ogg` (113,4 s), em `assets/audio/ambience/`.
Medidos com o ffmpeg, segundo a segundo, o primeiro entra aos poucos (−41 dB no primeiro segundo,
perto do nível do resto do ficheiro a partir dos 3 s) e ambos acabam em silêncio: o primeiro desce
a partir dos 63 s e cala-se dos 64,9 s aos 68,5 s, e o segundo desce a partir dos 107 s e cala-se
dos 109,5 s aos 113,4 s. Os fundos tocam, por isso, dos 3 aos 63 s e dos 0 aos 107 s, em passagens
de 57 s e de 104 s; a posição de um em relação ao outro só volta a ficar a menos de 1 s da inicial
ao fim de 5 928 s, cerca de 99 minutos.

Por cima dos fundos, o nível 1 tem duas camadas de vento, com os ficheiros em
`assets/audio/ambience/wind/`, uma pasta por categoria:

- PassingWind, as rajadas que passam, de 21 a 33 s umas das outras (cerca de 27 s, com um desvio ao
  acaso). O Godot coloca de um lado ou do outro `one_shot_wind_2.wav` (5,2 s) e
  `one_shot_wind_5.wav` (4,9 s); `one_shot_wind_1_bakedpan.wav` (6,2 s) toca sem posição, porque o
  trajeto já vem no ficheiro. Medida com o ffmpeg em janelas de meio segundo, a sua energia está
  mais à esquerda aos 0,5 s, ao centro a 1,0 s e quase toda à direita a 1,5 s.
- LowRumble, os roncos graves, de 11 a 19 s uns dos outros (cerca de 15 s): `one_shot_wind_3_low.wav`
  (8,0 s) e `one_shot_wind_4_low.wav` (5,8 s), todos sem posição, ao centro.

Cada camada escolhe os ficheiros com um `AudioStreamRandomizer`, que lhes varia o tom até cerca de
6 % e o volume até 1,5 dB.

Cada rajada que passa leva consigo algumas brasas, como de fogueiras fora de vista. O nó
`WindEmbers` (`scenes/others/ambience/wind_embers.tscn`) ouve a PassingWind e, a cada som, sopra
uma rajada para o lado para onde o som atravessa o ecrã; a do `_bakedpan` vai sempre da esquerda
para a direita. Entram 6 a 14 brasas, de 0,25 s a 1,15 s depois do início do som, pelo lado de onde
vem o vento e a alturas ao acaso, e atravessam o ecrã em cerca de 3 s com a rajada, que cresce em
0,45 s, se mantém 2,8 s e depois amaina. Sobem na diagonal: cada rajada sopra, em média, 6° acima
da horizontal (Slant), com um desvio ao acaso de 4°. Não seguem uma linha reta: a turbulência
(ruído de curl, levado pela própria rajada) desvia-as, as quentes sobem e as que arrefecem descem,
e as maiores, mais perto do olhar, vão mais depressa. Desde o #284, a cor de cada brasa vem das
cores das brasas dos fogos (Heat Ramp, do magenta escuro ao branco quente), com o brilho a 2,2, porque
no playtest de 22/11 o amarelo de antes destoava das cores do nível.

A sincronia entre as brasas e o som foi medida na mistura do próprio Godot, gravada com o modo de
gravação de filme (`--write-movie`): cada rajada atinge o pico 0,6 a 0,9 s depois de começar, com
as brasas já no ecrã. O que a tornava difícil de seguir era o volume: no pico, as rajadas ficavam a
cerca de −40 dBFS, o mesmo que o primeiro fundo quando sobe, e perdiam-se debaixo dele; e uma rajada
posicionada ficava para trás quando a personagem corria. Os roncos (LowRumble), também de vento e
sem brasas, ouviam-se então como se fossem a rajada, segundos depois. Por isso, além de a rajada
manter o seu lugar no ecrã, os fundos tocam agora num bus próprio, Beds, e as rajadas que passam
noutro, Gusts, ambos a enviar para o Ambience (e a seguir o seu volume nas opções). Um compressor no
Beds escuta o Gusts (sidechain), com o limiar a −27 dB, a razão de 2 para 1, ataque de 2 ms e
recuperação em 600 ms: enquanto a rajada sopra, os fundos baixam. Medido com um tom constante no
Beds e cada rajada no Gusts a −6 dB, os fundos baixam 4,5 a 6,2 dB no pico da rajada e recuperam em
cerca de 1,5 s. A primeira afinação (−30 dB, 3 para 1) baixava-os 7 a 10 dB, o que se ouvia como um
buraco. Ficou de lado subir simplesmente as rajadas 6 dB, que as punha mais fortes do que tudo o
resto em vez de abrir espaço para elas. O aspeto é o das brasas do
menu principal (`MenuEmbers`): a cor segue o calor, de um núcleo claro a um vermelho fundo; cada
uma é um rasto tão longo quanto o que percorre com o obturador de uma câmara de cinema aberto; e
cintila. Voam no mundo, à volta do que a câmara mostra, numa camada de desenho própria (um
`CanvasLayer`, na camada 1) que acompanha a câmara, como as rochas da frente do protótipo de
iluminação: dão luz, por isso a escuridão do nível (um `CanvasModulate`, que só escurece a sua
camada) não as apaga, e passam à frente do nível. A camada 1 deixa-as ainda debaixo do brilho e da
gradação de cor do protótipo, que chegam até ela. A pausa suspende-as. Na primeira versão, desenhadas
na camada do nível, não se viam: numa imagem do jogo, com 6 brasas no ecrã, só se distinguia um
traço; na escuridão do protótipo (0,30, 0,20, 0,30), nenhuma. Ficaram maiores (núcleo de 3 a 7 px),
mais quentes e mais brilhantes. Atravessavam então o ecrã em cerca de 1 s, com um obturador mais
curto (1/96 s), porque, a essa velocidade, um rasto longo espalhava a luz até ela desaparecer; a
3 s por travessia, voltaram ao 1/48 s do menu, e vivem 4,5 a 6 s, a arrefecer devagar, para ainda
brilharem do outro lado.

Com In Backdrop ligado, como no nível 1, as brasas voam no fundo do nível em vez de à frente de
tudo: desenham-se como o último filho do nó Backdrop do nível (o mesmo que o protótipo de
iluminação procura), por isso à frente das rochas do fundo e atrás da rocha onde se joga, da
personagem e de tudo o que vem depois. Aí, a escuridão do nível escurece-as, e Backdrop Brightness
(2,5 vezes) compensa-o; Backdrop Size (0,75 por omissão) torna-as mais pequenas, como mais longe. No
nível 1 está a 1,4 desde 15/12 (#394): com as cores do fogo, mais escuras do que o amarelo de antes,
e com o fogo que entretanto se acendeu no fundo, as brasas pequenas deixaram de se notar. Subiu o
tamanho e não o brilho, porque com mais brilho ficavam brancas e perdiam a cor. Numa imagem do
protótipo, no fundo, as brasas veem-se sobre a parede da gruta com um brilho próximo do das da
frente, e nenhuma passa à frente da rocha do chão; desligado, voltam à sua camada e passam por cima
dela. Pode ligar-se e desligar-se com o jogo a correr, no separador Remote.

Medido pelo `test_wind_embers.gd`, em quatro rajadas para cada lado, 95 a 97 % atravessam o ecrã
todo, com a mediana em 2,9 a 3,05 s; afastam-se da linha reta 62 a 65 px (mediana), e 89 a 95 %
sobem pelo menos 100 px (mediana de 263 a 278 px, cerca de 8° na travessia). Antes de as rajadas
durarem mais, só 76 % chegavam ao outro lado: as últimas a entrar apanhavam a rajada já a amainar e
paravam a meio. Num minuto e dez de nível 1, sem nada forçado, as rajadas tocaram aos 21,4 s e aos
49,4 s e lançaram 8 e 13 brasas, e os roncos aos 13,6, 27,9, 43,6 e 59,0 s.

Ficaram de lado esperar pelo `MenuEmbers`, que ainda não está no dev, para lhe dar um modo de vento,
e as partículas do Godot (`GPUParticles2D`), que não reproduzem o aspeto das do menu. O desenho das
brasas (a cor pelo calor, o rasto e a cintilação) está num componente comum, `EmberLook`
(`scenes/others/ambience/ember_look.gd`), que o menu pode passar a usar quando chegar ao dev. As
brasas do fogo têm um aspeto próprio, o da chama (ver "Sons no mundo: o fogo e as suas brasas").

O som ambiente não pode tapar o que é preciso ouvir para sobreviver. Os sons do demónio e do
crucifixo tocam num bus próprio, Alerts, que envia para o SFX e segue por isso o volume dos efeitos
nas opções, sem opção própria. Dois compressores no bus Ambience baixam o ambiente (sidechain). O
primeiro escuta o Alerts, com o limiar a −40 dB, abaixo do som mais baixo do crucifixo, a razão de
20 para 1, para que todos os alertas baixem o ambiente quase o mesmo, e Mix a 0,75, que limita a
descida a cerca de 12 dB; volta em 500 ms. O segundo escuta o SFX, com o limiar a −20,5 dB e Mix a
0,5, que limita a descida a 6 dB; volta em 517 ms. Os sons da própria personagem (passos, saltos,
aterragens e o deslizar na parede) ficam no SFX e só passam esse limiar de raspão, pelo que o
ambiente respira com eles, sem oscilar a cada passo; como o Alerts envia para o SFX, os alertas
passam pelos dois compressores.

Cada som tem ainda um bus próprio, sem efeitos, por baixo da sua categoria, só para se misturar no
painel Audio do editor: SFX › Player (PlayerJump, PlayerLand, PlayerWallSlide, PlayerFootsteps,
PlayerChomp, PlayerChompMiss), SFX › Platforms (PlatformCollapse, PlatformRegen),
SFX › Demon (DemonLatch, DemonJump, DemonAttack, DemonCrucifixHit, ImpAttack), SFX › Demon › Glutton
(GluttonBounce, GluttonPour, GluttonSplash, GluttonSpit, GluttonSpitSplash), SFX › Coins (CoinPickup,
ImpCoinSteal), SFX › Gates (GateLever, GateMove), Alerts (DemonAlert, CrucifixCue, CrucifixHold,
PlayerLowSP), Beds (Bed1, Bed2) e Ambience (LowRumble, Fire). São 36 buses, com os dos grupos. O volume de
cada um é a mistura, acertada de ouvido nesse painel (hoje, o GateLever a −2,3 dB, o GateMove a
−5,9 dB e os outros a 0 dB). Não mudam as opções: cada um segue o volume, os compressores e as
opções da categoria para onde envia. O Godot mistura os buses do último para o primeiro, e um
compressor só ouve o que lhe chega antes de ele próprio ser misturado; por isso os buses novos
ficam no fim da lista, depois de todos os compressores que escutam as suas categorias, e os buses
antigos mantêm a sua posição. A alternativa, um bus por grupo (Player, Demon), dava menos buses,
mas os sons de cada grupo continuavam a partilhar o mesmo volume.

Com o limiar antigo de −20 dB, os sons do crucifixo (no bus, entre −32 e −24 dB) não chegavam a
baixar o ambiente, e ouviam-se mal; e os do demónio, que passavam pelos dois compressores, sem
limite, baixavam-no 33 a 36 dB. Medido pelo `test_ambience_ducking.gd`, com um tom constante no
Ambience: os sons do crucifixo baixam agora o ambiente 10,3 a 14,3 dB, os do demónio 16,9 a 17,1 dB,
e os da personagem 0,4 a 2,3 dB. O ambiente volta a menos de 1 dB do normal 1,6 s depois de um som do
crucifixo acabar e 1,9 s depois de um do demónio (a menos de 0,3 dB, 2,2 e 2,6 s): o compressor do
Godot recupera mais devagar quanto mais o som passou do limiar, e o ambiente regressa aos poucos.

O `test_ambience_layer.gd` verifica, com um som silencioso criado em memória, que cada intervalo
fica entre Min Gap e Max Gap e que os intervalos variam; que os sons partem dos dois lados do centro
do ecrã, dentro dos limites, ou da própria camada quando não há câmara; que um som posicionado
mantém o seu lugar no ecrã quando a câmara se move 800 px; que tocam no bus Ambience;
que `stop()` e a pausa os suspendem; que os sons não posicionados tocam do centro do ecrã, no seu
leitor, nunca dois seguidos, e dizem o seu lado, e que os posicionados atravessam do seu lado para
o outro; que as duas camadas de vento do nível 1 têm os intervalos, os ficheiros e os buses acima
(as rajadas no Gusts, os roncos no LowRumble, que envia para o Ambience); que o Beds e o Gusts
enviam para o Ambience, um compressor no Beds escuta o Gusts e cada fundo do nível 1 toca no seu
bus, que envia para o Beds; e que o Alerts envia para o SFX, o compressor do Ambience o escuta, o
alerta do demónio e os sons do crucifixo chegam ao Alerts e os da personagem chegam ao SFX sem
passar pelo Alerts. O `test_ambience_ducking.gd`
toca, com o áudio a misturar em tempo real e sem saída, cada som do crucifixo, do demónio e da
personagem, lidos das cenas, e verifica que cada alerta baixa o ambiente entre 5 e 18 dB e cada som
da personagem 3 dB no máximo; demora cerca de 100 s. Se os alertas se ouvem bem por cima do
ambiente confirma-se a jogar. O `test_settings.gd` confirma a lista de buses: os cinco com
opção de volume, todos a enviar para o Master, o Alerts, a enviar para o SFX, o Beds, o Gusts e o
Thunder, a enviar para o Ambience, os três buses dos trovões, a enviar para o Thunder, e os 36
buses de cada som, cada um a enviar para a sua categoria; e verifica que estes últimos não
têm efeitos, chegam ao Master e ficam depois dos compressores que os escutam. O volume deles não se
verifica.

O `test_ambience_bed.gd` verifica, também com um som silencioso, que um fundo toca nos seus dois
leitores, no bus Ambience; que entra a partir do silêncio, nunca passa de Loud dB e depois varia
entre Quiet dB e Loud dB; que a passagem seguinte começa em Loop Start, no outro leitor, Crossfade
segundos antes do fim da anterior, e que a potência total durante a transição fica a menos de 2 %
da constante (no teste, 0,0 %); que a primeira passagem começa num ponto ao acaso; que `stop()`
desliga o fundo em Fade Time e `start()` o traz de volta; que a pausa o suspende; que, com a escala
de tempo do hitstop, a passagem seguinte chega ao fim de 4,93 s de tempo real, em vez de 5 s; e que
os dois fundos do nível 1 tocam no Ambience ou num bus que chega a ele (o Bed1 e o Bed2, pelo Beds), cada um com o
seu som, e só se realinham ao fim de
mais de meia hora. Se o ambiente se repete ou respira bem só se ouve a jogar.

#### Trovões e relâmpagos

O nível 1 tem uma trovoada fora de vista, em três camadas, seguindo as indicações de quem fez os
sons (Diogo Veríssimo, do grupo), com os ficheiros em `assets/audio/ambience/thunder/`:

- ThunderBacklayer, o fundo da trovoada, a camada mais baixa: `thunder_spontaneous_backlayer_1.wav`
  (17,7 s) e `_2.wav` (15,6 s), de 32 a 48 s uns dos outros (cerca de 40 s, com um desvio ao acaso),
  ao centro, sem posição. Nunca tocam os dois ao mesmo tempo: o intervalo mais curto, 32 s, é mais
  longo do que o ficheiro mais longo no tom mais grave, 18,4 s.
- ThunderBackground, os trovões ao longe: `thunder_background_1.wav` (3,9 s) e `_2.wav` (4,0 s), de
  9 a 15 s uns dos outros (cerca de 12 s), cada um entre 50 e 80 % para um lado escolhido ao acaso.
- ThunderMain, os trovões principais: `thunder_1.wav` (4,9 s) e `thunder_2.wav` (7,6 s), um
  relâmpago de 26 a 38 s depois do anterior (cerca de 32 s). Primeiro vê-se a luz e só 2 a 6 s
  depois se ouve o trovão, a 35 % para o lado de onde veio a luz.

Em todas, o ficheiro é escolhido ao acaso e o tom varia até 4 % de cada vez. As duas primeiras são
camadas de ambiente (`AmbienceLayer`); a terceira é um nó próprio, `ThunderLayer`
(`scenes/others/ambience/thunder_layer.tscn`), porque toca o som segundos depois do acontecimento
que o anuncia. Cada trovão principal é um recurso `ThunderStrike` (em
`scenes/others/ambience/strikes/`), que junta o som e o relâmpago que o precede.

Os trovões guardam a imagem estéreo e a reverberação com que foram gravados. Para os pôr de um lado,
os buses ThunderBackground e ThunderMain têm um efeito Panner do Godot, que o nó acerta antes de
cada som: o Panner passa parte de um canal para o outro em vez de baixar um deles, e o som mantém a
largura e o volume. Ficou de lado colocar o som num leitor 2D ao lado do ecrã, como as rajadas,
porque o lado dependeria então da distância no ecrã e do zoom da câmara, e não do valor pedido. Como
o Panner move tudo o que toca no bus, dois sons da mesma camada nunca se sobrepõem: no ThunderMain,
o intervalo mais curto (26 s) é maior do que o atraso mais longo e o trovão mais longo no tom mais
grave somados (13,9 s); no ThunderBackground, 9 s contra 4,2 s.

Cada camada tem o seu bus, e os três enviam para um bus Thunder, que envia para o Ambience: os
trovões seguem a opção de volume do ambiente e baixam com ele debaixo dos alertas. Medidos com o
ffmpeg (norma EBU R128), os ficheiros principais têm −20,0 e −26,5 LUFS, os de fundo −28,7 e −31,0
LUFS e os do fundo da trovoada −21,3 e −25,5 LUFS: estes últimos, os mais fortes depois do
`thunder_1`, têm de ser os mais baixos. Os leitores estão a −6 dB, como os sons sem posição das
outras camadas, o ThunderBacklayer a −12 dB e os outros dois a 0 dB; somados os ganhos, antes do
Ambience, o fundo da trovoada fica entre −39 e −44 LUFS, os trovões ao longe entre −35 e −37 e os
principais entre −26 e −33. Afinam-se a ouvir, no painel de áudio do Godot.

O relâmpago é a luz que um nó `LightningFlash` (`scenes/others/ambience/lightning_flash.tscn`)
desenha sobre o fundo do nível: um shader, desenhado como o último filho do nó Backdrop (como as
brasas do vento), ilumina de cor-de-rosa (1,0; 0,45; 0,82) o que o fundo mostra, mais do lado de
onde veio o relâmpago, sem tocar na rocha onde se joga nem na personagem. É uma primeira versão,
feita para ser substituída: o `ThunderLayer` só anuncia cada relâmpago (com um sinal), e outro
shader com os mesmos parâmetros, ou outro nó que ouça o mesmo sinal, muda o aspeto sem mexer no som.
Ficaram de lado tingir todo o fundo, que não mostra de que lado veio a luz, e uma camada de luz à
frente de tudo, que parece o flash de uma câmara e é mais agressiva para quem é fotossensível. Numa
imagem do nível 1 durante o primeiro relâmpago, vindo da esquerda, o fundo fica rosa, mais claro à
esquerda, e a rocha, a personagem e as indicações do tutorial ficam como estavam.

A luz segue a forma de cada trovão. Medidos em janelas de 50 ms, o `thunder_1` é um estalo
próximo: forte desde os primeiros 50 ms, com uma segunda explosão entre 0,6 e 0,75 s, e já 24 dB
abaixo do pico a 1,5 s. O `thunder_2` é um trovão que rola, com o pico 8,8 dB abaixo: o golpe
principal aos 0,4 s, forte até 1,4 s, duas subidas aos 1,9 e 2,6 s, e apaga-se até cerca de 4,5 s.
Um script fora do repositório transforma esta medição na curva de luz de cada `ThunderStrike`, duas
vezes mais rápida do que o som: cada pico forte (pelo menos 5 dB acima das quebras à sua volta e a
menos de 12 dB do pico do ficheiro) é um clarão, que sobe em 25 ms e cai para cerca de um terço em 0,12 s, e
o rolar do trovão é um brilho mais fraco por baixo. O brilho segue a raiz quadrada da amplitude, mais
próxima do que se vê e do que se ouve do que uma relação direta. O `thunder_1` dá dois clarões, aos
0,09 e 0,33 s, com o brilho máximo, e apaga-se em 1,9 s; o `thunder_2`, com 0,60 do brilho, sobe
num brilho que rola durante 0,35 s, tem três clarões, aos 0,40, 0,70 e 0,97 s, e apaga-se em 2,8 s.
As curvas podem ser corrigidas à mão no Inspector.

Por causa da fotossensibilidade, nada pisca mais de três vezes num segundo (critério da WCAG). O
script só mantém um clarão se nenhum segundo ficar com mais de três e se estiver a pelo menos 0,2 s
de outro; contando como um clarão uma subida e uma descida de pelo menos um décimo do brilho máximo,
o `thunder_1` pisca 2 vezes e o `thunder_2` 3 vezes no segundo em que mais pisca.

O `test_thunder.gd` verifica que os três buses dos trovões enviam para o Thunder, e este para o
Ambience, que os dois buses com lado têm um Panner e que o do fundo da trovoada é o mais baixo; que,
em 16 relâmpagos, cada trovão chega dentro do atraso pedido depois da sua luz, com o mesmo som, do
mesmo lado, com o pan e o tom pedidos, que os relâmpagos ficam entre o intervalo mais curto e o mais
longo e vêm dos dois lados; que `stop()` suspende os relâmpagos mas não um trovão já anunciado, e a
pausa suspende os dois; que a luz se desenha em último lugar no fundo, vem do lado do relâmpago,
segue a curva do relâmpago frame a frame e apaga-se quando ela acaba; que uma camada de ambiente com
Side Pan põe cada som para um lado, dentro dos limites; que os dois relâmpagos do nível 1 não piscam
mais de três vezes num segundo; e que as três camadas do nível 1 têm os intervalos, os ficheiros, os
buses e os lados acima. Se a luz e o som combinam confirma-se a jogar.

#### Sons no mundo: o fogo e as suas brasas

O som de uma coisa do mundo, como uma fogueira ou um cão-demónio, é um nó
`SoundEmitter` (`scenes/others/ambience/sound_emitter.tscn`): um som contínuo em ciclo (Loop) e,
por cima dele, sons soltos (One Shots) a momentos ao acaso, para que o ciclo não se reconheça. O
emissor anda com a coisa, por isso serve também para o que se mexe.

O volume depende da distância entre a coisa e o ouvido, que é a personagem do nível onde o emissor
está (sem nível, como numa cena aberta sozinha, o centro do ecrã; o campo Ear pode apontar outro).
Dentro de Near Distance, ouve-se como junto à coisa; daí até Hearing Distance, desce como diz a curva
Falloff, que se desenha no Inspector; a partir de Hearing Distance, cala-se. Sem curva própria, o
emissor usa uma que desce cerca de 6 dB de cada vez que a distância duplica, como ao ar livre, e se
cala no fim: metade (−6 dB) a um quinto do caminho, um quarto (−12 dB) pouco antes do meio, um
décimo (−20 dB) a três quartos, e zero no fim. O emissor acerta o volume dos seus leitores a cada
frame e desliga a atenuação do próprio Godot; o lado (esquerda e direita) continua a ser o do Godot,
pelo ponto do ecrã onde a coisa aparece. O fogo ouve-se até 900 px e por inteiro até 120 px.

Antes, o volume era o do Godot: ouvia-se a partir do centro do ecrã, (1 − distância / 1 500 px)
elevado a 1,5. Com as fogueiras do protótipo a 1 000 a 1 300 px umas das outras, ouviam-se sempre
duas ou três ao mesmo tempo: numa passagem medida ao longo de uma fila, a soma ia de −0,7 dB junto
a uma fogueira a só −4,5 dB a meio caminho da seguinte, uma diferença de 3,8 dB, que mal se ouve. E
o centro do ecrã nem sempre segue a personagem: a câmara para nos limites das zonas e não se mexe
dentro da sua janela, e aí aproximar-se do fogo não mudava nada. Medido pelo `test_sound_emitter.gd`
com a câmara parada, de junto a uma fogueira até meio caminho da seguinte (1 296 px), a soma das
fogueiras descia 0,0 dB; agora, com a colocação atual (1 038 px entre as duas), desce 10,2 dB.
Ficaram de lado ouvir a partir do centro do ecrã, mantendo o problema da câmara parada, e pôr um
`AudioListener2D` na personagem, que mudaria também o lado e o volume de todos os outros sons 2D do jogo.

O emissor só toca o ciclo enquanto o ouvido está mais perto do que Hearing Distance, e só o desliga
100 px mais longe (Hearing Margin), para que andar nessa fronteira não o ligue e desligue a cada
frame. Assim, das 167 fogueiras do nível 1, só as próximas tocam (no máximo 4 ao mesmo tempo, em 41
pontos do percurso), e as outras não gastam processamento a descodificar o ficheiro. O ciclo começa
num ponto ao acaso, para que duas fogueiras nunca toquem em passo. O ficheiro importa-se sem ciclo,
como o Godot faz por omissão; o emissor toca uma cópia que repete, sem alterar o ficheiro nem a sua importação.

Um ficheiro pode acabar numa cauda, como a reverberação do último momento. O `fire_base_layer.ogg`
(15,5 s) é estável até aos 10,735 s, onde o som direto para de repente, e os 4,8 s seguintes são só
a reverberação a morrer; o ficheiro, exportado do FL Studio, não traz marcas de ciclo. Repetido
inteiro, a cada volta o fogo morria na cauda e calava-se uns segundos. Com Loop End, cada passagem
toca até ao fim, cauda incluída, e a seguinte começa em Loop Start quando a anterior chega a Loop
End, por cima da cauda dela, no mesmo leitor (até três ao mesmo tempo). Medido na mistura do Godot,
começando aos 10 s, o fogo mantém-se entre −41 e −38 dB através de Loop End; antes caía 27 dB em
2,5 s.

Os sons soltos vêm, em média, a cada Interval (por omissão, 4 s), com cada espera sorteada até
Deviation para cada lado (1,5 s: entre 2,5 e 5,5 s), e só enquanto o emissor se ouve. Escolhe-os um
`AudioStreamRandomizer`, que não repete o anterior e lhes varia o tom até 5 % e o volume até 2 dB.
Cada um vem um pouco ao lado da coisa, até Pan Spread do campo estéreo para cada lado (0,1: um
equilíbrio de 50/50 passa, no máximo, a 40/60). O Godot não tem um controlo de panorâmica nos
leitores 2D: o lado de um som vem do ponto do ecrã onde está, e um som a uma largura de ecrã do
centro desloca-se 0,25 do campo estéreo. Por isso, o som solto toca deslocado para o lado (cerca de
590 px do mundo com o zoom de 1,3 das zonas de câmara do nível 1), com o volume da coisa: como o
emissor calcula o volume pela distância da coisa ao ouvido, o lado só muda a panorâmica. A conta foi
confirmada na mistura do Godot: um som 400 px à direita do centro saiu 1,232 vezes mais forte à
direita do que à esquerda, como a conta diz. Pela mesma conta, um som junto à borda do ecrã fica a
62,5/37,5 (cerca de 4,4 dB), o que nas colunas de um portátil quase não se ouve; a força da
panorâmica de todos os sons 2D é Project Settings › Audio › General › 2D Panning Strength (0,5, o
valor do Godot), e a de um só leitor o seu Panning Strength. As fogueiras do nível 1 têm-no a 0
(`FIRE_SOUND_PANNING`, no rig): o ciclo e os estalos delas soam ao centro, só com o volume a dizer a
distância, e o desvio descrito acima fica para os outros emissores. O emissor conta o tempo real, como os fundos, e a pausa
suspende-o. A exceção é o mapa grande: os fundos e o som contínuo dos emissores estão no grupo
`plays_in_pause`, e o mapa manda-os continuar enquanto está aberto (`set_plays_in_pause()`).

Ficaram de lado deslocar o som solto só dentro da largura da chama (10 % da largura do ecrã, cerca
de 190 px, mudaria o equilíbrio apenas 0,025, o que não se ouve); um efeito de panorâmica num bus
por som solto, porque os buses são de todo o projeto e dois estalos de fogueiras diferentes ao
mesmo tempo partilhariam o mesmo; e tocar todas as fogueiras sempre, deixando o Godot silenciar as
distantes, porque as 167 continuariam a descodificar o ficheiro.

A cada som solto, o nó `RisingEmbers` (`scenes/others/ambience/rising_embers.tscn`), que ouve o
emissor, lança 4 ou 5 brasas (Count, no nó `RisingEmbers` da cena do fogo) da metade da chama de
onde o som se ouve. Cada uma sai com velocidade
(70 a 160 px/s) e ângulo (até 25° da vertical, para cada lado) próprios, com o estalo; depois o
calor leva-a para cima, mais devagar à medida que arrefece, e a turbulência (ruído de curl)
desvia-a; apaga-se ao fim de 1,5 a 3 s.

O aspeto segue o da chama, e não o das brasas do vento. A chama é uma animação desenhada, plana,
com um contorno escuro, pintada pela rampa de cor do fogo (de um vinho escuro, pelo magenta e o
rosa, até um pêssego); as faíscas desenhadas na própria animação são pequenas lascas cor-de-rosa
com esse contorno. As brasas do fogo são também lascas planas: pequenos triângulos irregulares (7 a
14 px de comprido; nas fogueiras do nível 1 ficam com 4 a 8 px, o mínimo que o rig permite, com o
contorno na mesma proporção), cada um com a sua forma, contornados no vinho mais escuro da rampa, que rodam ao subir. A
cor vem do calor, pelas cores da rampa do fogo: saem entre o rosa e o pêssego, passam ao magenta ao
arrefecer e desvanecem-se antes de chegar ao vinho, como as faíscas da chama, que se apagam ainda rosadas; e encolhem para 40 % à medida que ardem. A primeira versão usava o aspeto das
brasas do vento, pontos luminosos laranja com halo e rasto: numa imagem do jogo, ao lado da chama
rosa e desenhada, liam-se como de outro jogo. Numa segunda imagem, as brasas já frias ficavam
triângulos escuros, que pareciam cinza; por isso desvanecem-se ao arrefecer. Ficou de lado manter
os pontos luminosos e mudar só a cor, porque continuariam a ler-se como luz fotográfica ao lado de
uma chama desenhada. Desenhavam-se, como as do vento, numa camada própria (`CanvasLayer` 1), e
passavam por isso à frente da rocha e das partes pretas do cenário, o que o playtest de 5/12
apontou. Agora o nível diz-lhes onde desenhar (RisingEmbers › Draw In, que o `LightingRig`
atribui): no protótipo de iluminação, o nó `ProtoFireParticles`, o mesmo das faíscas da chama, que
fica antes dos tiles, pelo que a rocha, o rebordo de pedra e o primeiro plano as tapam. O brilho não
muda: as brasas desenham-se sem luz (`LIGHT_MODE_UNSHADED`), e o renderer não aplica a escuridão do
protótipo (`CanvasModulate`) ao que se desenha sem luz. O `test_fire_embers_behind_rock.gd`
verifica a ordem de desenho e que as brasas continuam sem luz. Sem Draw In, o `RisingEmbers` cria a
camada própria quando precisa dela. Até 15/12 era ele próprio um `CanvasLayer`, que no nível ficava
vazio e custava tempo em cada frame, um por fogueira (ver "Fogos do nível 1 e fundo vivo"). No
protótipo, uma fogueira que o homem não vê não lança brasas, mas ouve-se, tal como a sua luz se vê à volta das esquinas.

Para não parecerem paradas, cada brasa arde: tem um pequeno brilho (bloom), um halo suave somado por
cima dela, com 2,6 vezes o seu comprimento, que cintila ao seu próprio ritmo (5 a 11 Hz) e enfraquece
ao arrefecer; e a sua cor sobe até 12 % mais quente com a cintilação, sem nunca ficar mais fria do
que o seu calor. O brilho desenha-se noutra camada de desenho, por cima das lascas, em modo aditivo,
e o seu acaso é independente do do voo, pelo que o voo das brasas ficou igual. Numa imagem do
protótipo, as lascas quentes têm um halo rosado ténue, e as frias apagam-se sem ele.

O fogo é a cena `scenes/others/ambience/fire_sound.tscn`, que junta o emissor e as brasas com os
ficheiros em `assets/audio/textures/fire/`: o ciclo `fire_base_layer.ogg` (15,5 s) e quatro estalos
em `crackles/`, de 0,9 a 2,9 s. O rig de iluminação põe um em cada fogueira do nível (167), com as
brasas a sair da metade central da chama, entre 50 e 85 % da sua altura. Dá-lo só às 86 fogueiras com
a luz grande deixava as outras caladas e sem brasas. Com o som em todas, em 41 pontos do percurso, o
mais alto sobe 0,5 dB, a mediana 0,1 dB, e os pontos sem nenhum fogo a ouvir-se passam de 5 para 2.
Os sons tocam no bus Fire, que envia para o Ambience: seguem o volume do ambiente nas opções e baixam
com os alertas.

O `test_sound_emitter.gd` verifica que, fora de um nível, o emissor ouve a partir do centro do ecrã;
que o ciclo só toca dentro de Hearing Distance, continua na margem e para além dela, com a atenuação
do Godot desligada; que repete sem alterar o ficheiro, e que dois emissores começam em pontos
diferentes; que o ciclo do fogo continua através de Loop End, medido na mistura; que, em 30 sons
soltos, cada espera fica dentro de Deviation de Interval e há sons dos dois lados; que, pelas contas
do próprio Godot, com o zoom 1,3 e a coisa em vários pontos do ecrã, cada som solto desloca o
estéreo pelo seu lado de Pan Spread e soa tão alto como da coisa, também com o ouvido em movimento;
que, medido na mistura do Godot, um som solto à direita desloca o estéreo 0,100 e soa 1,000 vezes
tão alto como o ciclo; e que, com um ouvido próprio, o volume segue a curva de omissão em cada um dos
seus pontos, ou uma curva própria. Verifica ainda que desligado se cala, que a pausa suspende os sons
soltos, que o fogo tem os seus ficheiros e tempos, que cada uma das 167 fogueiras tem o seu som, sem
desvio para os lados e com as brasas a sair da chama, e que as fogueiras ouvem a partir da
personagem. O `test_rising_embers.gd` verifica, em 18 estalos, que cada um lança 1 ou 2 brasas, o
Count de omissão do nó (8 lançaram 1 e 10 lançaram 2), da sua metade da chama; que cada estalo do som
do fogo lança 4 ou 5 (os dois estalos medidos lançaram 5); que todas sobem (de 71 a 262 px), 89 % acabam pelo menos 15 px para um lado (17 para a esquerda e 8 para a
direita), afastam-se da linha reta 14 px (mediana) e a mais rápida sobe 2,8 vezes mais depressa do
que a mais lenta; que se apagam dentro da sua vida e não fica nenhuma; que uma fogueira escondida
não lança nenhuma; que a pausa as suspende; que as cores das brasas do fogo são todas da rampa
da chama, com o contorno no seu vinho mais escuro; e que o brilho de cada brasa se desenha depois
dela, em modo aditivo, varia 76 % no primeiro segundo e cai de 0,135 para 0,047 do primeiro ao
último terço da sua vida. Se o fogo soa bem, e se as brasas se veem bem, só se confirma a jogar.

#### Sons no mundo: os cães-demónio

Os sons próprios dos cães, em `Projeto/assets/audio/sfx/demons/velvet/`, usam o mesmo emissor do fogo: o
volume vem da distância entre o cão e a personagem, e o lado, do ponto do ecrã onde o cão aparece.
Cada cão tem cinco, cada um num nó `SoundEmitter` próprio, filho do nó `DemonSounds`:

| Som | Quando toca | Ficheiro |
|---|---|---|
| Alert | Ao reparar na personagem, com o "!". | `demon_dog_alert.wav` (1,8 s), no bus Alerts |
| Latch | Quando o som de alerta acaba, mais Latch Gap (0 s), se o cão ainda a perseguir; não toca se, entretanto, desistiu, a foi procurar ou foi atirado. | `demon_dog_latch_1.wav` (1,2 s) ou `demon_dog_latch_2.wav` (2,4 s), ao acaso |
| Jump | Ao saltar para um degrau, ao descer de uma borda e, com Jump On Lunge, ao atirar-se à personagem. | `demon_dog_jump.wav` (0,13 s), provisório |
| Attack | Quando uma mordida ou um salto acerta na personagem, também quando a agarra. | `demon_dog_attack.wav` (0,18 s), provisório |
| CrucifixHit | Quando o crucifixo o atira; não quando a personagem se solta dele, nem enquanto o crucifixo o continua a empurrar no ar. | `demon_dog_cruci_hit_1.wav` (1,8 s) ou `demon_dog_cruci_hit_2.wav` (1,4 s), ao acaso, com o tom a variar até 4 % |

Os quatro últimos tocam no bus SFX. Ouvem-se por inteiro até 150 px (Near Distance) e calam-se aos
1 200 px (Hearing Distance), com a curva de omissão do emissor. Cada um liga-se e desliga-se no seu
Enabled, e o volume, as distâncias e a curva acertam-se no próprio nó. Cada cão toca-os com a sua
voz, como os bips. Os dois sons provisórios são cópias de sons da personagem, tocadas 1,3 vezes
mais depressa (cerca de 4,5 meios-tons acima, e por isso mais curtas) e cortadas com um
desvanecimento: o salto vem de `player_jump.wav` (0,28 s) e o ataque de `hard_land.wav` (0,38 s).
Para os trocar, basta substituir o ficheiro.

Os bips provisórios continuam nos seus lugares do `DemonSounds` e só tocam, no leitor `Cue`, com
Play Beeps. Com Use Old Alert, o alerta volta a ser o bip antigo, e o Latch toca depois dele.

Antes, todos os sons de um cão tocavam num só leitor, e cada som novo parava o anterior. Com bips de
0,14 s, nunca se notou; com um alerta de 1,8 s e sons de até 2,4 s, um salto logo a seguir ao "!"
cortaria o alerta a meio. Por isso, cada som tem o seu leitor. O nível 1 tem 99 cães, e cinco
emissores em cada um mediriam a distância perto de 500 vezes por frame. Com Plays On Its Own
desligado, um emissor sem ciclo só toca quando o cão lho pede e dorme entre sons, sem
processamento; acorda só enquanto o som dura, para lhe acertar o volume.

A escolha entre dois ficheiros e a variação do tom vêm do gerador de números do próprio cão, como
nos bips: o `AudioStreamRandomizer` do Godot tira números do gerador global, de onde cada demónio
tira a sua semente (ADR 0040). O randomizer fica no Inspector como a lista dos ficheiros, com os
seus pesos e o seu Random Pitch, que o `DemonSounds` lê; o seu Random Volume Offset não se usa. Por
passo de física, todos os cães juntos começam no máximo 3 alertas, 2 saltos, 2 ataques e 2 golpes
do crucifixo (Max Notice Sounds, Max Leap Sounds, Max Attack Sounds e Max Hit Sounds Per Step),
contados à parte, para que um bando se ouça como um só sem calar um alerta.

Ficaram de lado: um só leitor com várias vozes, porque no Godot mudar o ficheiro de um leitor para
o som que estava a tocar; leitores simples com a atenuação do Godot, que se ouve a partir do centro
do ecrã e quase não muda com a distância (ver o fogo); e deixar o randomizer escolher, porque
mudaria as sementes dos demónios.

O `test_demon_sounds.gd` verifica, em 17 casos, que a cena tem os cinco sons com os seus ficheiros e
buses, a dormir, e os bips desligados nos seus lugares; que nenhum bip toca por omissão; que cada
som toca no seu momento e que o salto não corta o alerta; que o golpe do crucifixo só toca quando o
crucifixo atira o cão, e uma vez por arremesso, e que em 24 golpes se ouviram os dois ficheiros; que
o Latch começou 1,700 s depois do alerta, para 1,716 s esperados (o alerta ao tom desse cão), 2,250 s
para 2,253 s com Latch Gap 0,5 s e 0,133 s para 0,146 s depois do bip antigo, e que não tocou nos
cães que voltaram ao posto, foram procurar ou foram atirados; que cada som se cala com Enabled
desligado; que os limites por passo se cumprem; e que fazer um cão e tocar todos os seus sons não
tira números do gerador global. Se os sons dos cães soam bem, só se confirma a jogar.

#### A física do guloso: ressalto, jorro e poças

- **Ressalto.** O topo do ressalto fica sempre à mesma altura acima do guloso, seja qual for a queda e
  o ponto do corpo em que a personagem aterra. Antes contava-se de onde ela lhe tocava, e o topo
  variava 26 px (`test_glutton_bounce.gd`).
- **Jorro.** Procura o chão em troços de 512 px, a começar na boca. Antes procurava de uma vez até
  20 000 px: o Godot divide a procura em 256 passos, cada um ficava com 78 px, e o jorro saltava
  chãos com um tile de espessura e caía através deles (`test_glutton_vomit.gd`).
- **Poças.** Ao nascer, uma poça procura o seu chão de meio em meio tile e só olha de 4 em 4 px onde
  ele acaba. A forma é a mesma, com menos raios.

Tempo de frame no nível 2 iluminado, com janela de 1920 × 1080, sem sincronização vertical, em duas
séries de medições:

| Sítio | Antes | Depois |
|---|---|---|
| Fase 3, com 8 gulosos a menos de 1000 px | 12,1 e 12,4 ms | 5,6 e 6,9 ms |
| Fase 3, com 7 gulosos a menos de 1000 px | 11,8 e 11,6 ms | 5,5 e 7,0 ms |

A maior parte do ganho vem dos respiradouros, que pesavam em todo o nível (ver "Vento: respiradouros").

#### Sons no mundo: o guloso, os portões, os imps e as plataformas

**O jorro.** O jorro do guloso tem um nó `Sound` (`vomit_pour_sound.gd`) que o lê em cada passo de
física, como o desenho; por isso, o salpico ouve-se no passo em que o desenho do salpico aparece.
Tem dois lugares para cenas de `SoundEmitter`, como a `fire_sound.tscn`; um lugar vazio não toca
nada. O Splash Sound tem a `vomit_pour_splash_sound.tscn`, com um som solto e sem ciclo. O Pour
Sound está vazio de propósito: o som da boca é um só ficheiro, com o aviso no princípio, e toca no
guloso, que avisa antes de haver jorro (ver "Os sons do guloso", abaixo).

| Lugar | Ciclo | Som solto |
|---|---|---|
| Pour Sound, na boca | enquanto a boca deita, a entrar em Fade In (0,05 s) e a sair em Fade Out (0,3 s) | uma vez, quando começa |
| Splash Sound, onde o jorro cai | da primeira queda até a cauda chegar ao chão | sempre que o jorro bate no que tem por baixo |

O ponto de queda vem do `ShapeCast2D` com que o jorro já procura onde parar, e o emissor do salpico
segue-o. A altura da queda muda o momento do salpico sem contas à parte: 0,45 s depois de a boca
começar, para 120 px de queda, e 0,83 s para 600 px, medidos no teste. O salpico volta a tocar
quando muda o que está por baixo: o chão, a personagem, quando entra no jorro e ele lhe bate na
cabeça, ou o alcance do crucifixo, que o segura no ar. O sinal `splashed` diz onde e em quê, para
mais tarde haver um som para cada um. Dois salpicos ficam pelo menos Min Hit Gap (0,15 s)
afastados, como quando a personagem salta dentro do jorro; um salpico retido toca quando o
intervalo acaba, se o jorro ainda bater no mesmo sítio. O jorro apaga-se no passo em que a cauda
chega ao chão. Para o salpico não se cortar aí, o nó sai do jorro quando ele começa e fica ao seu
lado: desvanece os ciclos e apaga-se quando o último som solto acaba. Os emissores ouvem-se a
partir da personagem, como o fogo e os cães, e é o jorro que decide quando tocam os sons soltos
(Plays On Its Own desligado).

Ficaram de lado sinais no próprio jorro (`landed`, `drained`): mexiam no script do jogo e podiam
desencontrar-se do desenho, que lê o jorro da mesma forma que o nó do som.

**Os sons do guloso.** O nó `GluttonSounds` (`glutton_sounds.gd`), filho do guloso, tem um
`SoundEmitter` por som, como o `DemonSounds` dos cães. Cada um só toca quando o nó lho pede, ouve-se
a partir da personagem (por inteiro até 150 px, calado aos 1 200 px) e tem o seu bus, filho do bus
Glutton, que segue para o Demon. Os ficheiros estão em `Projeto/assets/audio/sfx/demons/glutton/`:

| Som | Quando toca | Ficheiro |
|---|---|---|
| Bounce | cada vez que o guloso atira a personagem ao ar, no topo dele | `glutton_bounce.wav` (0,88 s) |
| Pour | uma vez por jorro, Pour Lead (0,5 s) antes de o jorro começar, porque o ficheiro abre com o aviso | `glutton_puke_pour.wav` (3,40 s) |
| Splash Sound, no jorro | sempre que o jorro bate no que tem por baixo | `glutton_puke_splash.wav` (0,92 s) |
| Spit | quando cospe, na boca | `glutton_spit.wav` (0,40 s) |
| SpitSplash | onde o cuspo bate: no chão, numa parede ou na personagem | `glutton_spit_splash.wav` (0,89 s) |

O Pour conta a partir do aviso. Com o aviso de hoje (0,5 s), começa um passo de física depois dele;
com um mais longo, espera; com um mais curto, começa com ele e salta o princípio do ficheiro. Em
todos, o jorro começa 0,50 s dentro do som, medido com avisos de 0,25, 0,5 e 1,0 s. Se o encanto
paralisa o guloso durante o jorro, o som desvanece em Cut Fade (0,15 s); durante o aviso, um som que
ainda não começou já não toca. Quando o jorro acaba sozinho, o som segue até ao fim.

O SpitSplash vem de dois sinais novos: o guloso anuncia cada cuspo que lança (`spat`) e o cuspo diz
onde bateu e se foi na personagem (`landed`). O nó tem Top Level ligado, para o salpico ficar onde o
cuspo caiu enquanto o guloso anda. As gotas que saltam do jorro e o que escorre das poças não tocam,
porque são parte do jorro e da poça.

Ficou de lado tocar o som da boca no nó `Sound` do jorro: o jorro só nasce depois do aviso, e o
aviso e o jorro teriam de ser dois ficheiros.

**Os portões.** Os sons estão em `Projeto/assets/audio/sfx/gates/` e tocam nos buses GateLever e
GateMove, filhos do bus Gates, que segue para SFX:

| Som | Quando toca | Ficheiro |
|---|---|---|
| LeverSound, no ativador | quando a personagem o usa (numa portagem, quando paga); não quando um ponto de gravação o repõe já usado | `lever_use.wav` (1,5 s) |
| MoveSound, no portão | quando começa a abrir ou a fechar; não quando um ponto de gravação o põe aberto de uma vez | `gate_open_close.wav` (1,25 s) |
| MoveSound, nos portões rotativos do nível 3 | quando abre ou fecha numa troca de cor; não quando o nível começa, nem quando a personagem volta depois de morrer | `gate_open_close.wav` |

Ao contrário do fogo e dos cães, estes sons tocam em leitores simples do Godot, que se ouvem a partir
do centro do ecrã. Numa cena de câmara, o portão abre quando a câmara chega a ele, longe da
personagem: ouvido a partir da personagem, quase não se ouviria. O LeverSound ouve-se até 4 000 px
(Max Distance), para não se perder enquanto a câmara mostra o portão.

O nível 3 tem 141 portões rotativos, e cada troca de cor mexe dezenas ao mesmo tempo. Um som por
portão somaria dezenas de cópias iguais no mesmo instante. Por isso, o `RouteRotation` junta,
durante Sound Gather Time (0,05 s), os portões que se mexeram na troca (os que fecham começam um
passo depois dos que abrem) e toca só os Sounds At Once (2) mais próximos do centro do ecrã. Um
portão que esperou que a personagem saísse para fechar toca quando fecha.

**Os imps.** O roubo tem dois sentidos, e cada um tem o seu som, num leitor simples do imp. Os
ficheiros estão em `Projeto/assets/audio/sfx/demons/imps/`:

| Som | Quando toca | Ficheiro |
|---|---|---|
| StealSound | quando a personagem rouba o saco ao imp | `imp_coin_steal.wav`, no bus ImpCoinSteal |
| AttackSound | quando a mão do imp acerta na personagem e lhe tira uma moeda, no mesmo passo de física | `imp_attack.wav` (0,21 s), provisório, no bus ImpAttack |

O `test_imp_snatch.gd` verifica que o AttackSound fica calado durante o roubo ao imp e a perseguição,
e que toca no passo em que a moeda sai da personagem.

**As plataformas que desabam.** O nó `Sounds` da plataforma (`collapsing_platform_sounds.gd`) tem um
`SoundEmitter` por som, ouvido a partir da personagem e calado aos 1 200 px, no meio da plataforma. Os
ficheiros estão em `Projeto/assets/audio/sfx/platforms/`:

| Som | Quando toca | Ficheiro |
|---|---|---|
| Collapse | no passo em que a plataforma começa a rachar, 0,6 s antes de desaparecer | `platform_collapse.wav` (1,39 s), no bus PlatformCollapse |
| Regen | no passo em que a plataforma volta | `platform_regen.wav` (1,00 s), no bus PlatformRegen |

Os dois sons seguem os sinais da plataforma (`collapsing` e `came_back`), e não a aterragem. Quem
salta logo ao pousar não a ativa: com 1 ou 2 passos de física em cima dela, não racha nem se ouve
nada; a partir do terceiro, racha e ouve-se, mesmo que a personagem já tenha saltado. Tocar o som na
aterragem ficou de lado porque se ouviria uma plataforma a partir que afinal aguentava.

O `test_platform_sounds.gd` verifica, em 4 casos, que cada som toca uma vez, no passo do seu sinal e
a partir do meio da plataforma; que um salto 1 passo depois de pousar não a parte nem se ouve, e um
2 passos depois parte-a e ouve-se; e que uma plataforma que não volta nunca toca o Regen.

**O estômago.** Os dois sons estão em `Projeto/assets/audio/sfx/player/` e tocam em leitores simples
da cena do estômago, sem distância, porque são da personagem:

| Som | Quando toca | Ficheiro |
|---|---|---|
| ChompSound | no início de uma dentada que come | `stomach_chomp.wav` (1,67 s), no bus PlayerChomp |
| MissSound | no início de uma dentada em falso | `stomach_chomp_miss.wav` (1,04 s), no bus PlayerChompMiss |

Os ficheiros começam com a boca a abrir, por isso partem com a tecla. No da dentada, o estalo dos
dentes está aos 0,30 a 0,33 s, e a boca fecha-se no desenho aos 0,30 s. O MissSound toca até duas
vezes ao mesmo tempo, porque a personagem pode voltar a morder 0,25 s depois e o ficheiro ainda se
ouve até aos 0,4 s. O `test_stomach.gd` verifica que cada dentada toca só o seu som e que, durante a
digestão, a tecla não toca nenhum.

O `test_vomit_pour_sound.gd` verifica, em 3 casos, que o salpico chega no passo em que o jorro cai,
no topo do chão, para as duas alturas; que volta a tocar quando a personagem entra no jorro (96 px
acima do chão, na cabeça) e quando sai; e que os ciclos seguem o jorro, que o nó sai dele, ainda
se ouve quando o jorro acaba e se apaga a seguir. O `test_glutton_sounds.gd` verifica, em 6 casos,
que o jorro começa sempre 0,50 s dentro do som; que o encanto o corta e o fim do jorro não; que o
cuspo se ouve na boca e o salpico onde ele bate, uma vez cada, no chão e na personagem; que cada
ressalto toca uma vez (4 em 240 passos); que o salpico do jorro toca onde ele cai; e que cada som
tem o seu ficheiro e o seu bus. O `test_gate_sounds.gd` verifica, em 3 casos, os
momentos dos três sons, e que, numa troca de seis portões, só tocam os dois mais próximos do centro
do ecrã. Se os sons soam bem, só se confirma a jogar.

#### Sincronia dos sons da personagem e do crucifixo

Cada som toca no passo de física do acontecimento (salto, aterragem, erguer ou baixar o
crucifixo) ou, nos passos, no frame da animação em que o pé assenta. A latência de saída do áudio,
medida no Godot com o controlador WASAPI do Windows, é de 10,7 ms. O desfasamento que se sentia
estava nos ficheiros, medidos amostra a amostra:

- Cada um dos três ficheiros de passos tinha dois impactos, o segundo 143 a 145 ms depois do
  primeiro e só 3 a 9 dB mais baixo, separados por um silêncio a −50 dB. A correr a 600 px/s, com um
  passo a cada 220 px (367 ms), ouviam-se quatro batidas por ciclo onde se veem dois pés. Cada
  ficheiro foi cortado nesse silêncio em dois sons de um só impacto, `footstep_1.wav` a
  `footstep_6.wav`, o que também duplica a variedade.
- Nenhum passo se perdia: no nível 1, cada pé que assenta no desenho dispara o som e o som
  começa. Mas os seis ficheiros diferiam 7 dB entre si (nos 10 ms mais altos, de −34,0 a
  −27,1 dBFS), e cada passo chega ao bus SFX 8 a 13 dB abaixo do ficheiro: a distância ao centro do
  ecrã tira 2 a 5 dB e o panorama 2D cerca de 6 dB, porque o Godot toca um som 2D centrado a metade
  do nível em cada coluna. Com o ambiente, que oscila devagar entre cerca de −57 e −37 dBFS, os
  passos mais baixos ficavam apenas 3 dB acima dele e perdiam-se. Os seis ficheiros foram
  igualados ao mais alto (+0 a +6,9 dB, com picos até −16 dBFS), e o volume dos passos passou a ter
  um campo próprio, Footstep Volume (0 dB). Medidos no nível 1, a correr, os passos chegam agora
  ao bus a −35,5 a −39,1 dBFS, 9 a 19 dB acima do ambiente no instante de cada um, e continuam
  abaixo do salto e da aterragem suave, cujos ficheiros, que fazem o mesmo caminho até ao bus, são
  1,4 e 3,6 dB mais altos.
- O salto e três sons do crucifixo ganham corpo tarde, enquanto a imagem muda de imediato: o salto
  chega ao máximo aos 60 ms, o erguer aos 120 ms, o baixar sobe durante 80 ms e o som de crucifixo
  disponível fica abaixo de −50 dBFS nos primeiros 107 ms. Cada um começa agora a meio do ficheiro,
  num ponto afinável no Inspector: o salto a 0,03 s, o erguer a 0,07 s, o baixar a 0,03 s e o
  disponível a 0,1 s. Os ficheiros não mudam. O Godot começa o som de imediato nesse ponto, sem
  entrada gradual (confirmado numa captura da mistura), e o salto do silêncio para a primeira
  amostra fica entre −39 e −84 dBFS, pelo menos 17 dB abaixo do pico de cada ficheiro.
- As aterragens não mudaram: chegam a 4 dB do máximo nos primeiros 10 ms.

O `test_player_sounds.gd` verifica que cada som de passo, lido do ficheiro, tem um só impacto e
que os seis diferem 1 dB no máximo, que cada passo toca em Footstep Volume e que o salto começa em
Jump Start; o `test_crucifix_sounds.gd`, que o erguer, o baixar e o som de
disponível começam no seu ponto. Se a sincronia está certa confirma-se a jogar.

### Convenções de código

- GDScript com tipagem estática em variáveis, parâmetros e retornos. O código tipado gera bytecode
  mais rápido.
- Composição em vez de herança: comportamentos como vida, dano ou movimento vivem em nós-componente
  reutilizáveis, e não numa cadeia de subclasses.
- "Call down, signal up": um nó pai pode chamar métodos dos filhos, e um filho comunica para cima
  por sinal. Nunca `get_node("../..")`. No jogo, a única exceção é o crucifixo, explicada em
  "Crucifixo: componentes e modificadores de movimento". Fora do jogo, o overlay de depuração fere
  a personagem com o F4 (ver "Overlay de depuração").
- Valores de balanceamento em `@export` ou em `Resource`, e nunca como constantes no meio da lógica.
- Nomes em inglês; `snake_case` para ficheiros, funções e variáveis; `PascalCase` para classes e
  nós.
- Física e movimento em `_physics_process()`, incluindo qualquer deslocação de um nó. Em
  `_process()` fica apenas o que não altera posições, como texto e cores (ver Physics interpolation).

### Git

- Os ficheiros `*.import` e `*.uid` são versionados. Sem eles, quem clonar o repositório reimporta
  tudo e as referências entre recursos deixam de funcionar.
- `Projeto/.godot/` não é versionado: é uma cache local, regenerada na primeira abertura.
- `export_presets.cfg` é versionado (presets partilhados); `export_credentials.cfg` não é, porque
  contém chaves de assinatura.
- Recursos movem-se e renomeiam-se apenas no painel FileSystem do Godot, que atualiza as
  referências e os UIDs. O explorador de ficheiros do sistema não o faz.

## Créditos

A arte e o som sem linha nesta secção foram feitos pelo grupo. O jogo mostra os nomes
da equipa sem dizer quem fez cada peça (decisão do grupo, 3 de dezembro de 2026).

- Dialogue Manager 4.1.0, de Nathan Hoad. Licença MIT. Plugin de diálogo, em
  `Projeto/addons/dialogue_manager/`. https://github.com/nathanhoad/godot_dialogue_manager
- `icon.svg`, em `Projeto/`: o ícone que o Godot cria em cada projeto novo, a partir do logótipo do
  Godot, de Andrea Calabró (2017). Licença CC BY 4.0. Fonte: a entrada `misc/logo/*` do
  `COPYRIGHT.txt` do Godot (https://github.com/godotengine/godot/blob/master/COPYRIGHT.txt). Já não
  é o ícone do jogo (ver "Exportação para Windows"), mas continua no projeto e na exportação.
- `demon_alert.wav`, `demon_search.wav`, `demon_take_off.wav` e `demon_land.wav`, em
  `Projeto/assets/audio/sfx/`: bips provisórios gerados por síntese de ondas sinusoidais, sem
  material de terceiros. Saem quando chegarem os sons definitivos.
- `demon_dog_jump.wav` e `demon_dog_attack.wav`, em `Projeto/assets/audio/sfx/demons/velvet/`: cópias
  provisórias de `player_jump.wav` e `hard_land.wav`, tocadas 1,3 vezes mais depressa e cortadas,
  feitas com o ffmpeg. Saem quando chegarem os sons definitivos.
- `imp_attack.wav`, em `Projeto/assets/audio/sfx/demons/imps/`: cópia provisória de `coin_pickup.wav`.
  Sai quando chegar o som definitivo.
- `amb_layer_1.ogg` e `amb_layer_2.ogg`, em `Projeto/assets/audio/ambience/`, e os sons soltos do
  vento, em `Projeto/assets/audio/ambience/wind/`: os fundos e as rajadas de ambiente do nível 1,
  feitos por Diogo Veríssimo, do grupo, por edição e mistura de sons com licença CC0 (domínio público), que
  não pede atribuição e permite qualquer uso, incluindo o vídeo, as apresentações e o portefólio.
- `fire_base_layer.ogg`, em `Projeto/assets/audio/textures/fire/`, e os quatro estalos, em
  `Projeto/assets/audio/textures/fire/crackles/`: o som das fogueiras, feito por Diogo Veríssimo, do grupo,
  por edição de sons com licença CC0 (domínio público), que não pede atribuição e permite qualquer
  uso, incluindo o vídeo, as apresentações e o portefólio.
- Os seis trovões, em `Projeto/assets/audio/ambience/thunder/` (`thunder_1.wav`, `thunder_2.wav`,
  `thunder_background_1.wav`, `thunder_background_2.wav`, `thunder_spontaneous_backlayer_1.wav` e
  `thunder_spontaneous_backlayer_2.wav`): os trovões de ambiente do nível 1, feitos por Diogo Veríssimo, do
  grupo, por edição e mistura de sons com licença CC0 (domínio público), que não pede atribuição e
  permite qualquer uso, incluindo o vídeo, as apresentações e o portefólio.
- Os cinco sons dos cães-demónio, em `Projeto/assets/audio/sfx/demons/velvet/` (`demon_dog_alert.wav`,
  `demon_dog_latch_1.wav`, `demon_dog_latch_2.wav`, `demon_dog_cruci_hit_1.wav` e
  `demon_dog_cruci_hit_2.wav`): o alerta, o ataque depois do alerta e o golpe do crucifixo, feitos
  por Diogo Veríssimo, do grupo, por edição e mistura de sons com licença CC0 (domínio público), que não pede
  atribuição e permite qualquer uso, incluindo o vídeo, as apresentações e o portefólio.
- Os quatro sons dos espinhos, em `Projeto/assets/audio/sfx/spikes/` (`spikes_hit.wav`,
  `spikes_hit_2.wav`, `spikes_hit_3.wav` e `rattle.wav`): o toque nos espinhos e o restolhar das
  silvas quando passa uma rajada, com licença CC0 (domínio público), que não pede atribuição e
  permite qualquer uso, incluindo o vídeo, as apresentações e o portefólio.
- Os cinco sons do guloso, em `Projeto/assets/audio/sfx/demons/glutton/` (`glutton_bounce.wav`,
  `glutton_puke_pour.wav`, `glutton_puke_splash.wav`, `glutton_spit.wav` e
  `glutton_spit_splash.wav`): o ressalto, o jorro, o cuspo e os salpicos dos dois, feitos por Diogo
  Veríssimo, do grupo, por edição e mistura de sons do Freesound (https://freesound.org) com licença
  CC0 (domínio público), que não pede atribuição e permite qualquer uso, incluindo o vídeo, as
  apresentações e o portefólio.
- Os dois sons dos portões, em `Projeto/assets/audio/sfx/gates/` (`lever_use.wav` e
  `gate_open_close.wav`): a alavanca dos ativadores e o portão a abrir e a fechar, feitos por Diogo
  Veríssimo, do grupo, por edição e mistura de sons do Freesound (https://freesound.org) com licença
  CC0 (domínio público), que não pede atribuição e permite qualquer uso, incluindo o vídeo, as
  apresentações e o portefólio.
- Os dois sons das plataformas que desabam, em `Projeto/assets/audio/sfx/platforms/`
  (`platform_collapse.wav` e `platform_regen.wav`), e os dois do estômago, em
  `Projeto/assets/audio/sfx/player/` (`stomach_chomp.wav` e `stomach_chomp_miss.wav`): a plataforma a
  partir-se e a voltar, a dentada e a dentada em falso, feitos por Diogo Veríssimo, do grupo, por
  edição e mistura de sons do Freesound (https://freesound.org) com licença CC0 (domínio público),
  que não pede atribuição e permite qualquer uso, incluindo o vídeo, as apresentações e o portefólio.
- `level1_cave_map.png` e `level1_cave_shade.png`, em `Projeto/assets/sprites/backgrounds/`:
  imagens provisórias feitas a partir do mapa do nível 1, sem material de
  terceiros. A primeira dá a cor de cada área do fundo e a segunda escurece o fundo junto à rocha.
  Na zona da fase 3 e na sala da Asmodeu, foram repintadas por scripts fora do repositório que
  ajustam um modelo às imagens das fases 1 e 2 e só alteram os píxeis por onde essas zonas passam.
  A segunda foi também repintada, da mesma forma, à volta do poço do portão B (#473).
  Saem ou refazem-se quando o mapa ou as áreas mudarem.
- `fire_low_sheet.png`, `fire_bonfire_sheet.png`, `fire_leaning_sheet.png` e
  `fire_creeping_sheet.png`, em `Projeto/assets/sprites/fire/`: fogos animados desenhados
  por António von Hafe, do grupo, convertidos dos GIF originais em folhas de frames. Usados pelo protótipo de
  iluminação (#257; os três últimos desde a #263).
- `bramble.png`, em `Projeto/assets/sprites/traps/`, e `platform_slab.png`, em
  `Projeto/assets/sprites/environment/`: a silva dos picos letais e a laje das plataformas,
  desenhadas por António von Hafe, do grupo, recortadas e reduzidas dos PNG originais (#263). A silva foi
  substituída na #284 pela versão nova, também de António von Hafe, recortada e reduzida da mesma forma.
- `collapsing_slab_sheet.png`, em `Projeto/assets/sprites/environment/`, e `gate_door_sheet.png`,
  `gate_frame_back.png`, `gate_frame_front.png` e `unlocker_statue_sheet.png`, em
  `Projeto/assets/sprites/gates/` (#284): a laje que se parte, o portão (porta parada, a abrir e a
  fechar, poste e pilar) e a estátua do desbloqueador (apagada e acesa), desenhados por António von Hafe, do grupo,
  convertidos dos GIF e WEBP originais em folhas de frames, todos com o mesmo recorte por objeto,
  para ficarem alinhados.
- `velvet_walk_sheet.png`, em `Projeto/assets/sprites/velvet/`: a Velvet a andar, 8 frames,
  desenhada por Sofia Amador, do grupo, com o fundo branco tornado transparente e reduzida da folha
  original (#263).
- `asmodeus.png`, em `Projeto/assets/sprites/asmodeus/`: a figura da Asmodeu, desenhada por Francisco Silva,
  do grupo, para a visual novel de CDJ, recortada e reduzida do PNG original (#263).
- `soul_frame.png`, `soul_aura_1.png` a `soul_aura_8.png`, `cross_ready.png`, `cross_spent.png` e
  `power_arrow.png`, em `Projeto/assets/sprites/hud/`: a barra de alma (moldura, aura animada, as duas
  cruzes do crucifixo e a seta dos poderes), desenhadas por Francisco Silva, do grupo, usadas tal como foram entregues.
  Desde a #356, a cruz gasta é a `cross_ready.png` a preto e branco, e a `cross_spent.png` ficou sem
  uso.
- `dialogue_box.png`, `vignette_mask.png`, `option_platform.png`, `option_link_1.png`,
  `option_link_2.png`, `option_link_3.png`, `option_link_3_with_4.png` e `option_link_4_with_3.png`,
  em `Projeto/assets/ui/dialogue/`: a caixa do balão de diálogo, a máscara da vinheta dos retratos e
  as plataformas e ligações da roda das respostas, desenhadas por Francisco Silva, do grupo, usadas tal como
  foram entregues. Com três respostas, a ligação
  da terceira é a haste do `option_link_3.png` (a região de 44 × 144 px a partir de x 146, y 4),
  recortada, virada na vertical e esticada até ao comprimento da ligação, no próprio Godot (um
  `NinePatchRect` na cena do balão, à escala do resto da roda), sem alterar o ficheiro (ver «Roda de
  três respostas»). A ponta, as primeiras 48 linhas da região, fica como foi desenhada; só o troço
  reto estica, 3,2 vezes.
- `main_character_cross_idle.png` e `main_character_cross_walk.png`, em
  `Projeto/assets/sprites/player/`: o homem com o crucifixo erguido, parado (4 frames) e a andar
  (9 frames), desenhado por Sofia Amador, do grupo. As folhas `_384` usadas no jogo saem destas pelo
  `Projeto/tests/tools/make_player_cells.gd`, que reduz cada frame e o põe na sua célula; a folha
  a andar é também espelhada, por estar desenhada virada para o lado contrário (#346).
- `main_character_idle.png`, `main_character_walk.png`, `main_character_jump.png`,
  `main_character_wall_slide.png` e `main_character_escape.png`, em `Projeto/assets/sprites/player/`,
  e as folhas `_384` correspondentes: o homem parado, a andar, a saltar, a deslizar na parede e a
  soltar-se de um cão, desenhado por Sofia Amador, do grupo.
- Os ficheiros `dog_*.png`, em `Projeto/assets/sprites/demon_lust/`: os cães-demónio do nível 1,
  parados, a andar e a correr, desenhados por Sofia Amador, do grupo.
- `glutton_walk_sheet.png` e `glutton_pour_sheet.png`, em `Projeto/assets/sprites/demon_gluttony/`:
  o demónio da gula, a andar e a vomitar, desenhado por António von Hafe, do grupo.
- `rocha1.png` a `rocha8.png`, `chao_sprite.png`, `floor_strip.png`, `extern_angle.png` e
  `intern_angle.png`, em `Projeto/assets/sprites/environment/`: as rochas, o chão e os cantos do
  nível 1, desenhados por António von Hafe, do grupo.
- `menu_character.png`, `menu_cross.png` e `menu_corner.png`, em `Projeto/assets/sprites/menu/`: a
  personagem pintada do menu principal, as cruzes e o canto das janelas de confirmação, desenhados
  por Francisco Silva, do grupo.
- `main_menu_theme.ogg`, em `Projeto/assets/audio/music/`: a música do menu principal, composta por
  Joaquim Martins, do grupo, no FL Studio.
- Os sons do homem e do crucifixo, em `Projeto/assets/audio/sfx/` (`footstep_1.wav` a
  `footstep_6.wav`, `footstep_d_1.wav` a `footstep_d_6.wav`, `player_jump.wav`, `soft_land.wav`,
  `hard_land.wav`, `hard_land_2.wav`, `wall_slide.wav`, `crucifix_raise.wav`, `crucifix_holster.wav`,
  `crucifix_hold_loopable.wav`, `crucifix_cd.wav`, `crucifix_avail.wav`, `upgrade_unavail.wav` e
  `low_sp.ogg`), e `demon_dog_cruci_hit_3.wav`, em `Projeto/assets/audio/sfx/demons/velvet/`: os passos, o
  salto, as aterragens, o deslizar na parede, o crucifixo, o aviso de poder indisponível, o aviso de
  alma baixa e a terceira variação do golpe do crucifixo nos cães, feitos por Diogo Veríssimo, do grupo.
- Sons dos menus, em `Projeto/assets/audio/ui/` (#267), todos de domínio público (CC0), cortados,
  filtrados e misturados pelo `tools/audio/make_menu_sounds.py`, cada um à intensidade do seu evento
  (ver "Aspeto dos menus"):
  - `menu_move_1.wav` a `menu_move_4.wav` (mudar de opção): cliques de rato: «mouse_click.wav», de
    Six Ways (https://freesound.org/s/223445/), «mouse-click-single-00.flac», de pbimal
    (https://freesound.org/s/534103/), «Mouse 2 Button Fast Click», de aphom000
    (https://freesound.org/s/687107/), e `mouseclick1`, do pacote «51 UI sound effects (buttons,
    switches and clicks)», de Kenney
    (https://opengameart.org/content/51-ui-sound-effects-buttons-switches-and-clicks).
  - `menu_confirm_1.wav` e `menu_confirm_2.wav` (escolher): os dois primeiros cliques de rato, cada
    um com «Mute Bass Drum.wav», de Lynx_5969 (https://freesound.org/s/418725/), saturado para se
    ouvir em colunas pequenas.
  - `menu_back_1.wav` (voltar): o primeiro clique de rato, mais grave, com o mesmo bombo, mais baixo.
  - `menu_refuse.wav` (recusa ao remapear): o som de voltar duas vezes, a segunda 90 ms depois e
    mais grave.
  - `menu_tick.wav` (barras deslizantes): `tick_001`, do pacote «Interface Sounds», de Kenney
    (https://opengameart.org/content/interface-sounds).
  - `menu_switch.wav` (interruptores): «Small_Flashlight_Click_on_02.wav», de Rudmer_Rotteveel
    (https://freesound.org/s/457463/).

  Os sons do Freesound vêm das pré-visualizações (OGG); os originais em WAV pedem uma conta no site
  e substituem-nas na versão final.
- Cinzel, de The Cinzel Project Authors. SIL Open Font License 1.1. Letra dos menus, dos avisos e das
  legendas, em `Projeto/assets/fonts/` (com a licença em `Cinzel-OFL.txt`).
  https://github.com/NDISCOVER/Cinzel
- Cinzel Decorative, de Natanael Gama. SIL Open Font License 1.1. Letra do título do menu principal,
  em `Projeto/assets/fonts/` (com a licença em `CinzelDecorative-OFL.txt`).
  https://github.com/google/fonts/tree/main/ofl/cinzeldecorative
- IM FELL English, de Igino Marini. SIL Open Font License 1.1. Letra das falas, direita e itálica, em
  `Projeto/assets/fonts/` (com a licença em `IMFellEnglish-OFL.txt`).
  https://github.com/google/fonts/tree/main/ofl/imfellenglish
- Tinos, de The Tinos Project Authors. SIL Open Font License 1.1. Letra de reserva, para os
  caracteres que faltem às outras, em `Projeto/assets/fonts/` (com a licença em `Tinos-OFL.txt`).
  https://github.com/googlefonts/tinos
- Atkinson Hyperlegible Next, de The Atkinson Hyperlegible Next Project Authors. SIL Open Font
  License 1.1. Letra das respostas das falas, em `Projeto/assets/fonts/` (com a licença em
  `AtkinsonHyperlegibleNext-OFL.txt`), copiada do repositório google/fonts
  (https://github.com/google/fonts), que a publica a partir do repositório de origem:
  https://github.com/googlefonts/atkinson-hyperlegible-next
- Kenney Input Prompts 1.5A, de Kenney (www.kenney.nl). Domínio público (CC0). O pacote inteiro,
  uma pasta por família de comando, em `Projeto/assets/ui/prompts/` (com a licença em
  `Kenney-License.txt`); o jogo usa os ícones de 128 px das famílias Xbox, PlayStation, Nintendo
  Switch e Steam Deck. https://kenney.nl/assets/input-prompts

## Licença

Ver [LICENSE](../LICENSE).
