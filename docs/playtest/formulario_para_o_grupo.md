# Formulário de playtest do nível 1: hipóteses, análise e alterações

Resumo para o grupo. O formulário do Google Forms é a fonte das perguntas e não se copia para aqui. Este documento regista as hipóteses, os critérios, a pontuação do SUS e o que mudou a 18 dez.

## Formulário e links

- Existe um só formulário: o do António von Hafe, bilingue (inglês e português). Os formulários antigos com o mesmo nome deixam de ser usados.
- Nas sessões, o lançador abre o link com o código do jogador já preenchido (`formulario_url.txt`).
- Na página do itch.io, o link preenche o código `ITCH`, o que separa estas respostas das sessões:
  `https://docs.google.com/forms/d/e/1FAIpQLScJWPweyB1d-EBTflywfM7gj5AhGZO366D0KtkgwLBsmSayqQ/viewform?usp=pp_url&entry.1503251080=ITCH`
- Quem joga pelo itch.io só envia o formulário: os registos do jogo ficam no PC dessa pessoa.

## O que mudou (18 dez)

- **SUS em vez do GEQ.** As 10 frases do System Usability Scale, na versão em português europeu validada por Martins et al. (2015), DOI [10.1016/j.procs.2015.09.273](https://doi.org/10.1016/j.procs.2015.09.273). O GEQ saiu por três razões: não está validado para a população portuguesa, que a aula de avaliação exige (p. 27); nenhuma hipótese o usa; e acrescentava 33 itens.
- **Saiu a pergunta 19** (facilidade de aprender os controlos), que o SUS cobre nas frases S3, S7 e S10. A numeração mantém o salto, para que as referências das hipóteses continuem válidas.
- **Respostas no telemóvel do jogador**, por código QR. O browser do PC fica como alternativa.
- **Aviso das luzes corrigido** em inglês e em português: a opção está em Settings > Accessibility > Flashes.
- **Página final «Your notes (optional)»**, com as perguntas 45 a 49, abertas e opcionais. O primeiro jogador pediu espaço para críticas livres.
- **Build das sessões:** o mesmo que o P1 jogou (`dev` 92fddee com o registo de eventos, commit 8194d3c), para que todos os jogadores sejam comparáveis. O código exato é o desse commit.

O formulário passa a ter 58 perguntas em 10 páginas: as perguntas 1 a 44 sem a 19, as 10 do SUS e as 5 notas opcionais.

## Como corre uma sessão (cerca de 40 min, por cronometrar)

1. **Introdução (3 min):** «Testamos o jogo, não a ti. Pensa em voz alta. Não te vou poder ajudar.»
2. **Páginas 1 e 2 (2 a 5 min):** consentimento e perfil, no telemóvel.
3. **Jogar (15 a 20 min):** New Game, um slot, Normal, até ao fim do nível ou até o jogador querer parar. Quem observa preenche o Session log.
4. **Formulário (10 min):** logo a seguir a jogar, sem conversa prévia. Começa pelo SUS.
5. **Conversa final (5 a 10 min):** as perguntas abaixo.
6. **Explicação final, em voz alta:** o que o jogo registou e como pedir que os dados sejam apagados.

Os passos no lançador estão em `COMO_USAR.md`.

## Hipóteses e critérios (propostos; o grupo revê)

- **Os perigos leem-se.** Fontes: `deaths_log.csv`, coluna `cause` (as silvas são `spikes`), e pergunta 22. Critério: as silvas causam menos de metade das mortes (Aveiro Tech Week, 20 nov: 70 de 77) e no máximo 1 jogador responde 1 ou 2.
- **O crucifixo percebe-se.** Fontes: pergunta 25 (resposta certa: «It was locked until it was full again») e `events_log.csv`. Quem não tem `crucifix_ran_out` nunca o esgotou e não conta. Um `crucifix_refused` entre um `crucifix_ran_out` e o `crucifix_raised` seguinte é uma tentativa de o erguer enquanto recarrega. Critério: no máximo 1 jogador erra.
- **As ofertas que surgem depois das mortes chegam quando o jogador está a desistir.** A primeira oferta chega a todos no início da fase 2. As seguintes surgem depois de várias mortes. Fontes: perguntas 32 e 33, `offers_log.csv` e `deaths_log.csv` (mortes antes de cada oferta). Critério: quem aceita uma oferta posterior às mortes estava cansado ou quase a desistir.
- **A câmara não enjoa.** O zoom do nível 1 é fixo e a câmara segue a personagem. Fonte: pergunta 27. Critério: ninguém responde «A lot».
- **A premissa percebe-se.** Fonte: pergunta 12. Procuram-se o lugar (inferno) e o objetivo (sair), em separado. Critério: no máximo 1 jogador falha um dos dois.
- **O jogo é utilizável.** Fonte: pontuação SUS. Critério: proposto pelo grupo antes das sessões.

Com 3 a 5 jogadores contam-se pessoas («4 de 5»), não percentagens.

## Ler o `events_log.csv` do build das sessões

O build das sessões tem três limitações, corrigidas no PR do registo de eventos para builds futuros:

- `crucifix_refused` sai sem motivo. As recusas durante uma fala do Asmodeu (horas no `offers_log.csv`) são bloqueios e não contam como tentativas durante a recarga.
- Depois de aceitar o dom, cada recomeço do nível pode acrescentar um `crucifix_lost`. Conta só o primeiro, que coincide com o dom aceite no `offers_log.csv`.
- Se o jogador carregar em Quit e fechar a janela durante o escurecimento, `game_closed` aparece duas vezes. Conta só o primeiro.

## Pontuação do SUS

Cada frase responde-se de 1 a 5. Nas frases ímpares (S1, S3, S5, S7, S9) conta a resposta menos 1. Nas pares (S2, S4, S6, S8, S10) conta 5 menos a resposta. A soma, multiplicada por 2,5, dá uma nota de 0 a 100 por jogador. As frases negativas e positivas alternam, e a inversão das pares põe todas no mesmo sentido.

## Perguntas da conversa final

1. What was the most important decision you made? *(Qual foi a decisão mais importante que tomaste?)*
2. What did you think would happen if you accepted the offer? *(O que achavas que acontecia se aceitasses a oferta?)*
3. What happened to the crucifix at the end? (só a quem aceitou o dom) *(O que aconteceu ao crucifixo no fim?)*
4. Why would you keep playing, or not? *(Porque continuarias a jogar, ou não?)*
5. Who is this game for? *(Para quem é este jogo?)*
6. Did the game seem to remember anything? *(O jogo pareceu lembrar-se de alguma coisa?)*
7. Were the conversations too short, too long or right? *(As conversas foram curtas, longas ou certas?)*

## O que falta fazer

- [ ] Perguntar aos docentes se o consentimento de quem tem 16 ou 17 anos basta. O formulário aceita a partir dos 16; até haver resposta, as sessões são só com maiores de 18 e as respostas de 16 e 17 anos (pergunta 3) ficam fora da análise.
- [ ] Confirmar que o texto das 10 frases do SUS no formulário coincide com o do artigo de Martins et al. (2015).
- [ ] Ligar as respostas do formulário do António von Hafe à folha do grupo e trocar o separador GEQ por um separador SUS, com a pontuação acima.
- [ ] Definir o critério da hipótese do SUS.
- [ ] Cronometrar uma pessoa a responder a tudo.
- [ ] Recrutar pelo menos 3 pessoas de fora do grupo, parecidas com a persona (jogam no PC, plataformas 2D ou jogos de história).
- [ ] Opcional: uma pergunta sobre o mapa (#432), na página 6.
