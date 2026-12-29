# Tarefas reservadas para o outro computador — ComfyUI e Blender

**Status geral: ARTE-01 A ARTE-05 CONCLUÍDAS. ARTE-06 PENDENTE — ilustrações novas da negociação, do Ato 3 e do quase da noite.**

A pedido do usuário, estas tarefas foram realizadas no ambiente de nuvem em 27 e 28 de dezembro de 2026. As ilustrações e o retrato foram criados com o gerador de imagens disponível nesse ambiente, usando as imagens anteriores como referência; não foram gerados no ComfyUI. Os modelos e as animações foram criados no Blender 4.2 pelo script `ferramentas/criar-modelos-combate.py`.

Novas tarefas que precisarem do **ComfyUI** ou do **Blender** devem ser registradas aqui e marcadas para execução no computador Windows `DESKTOP-U48N9M0`, salvo outro pedido do usuário. Manter a branch `cursor/presa-godot-df9a` e o [PR #2](https://github.com/merdam52-dot/andrap/pull/2), sem fazer merge.

| ID | Tarefa | Ferramenta | Status |
| --- | --- | --- | --- |
| ARTE-01 | Gerar 33 ilustrações para os quadrinhos dos Atos 1 e 2 | Gerador de imagens | **CONCLUÍDO** |
| ARTE-02 | Criar o modelo definitivo do bandido armado | **Blender** | **CONCLUÍDO** |
| ARTE-03 | Criar os modelos definitivos da pistola e da faca | **Blender** | **CONCLUÍDO** |
| ARTE-04 | Criar animações de mirar, atirar e guardar a pistola | **Blender** | **CONCLUÍDO** |
| ARTE-05 | Criar o retrato ilustrado do bandido | Gerador de imagens | **CONCLUÍDO** |
| ARTE-06 | Gerar 90 ilustrações novas: negociação com o bandido, quadrinhos do Ato 3 e o quase da noite | **ComfyUI** | **PENDENTE** |

## ARTE-01 — [CONCLUÍDO] Ilustrações dos quadrinhos

O usuário aprovou a apresentação em quadrinhos. As capturas do jogo foram substituídas por ilustrações no mesmo estilo das cenas anteriores de `presa/assets/ato1/`. Manter a página centralizada e a adição progressiva dos quadros. Conversas comuns continuam usando retrato e balão.

### Como gerar novamente no ComfyUI, se necessário

1. Atualizar a branch `cursor/presa-godot-df9a`.
2. Usar o ComfyUI em `D:\ComfyUI\ComfyUI` e o mesmo fluxo das imagens anteriores: `D:\PRESA-ato1\generate.py`, com `D:\PRESA-ato1\scenes.json` e referências em `D:\PRESA-ato1\references\`. Os modelos anteriores são FLUX.2-klein-4b-fp8, Qwen 3 4B e VAE FLUX.2, armazenados em `D:\PRESA-ato1\models\`.
3. Adicionar as novas cenas como entradas separadas, preservando as imagens anteriores e as candidatas. Usar as imagens anteriores indicadas abaixo como referência de estilo e de personagens.
4. Antes de gerar, abrir cada cena no Godot e salvar uma captura de referência do mapa, mostrando onde estão os personagens. Usar essa captura apenas como referência de composição.
5. Gerar em paisagem 16:9, 1920 × 1080 (ou 1536 × 864 ampliado, como antes). Revisar rostos, mãos, roupas e cenário.
6. Salvar as imagens aprovadas em `presa/assets/gibi/<nome>.webp` (também aceita `.png` ou `.jpg`), preferencialmente em WebP para manter a versão web leve.
7. Importar no Godot, conferir todas as cenas e escolhas e executar `./publicar-web.sh`.

O jogo carrega automaticamente cada ilustração que existir com o nome indicado. O vínculo entre falas e imagens está em `presa/historia/gibi-imagens.json`. Todas as 33 ilustrações estão disponíveis; uma imagem ausente continua usando a captura do mapa.

### Estilo para todos os prompts

```text
Ilustração digital semirrealista, com pinceladas pictóricas e estilo de visual novel pós-apocalíptica, igual às imagens anteriores de PRESA. Atmosfera sombria. Manter exatamente os rostos, as idades, os cabelos e as roupas das imagens de referência. Helena é uma mulher adulta de 36 anos; o protagonista é um homem adulto de 38 anos. Respeitar o cenário e a posição dos personagens na captura de referência do mapa. Composição horizontal 16:9, com os personagens e a ação concentrados na parte central, para permitir recortes nos quadros. Cena não explícita, personagens vestidos. Sem texto, sem balões, sem legendas, sem interface e sem marca-d'água.
```

- **Helena:** 36 anos, pele morena, cabelo castanho-escuro ondulado, camisa creme, jaqueta e calça cargo azul-esverdeadas.
- **Protagonista:** 38 anos, cabelo curto escuro com alguns fios grisalhos, barba curta, jaqueta bege e cachecol laranja-queimado.
- **Dra. Marina:** 52 anos, médica da clínica; usar o personagem existente no jogo como referência.

### Lista de imagens

#### Cena 04 — O encontro com Helena

Referência anterior: `presa/assets/ato1/ato1-04-encontro.webp`.

- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-04-01.webp` — Vista ampla do depósito do posto. Helena segura o rádio contra o peito, perto da parede com quatro marcas de lápis; o protagonista está junto à entrada.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-04-02.webp` — Helena observa o protagonista com desconfiança. Os dois estão separados por alguns passos, mantendo as posições do depósito.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-04-03.webp` — Plano médio de Helena mostrando o rádio ao protagonista, que a escuta com atenção.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-04-escolha1.webp` — Helena, com as mãos frias, conversa com o protagonista no depósito.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-04-escolha2.webp` — O protagonista verifica a trava da porta do depósito enquanto Helena observa.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-04-escolha3.webp` — Helena responde ao protagonista com expressão cansada, ainda segurando o rádio no depósito.

#### Cena 08 — Infectados na porta

Referência anterior: `presa/assets/ato1/ato1-08-infectados.webp`.

- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-08-01.webp` — Noite no depósito. A porta lateral reforçada com tábuas treme; Helena e o protagonista se levantam assustados.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-08-02.webp` — O protagonista aponta para o lampião a pilha enquanto Helena indica a janela que dá para o pátio.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-08-escolha1.webp` — Vista do pátio à noite: uma garrafa se quebra no chão e os infectados se afastam da porta lateral em direção ao som.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-08-escolha2.webp` — O protagonista aponta a pistola pela janela em direção aos infectados no pátio, enquanto Helena permanece atrás dele.

#### Cena 09-04 — Mais perto

Referência anterior: `presa/assets/ato1/ato1-noite-04-permissao.webp`.

- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-09-04-01.webp` — Noite no abrigo. O protagonista enxuga delicadamente a lágrima de Helena; ela encosta o rosto na mão dele. Geada na janela.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-09-04-02.webp` — Plano próximo dos dois adultos sentados lado a lado, vestidos, trocando um olhar carinhoso à luz do lampião.

#### Cena 09-06 — O que a noite não disse

A arte antiga do beijo noturno (`ato1-noite-06-beijo`, `gibi-09-06-01` e `gibi-09-06-02`) não ilustra mais esta cena. O roteiro mostra um quase, sem beijo. A cena não aponta mais para essa arte. As imagens novas estão em ARTE-06. Até existirem, o jogo usa a captura do mapa.

#### Cena 09-07 — Uma mão na janela

Referência anterior: `presa/assets/ato1/ato1-noite-07-interrupcao.webp`.

- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-09-07-01.webp` — Uma mão pálida de infectado aparece do lado de fora da janela congelada. Helena e o protagonista ficam imóveis dentro do abrigo.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-09-07-02.webp` — Detalhe da janela: as unhas do infectado riscam a geada; ao fundo, o casal observa em silêncio.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-09-07-03.webp` — A mão do infectado escorrega para fora da janela; Helena e o protagonista continuam tensos no interior.

#### Cena 09-08 — Ainda estamos aqui

Referência anterior: `presa/assets/ato1/ato1-noite-08-abraco.webp`.

- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-09-08-01.webp` — No abrigo, o protagonista passa o braço ao redor dos ombros de Helena, que fecha os olhos encostada nele.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-09-08-02.webp` — Plano médio do abraço consensual entre os dois adultos vestidos, sob a luz suave do lampião.

#### Cena 13a — O beijo

Referência anterior: `presa/assets/ato1/ato1-13a-beijo.webp`.

- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-13a-01.webp` — Manhã sob a cobertura do posto. Helena apoia a mão no ombro do protagonista e os dois se beijam.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-13a-02.webp` — Manhã sob a cobertura do posto. Helena e o protagonista conversam sorrindo, com a estrada ao fundo.

#### Cena 13b — Partida juntos

Referência anterior: `presa/assets/ato1/ato1-13b-partida.webp`.

- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-13b-01.webp` — Manhã. Helena e o protagonista saem do posto; ela leva o rádio e ele ajusta a mochila.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-13b-02.webp` — Helena segura o rádio ligado e escuta a transmissão, ao lado do protagonista, diante do posto.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-13b-03.webp` — Helena e o protagonista caminham juntos do posto em direção à estrada e à ponte, iluminados pelo sol da manhã.

#### Cena a2-04 — A gravação de Antônio

Referência: imagens anteriores de `presa/assets/ato1/` e captura da clínica no Ato 2.

- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-a2-04-01.webp` — Interior da clínica. Helena ajusta o rádio sobre a mesa; o protagonista e a Dra. Marina escutam a gravação.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-a2-04-02.webp` — O protagonista mostra a Helena e à Dra. Marina o caderno de Antônio, dentro da clínica.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-a2-04-03.webp` — A Dra. Marina conversa com Helena e o protagonista na clínica, com o gerador ou os equipamentos de transmissão ao fundo.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-a2-04-escolha1.webp` — O protagonista e Helena preparam o rádio da clínica para transmitir, enquanto a Dra. Marina reforça as janelas.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-a2-04-escolha2.webp` — A Dra. Marina guarda a gravação na clínica; Helena e o protagonista concordam em proteger os feridos.

#### Cena a2-05 — O sino ao longe

Referência: imagens anteriores de `presa/assets/ato1/` e captura da clínica no Ato 2.

- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-a2-05-01.webp` — Helena transmite uma mensagem pelo rádio da clínica; os outros escutam atentamente.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-a2-05-02.webp` — A enfermaria da clínica se ilumina com luz fraca. A Dra. Marina fecha os olhos aliviada; Helena está ao seu lado.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-a2-05-03.webp` — Vista da clínica durante o dia, com a estação de trem ao longe; a Dra. Marina olha pela janela, preocupada.
- [x] **[CONCLUÍDO]** `presa/assets/gibi/gibi-a2-05-04.webp` — Helena, o protagonista e a Dra. Marina conversam na clínica, decididos a investigar a estação de trem.

## ARTE-02 — [CONCLUÍDO] Modelo do bandido armado

- [x] **[CONCLUÍDO]** Criar um bandido adulto, com casaco vermelho-escuro e aparência distinta dos sobreviventes e dos infectados.
- Usar o mesmo esqueleto e os mesmos nomes de ossos de `presa/assets/visual/protagonista.glb`, com o personagem voltado para +Z. Incluir as animações `Idle`, `Walk` e `Run`.
- Exportar para `presa/assets/visual/bandido.glb` e integrar em `presa/scripts/Personagem.gd` e `presa/scripts/ato1/Bandido.gd`.
- Atual: modelo próprio com gorro, lenço, bandoleira, ombreiras, bolsas, coldre e joelheiras.

## ARTE-03 — [CONCLUÍDO] Pistola e faca

- [x] **[CONCLUÍDO]** Modelar uma pistola detalhada, adequada à câmera isométrica, e exportar para `presa/assets/visual/pistola.glb`.
- [x] **[CONCLUÍDO]** Modelar a faca e exportar para `presa/assets/visual/faca.glb`.
- Integrar a pistola em `_visual()` de `presa/scripts/ato1/Combate.gd`, onde o cano aponta para +Z, e a faca em `_criar_faca()` de `presa/scripts/ato1/Faca.gd`, onde a lâmina aponta para +Y.
- Atual: modelos do Blender integrados ao jogo.

## ARTE-04 — [CONCLUÍDO] Animações de tiro

- [x] **[CONCLUÍDO]** Criar para o protagonista e para o bandido as animações de segurar a pistola abaixada, levantar e mirar, atirar com recuo e guardar a arma.
- Manter a regra atual: o personagem só dispara depois de virar e apontar a arma para o alvo.
- Integrar em `presa/scripts/ato1/Combate.gd`, preservando a movimentação dos pés sem deslizamento.
- Atual: animações do Blender aplicadas aos braços, preservando a animação das pernas durante a caminhada e a corrida.

## ARTE-05 — [CONCLUÍDO] Retrato do bandido

- [x] **[CONCLUÍDO]** Gerar o retrato do bandido no mesmo estilo dos retratos existentes em `presa/assets/retratos/`, usando o modelo do Blender como referência.
- Salvo em `presa/assets/retratos/bandido-sprite.webp` e integrado em `presa/scripts/ato1/Balao.gd`. O retrato aparece quando o bandido percebe o jogador e fala com ele.

## ARTE-06 — [PENDENTE] Ilustrações da negociação, do Ato 3 e do quase da noite

**Status: PENDENTE. Executar no computador Windows `DESKTOP-U48N9M0`, com ComfyUI.** Não gerar estas imagens neste ambiente. Enquanto os arquivos não existirem, o jogo usa a captura do mapa como fallback.

Não é necessário modelo 3D novo: o bandido continua usando `presa/assets/visual/bandido.glb` e o retrato `presa/assets/retratos/bandido-sprite.webp`.

### Como gerar

1. Trabalhar na branch `cursor/historia-atos-df9a`.
2. Seguir o mesmo fluxo de ComfyUI descrito em ARTE-01.
3. Antes de gerar, abrir cada cena no Godot e salvar uma captura de referência do mapa.
4. Gerar em paisagem 16:9. Cada quadro seguido precisa de uma imagem diferente da anterior.
5. Salvar em `presa/assets/gibi/<nome>.webp`.
6. O vínculo entre falas e arquivos está em `presa/historia/gibi-imagens.json`.

Usar o mesmo estilo, as mesmas idades e as mesmas roupas de ARTE-01. Helena tem 36 anos; o protagonista tem 38. O romance continua não explícito. Sem texto, sem balões e sem interface.

### Arquivos pendentes

Cenas novas: `neg-01`, `neg-02`, `neg-03`, `a3-01`, `a3-02`, `a3-04`, `a3-05` e `a3-06`.

- [ ] **[PENDENTE]** `presa/assets/gibi/gibi-neg-01-01.webp` até `gibi-neg-01-20.webp` — Pedágio na ponte: o bandido cobra a passagem, Helena intervém e o jogador escolhe comida, munição, blefe ou recusa.
- [ ] **[PENDENTE]** `presa/assets/gibi/gibi-neg-02-01.webp` até `gibi-neg-02-09.webp` — A última escolha: o bandido se abaixa e o jogador decide se mata ou deixa ir embora.
- [ ] **[PENDENTE]** `presa/assets/gibi/gibi-neg-03-01.webp` até `gibi-neg-03-08.webp` — Depois do tiro: ferimento, Helena fazendo pressão no ombro e o veredito final.
- [ ] **[PENDENTE]** `presa/assets/gibi/gibi-a3-01-01.webp` até `gibi-a3-01-06.webp` — O sino tocou cedo: Marina, Helena e o protagonista na clínica.
- [ ] **[PENDENTE]** `presa/assets/gibi/gibi-a3-02-01.webp` até `gibi-a3-02-16.webp` — O bandido volta na estrada de cascalho, poupado ou em busca de vingança.
- [ ] **[PENDENTE]** `presa/assets/gibi/gibi-a3-04-01.webp` até `gibi-a3-04-10.webp` — A corda do sino na plataforma e a escolha de tocar ou cortar.
- [ ] **[PENDENTE]** `presa/assets/gibi/gibi-a3-05-01.webp` até `gibi-a3-05-12.webp` — Antônio ferido e Rita na sala de espera; a escolha de sair juntos ou se dividir.
- [ ] **[PENDENTE]** `presa/assets/gibi/gibi-a3-06-01.webp` até `gibi-a3-06-07.webp` — O caminho de volta e o rádio da clínica.
- [ ] **[PENDENTE]** `presa/assets/gibi/gibi-09-06-quase-01.webp` — Noite no abrigo. Os dois adultos, vestidos, ficam ombro contra ombro sob o cobertor. As testas quase se tocam; Helena para antes de avançar.
- [ ] **[PENDENTE]** `presa/assets/gibi/gibi-09-06-quase-02.webp` — Plano médio no mesmo abrigo. A mão de Helena fica quieta na manga da jaqueta do protagonista. Nenhum beijo. Luz de lampião e neve na janela.

A cena jogável `a3-03` usa balão sobre o mapa, sem quadrinhos. Os nomes exatos de cada quadro estão em `presa/historia/gibi-imagens.json`.

## Ao concluir uma tarefa

Marcar os itens concluídos, atualizar a tabela e conferir o resultado no jogo. Registrar aqui qualquer nova tarefa que dependa do ComfyUI ou do Blender.
