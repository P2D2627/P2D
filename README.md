# P2D

**O jogo julga-te pela forma como jogas.**

Aventura de plataformas 2D, sem combate, feita em Godot 4 para a unidade curricular de Projeto de Jogo 2D
(Mestrado em Desenvolvimento de Jogos Digitais, Universidade de Aveiro, 2026/27). Tema: *Destroy Yourself*.
Título: *O Deus!*; P2D é o nome do repositório.

## O jogo

Uma alma acorda no que julga ser o inferno e tem de subir sete níveis, um por pecado capital, sem poder atacar.
Em cada nível, um demónio oferece-lhe um atalho ou um poder em troca de pecar. Aceitar torna a subida mais fácil,
mas o jogo regista, sem o mostrar, o que o jogador aceita e como joga. No fim, esse registo decide o julgamento.
É aqui que entra o tema: os poderes que ajudam a subir são os mesmos que destroem a salvação.

- **Cada nível é um pecado:** o cenário, os demónios, o atalho e o poder mostram o mesmo pecado.
- **Tentação em vez de combate:** não há ataques; o jogo é resistir, ou não, ao que os demónios oferecem.
- **Julgado sem saber:** não há barra de moral; só o julgamento mostra o que contou.

## Estado

O MVP são os três primeiros níveis: luxúria, gula e avareza.

- **Jogável:** menu principal, opções, gravação em três slots e três dificuldades (Easy, Normal e Hardcore). O **nível 1 (luxúria)** está completo, com tutorial,
  três fases, cães-demónio, o crucifixo que os afasta e a Asmodeu, que oferece o atalho e o encanto.
- **Em curso:** os níveis 2 (gula) e 3 (avareza). Os imps da avareza, o estômago de demónio e o Belzebu já estão
  feitos; falta montá-los nos níveis.

## Jogar

1. Instalar o [Godot 4.7](https://godotengine.org/download), versão standard (não a .NET).
2. No Project Manager, importar `Projeto/project.godot`. O projeto está na subpasta `Projeto/`, não na raiz.
3. Premir **F5**. *New Game* começa o nível 1.

| Ação | Teclado | Comando |
|---|---|---|
| Andar | A / D ou setas | stick esquerdo ou D-pad |
| Saltar (e saltar das paredes) | Espaço | A |
| Crucifixo, depois o poder ativo | Shift | RT |
| Trocar de poder (com dois) | Q / R | LB / RB |
| Interagir | E | X |
| Mapa do nível | M | Back / View (ou o touchpad) |
| Pausa | Esc | Start |

Os controlos mudam-se em *Settings ▸ Controls*, entre três perfis.

## Repositório

| Onde | O quê |
|---|---|
| `Projeto/` | o projeto Godot: `scenes/` (personagens, níveis, objetos, ecrãs), `assets/`, `dialogue/`, `tests/` |
| `docs/documentacao_tecnica.md` | a documentação completa: mecânicas e as suas medidas, câmara, arquitetura, testes, créditos |
| `docs/nivel1_desenho.md` | o desenho do nível 1 |
| `docs/som_e_musica.md` | o som e a música |
| `docs/desempenho.md` | o que pesa no jogo e o plano para o aliviar |

Os testes automáticos correm sem janela: um script por sistema em `Projeto/tests/`, e o código de saída 0 quer
dizer que passou (comandos na documentação técnica, em "Para quem programa").

## Créditos e licença

Arte, som e código do grupo, exceto o que a secção
[Créditos da documentação técnica](docs/documentacao_tecnica.md#créditos) lista com a sua fonte e licença.
Os tipos de letra são todos de terceiros, com a SIL Open Font License 1.1: Cinzel e Cinzel Decorative
(menus e avisos), IM FELL English (falas), IM FELL English SC (em avaliação para as falas, ainda sem uso),
Atkinson Hyperlegible Next (respostas das falas) e Tinos (reserva).
Licença: ver [LICENSE](LICENSE).
