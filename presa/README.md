# PRESA — Ato 1: Uma noite no posto

RPG zumbi isométrico para PC, em português e em formato paisagem 16:9 (1920 × 1080). No Ato 1, você caminha sozinho pela cidade quando ouve os gritos de Helena, que ficou presa em um posto cercado por infectados. O menu também permite jogar o episódio de Lia e Rafa: você e Lia procuram suprimentos, e Rafa precisa do mesmo remédio que Lia.

## Ato 1: Uma noite no posto

1. Explore o mundo contínuo, que liga a cidade, a estrada do canal, o posto e a ponte até a clínica. Abra o portão da cidade com o teclado numérico, empurre uma caixa para alcançar uma corda e estenda a corda sobre o canal. Use o alarme de um carro para afastar os infectados da entrada do posto. A farmácia, a casa abandonada, o interior do posto e a clínica são submundos. Tomás oferece missões secundárias no caminho.
2. Converse com Helena e procure materiais na loja, no depósito e na oficina para montar uma cama, acender um lampião e reforçar a porta.
3. Leve os materiais até Helena para passar a noite. As escolhas determinam como os dois enfrentam o perigo e se descansam juntos para se aquecer. A confiança nasce devagar, entre o susto e o frio: um olhar, um toque sem querer, um silêncio. Você pode interromper essa aproximação e apenas descansar.
4. Pela manhã, depois de confirmar que estão em segurança, escolha como seguir com Helena até a clínica do outro lado da ponte. O beijo, se acontecer, fica para essa manhã. Helena tem 36 anos e o protagonista tem 38.

O progresso é salvo automaticamente. Use **Continuar o Ato 1** no menu para retomar.

| Controle no Ato 1 | Ação |
| --- | --- |
| WASD, setas ou clique no chão | Caminhar |
| Clique em um item ou E perto dele | Abrir o inventário para pegar o item |
| E | Interagir |
| V | Usar a faca pelas costas de um infectado distraído |
| X | Alternar entre pistola e faca |
| F | Com a pistola equipada, mirar no inimigo e atirar; fora de perigo imediato, pressione duas vezes para confirmar |
| T ou botão direito sobre um inimigo | Escolher o alvo da pistola |
| C | Alternar modo furtivo |
| Q | Comer |
| J | Abrir diário de pistas e decisões |
| I ou Tab | Abrir mochila |
| R e clique no chão | Jogar uma pedra para distrair infectados |
| Espaço ou Enter | Avançar diálogo |
| 1, 2, 3 | Escolher uma resposta |
| Esc | Pausar |
| F11 | Alternar tela cheia |

Os itens no chão aparecem com um brilho discreto. O inventário mostra os itens próximos, os equipamentos e a mochila, onde é possível arrastar, usar, equipar ou largar objetos. A arma de fogo faz barulho e atrai infectados; prefira passar despercebido ou distrair os infectados.

Para editar o Ato 1, abra `historia/Ato1.json`. Cada cena contém falas e escolhas. As conversas comuns usam retrato e balão de fala. As cenas importantes mostram uma página de quadrinhos centralizada sobre o jogo e acrescentam quadros conforme o diálogo avança. O campo `"captura": true` em uma cena também ativa os quadrinhos. Os quadrinhos usam ilustrações salvas em `assets/gibi/`. Consulte [o registro das tarefas de arte](../PENDENCIAS-OUTRO-COMPUTADOR.md).

## Bandidos armados

Há bandidos de casaco vermelho na cidade, no posto e, no Ato 2, perto da ponte e da clínica. Eles ficam nas laterais do mapa e podem ser evitados. Quando percebem o jogador, mostram uma linha vermelha antes de atirar. Carros e paredes bloqueiam os tiros; mover-se no fim da mira também pode fazer o bandido errar. Você pode atirar neles com a pistola equipada ou usar a faca pelas costas.

## Som

Os sons do ambiente predominam e se alternam com trechos suaves de música. Durante uma conversa longa, a música termina e deixa apenas o ambiente. Cada narração toca os efeitos correspondentes ao texto e à imagem. Esses efeitos ficam em `historia/sons-narracao.json`; cada item contém o caminho do áudio dentro de `assets/audio/presa/`, o atraso em segundos e o volume relativo. Uma fala também pode definir seus próprios efeitos no campo `sons`, com o mesmo formato.

## Enigmas e sobrevivência

Os dois atos têm cinco enigmas obrigatórios:

| Local | Enigma |
| --- | --- |
| Cidade | Reunir pistas dos moradores para abrir o portão trancado. |
| Pátio do posto | Soldar os fios do rádio nos terminais corretos, sintonizar e decifrar a mensagem de Helena. |
| Interior do posto | Girar os canos para ligar o aquecedor antes da noite. |
| Ponte | Equilibrar as roldanas para liberar as travessias. |
| Clínica | Distribuir a energia do gerador e escolher quais setores alimentar. |

Todas as senhas são digitadas em um teclado numérico, com o mouse ou o teclado. Há também armários trancados na farmácia e na oficina do posto.

As pistas têm um brilho discreto e ficam guardadas no diário. Cada enigma oferece dicas opcionais, sem penalidade. Errar uma resposta não consome recursos.

Os ataques dos infectados causam sangramento, que pode ser tratado com bandagens. Durante o sangramento, um aviso permanente aparece no alto da tela, as bordas pulsam em vermelho e o personagem deixa gotas de sangue. Pressione **B** ou clique no botão do aviso para fazer um curativo. Dois tecidos permitem fazer uma bandagem; um tecido também pode proteger do frio. Cada área tem um conjunto de suprimentos com uma escolha: levar tudo, dividir, deixar para outras pessoas ou correr o risco de fazer barulho. As pistas, os enigmas, a sobrevivência e essas escolhas ficam em `scripts/ato1/Enigmas.gd`.

## Abrir e jogar no Godot

1. Instale o [Godot 4.3 ou mais recente](https://godotengine.org/download), versão Standard. Não é necessário instalar .NET.
2. Baixe ou clone este repositório.
3. No gerenciador de projetos do Godot, clique em **Importar** e selecione `presa/project.godot`.
4. Abra o projeto e pressione **F5** para iniciar pelo menu.

## Como jogar

- Toque ou arraste no chão para caminhar. Toque em um suprimento para ir até ele e coletá-lo.
- Ative **Furtivo** para andar mais devagar e fazer menos barulho.
- Abra **Mochila** para comer, dividir comida com Lia ou usar um remédio.
- **Atirar** elimina um infectado próximo, mas o barulho atrai outros.
- Encontre o remédio no posto, converse com Rafa perto da oficina e volte ao abrigo com Lia.
- Toque no botão **Helena** para caminhar até ela, perto da tenda do abrigo, e iniciar uma conversa. Você também pode tocar diretamente nela no mapa.
- No computador, também é possível usar WASD ou as setas. Espaço e Enter avançam as falas.

Durante os diálogos, pressione **H** para ler o histórico da conversa.

## Ato 2: A clínica do outro lado da ponte

Ao terminar o Ato 1, escolha **Continuar — Ato 2: a clínica**. Helena acompanha você pela ponte ou pela passarela, e o jogo mantém seus suprimentos e o relacionamento construído no posto. Converse com a Dra. Marina, procure o fusível e os antibióticos no pátio e entre na clínica para ouvir a gravação de Antônio. A decisão sobre o gerador encerra a abertura do ato.

A cena é `scenes/Ato2.tscn`, controlada por `scripts/ato1/Ato2.gd`. Os diálogos ficam em `historia/Ato2.json` e aparecem sobre o cenário 3D.

Na ponte, o bandido de casaco vermelho pode cobrar pedágio. Aproxime-se dele para negociar. No fim, você decide se mata ou deixa ir embora. Qualquer escolha altera recursos, ferimento, alerta, o conforto de Helena ou o retorno dele mais tarde.

## Ato 3: O sino da estação

Ao terminar o Ato 2, escolha **Continuar — Ato 3: o sino da estação**. O mundo contínuo segue para leste da clínica. Siga os trilhos, decida o que fazer com o sino e encontre Antônio e Rita na sala de espera. Há pelo menos uma escolha com consequência no sino e outra no resgate.

A cena é `scenes/Ato3.tscn`, controlada por `scripts/ato1/Ato3.gd`. Os diálogos ficam em `historia/Ato3.json`. As ilustrações novas estão pendentes em [PENDENCIAS-OUTRO-COMPUTADOR.md](../PENDENCIAS-OUTRO-COMPUTADOR.md); até lá, os quadrinhos usam a captura do mapa.

## Cenas

| Cena | O que faz |
| --- | --- |
| `scenes/Menu.tscn` | Tela inicial, com o posto ao fundo e o recorde salvo. |
| `scenes/Ato1.tscn` | Ato 1: exploração da cidade, resgate de Helena e noite dentro do posto. |
| `scenes/Ato2.tscn` | Abertura do Ato 2: travessia do rio e chegada à clínica. |
| `scenes/Ato3.tscn` | Ato 3: o sino da estação, o retorno do bandido e o resgate. |
| `scenes/ZonaIso.tscn` | Episódio completo: reúne mapa, câmera, personagens, suprimentos e infectados. |
| `scenes/Cenario.tscn` | Posto, estrada, abrigo, veículos, árvores e iluminação. |
| `scenes/Jogador.tscn` | Sobrevivente controlado pelo jogador. |
| `scenes/Lia.tscn` | Companheira que segue o jogador e avisa sobre perigos. |
| `scenes/Rafa.tscn` | Sobrevivente com quem você toma uma decisão. |
| `scenes/Helena.tscn` | Sobrevivente com quem você pode construir um relacionamento. |
| `scenes/VisualNovel.tscn` | Cena de visual novel em tela cheia, com cenário, retrato grande, caixa de diálogo e escolhas. |
| `scenes/Infectado.tscn` | Infectado que vagueia, escuta e persegue. |
| `scenes/Suprimento.tscn` | Item coletável: comida, remédio ou munição. |

## Por onde começar a aprender

1. Abra `scenes/ZonaIso.tscn`, selecione **CameraIso** e altere **Zoom** no Inspetor. O script é `scripts/CameraIso.gd`.
2. Selecione um suprimento ou infectado e mova-o no mapa. Os valores exportados aparecem no Inspetor.
3. Edite as falas em `scripts/Episodio1.gd`.
4. Leia `scripts/ZonaIso.gd`, que controla o ciclo: introdução → exploração → encontro → retorno ao abrigo → final.
5. Veja `scripts/GameState.gd`: é um **Autoload**, ou seja, fica disponível em todas as cenas e guarda inventário, saúde e confiança.

O cenário e os modelos são gerados por código ao carregar as cenas. A anotação `@tool` permite vê-los também no editor. Para mudar o mapa, edite `scripts/Cenario.gd`; para mudar a aparência dos personagens, edite `scripts/Personagem.gd`. A interface é criada por `scripts/Interface.gd`.

## Editar a visual novel de Helena

Helena tem 36 anos e o personagem do jogador tem 38. A história tem cinco capítulos. As escolhas aumentam ou diminuem a confiança dela, e o beijo só acontece depois que o jogador pergunta e Helena concorda. O jogador também pode esperar ou manter a amizade. Depois do último capítulo, novas conversas continuam o relacionamento.

1. No painel **FileSystem**, dê dois cliques em `historia/Helena.tres` para abrir a história no **Inspetor**.
2. Expanda **Cenas** e abra um capítulo. Em **Fundo**, escolha a imagem do cenário. Em **Confianca Para Avancar**, defina a confiança necessária para concluir o capítulo.
3. Expanda **Falas** para editar cada texto e definir quem fala: **NPC**, **Jogador** ou **Narrador**. **Retrato** troca a expressão do personagem, e **Ilustracao** mostra uma imagem em tela cheia, como a do beijo.
4. Expanda **Escolhas** dentro de uma fala para editar as opções, as respostas e **Mudanca Confianca**. **Confianca Minima** bloqueia uma opção até o jogador alcançar esse valor. **Efeito** pode iniciar o beijo, pausar a conversa, manter a amizade ou confirmar o relacionamento.
5. Salve com **Ctrl+S**.

O mesmo arquivo contém as conversas de reconciliação, as conversas posteriores ao relacionamento, a conversa de amizade e as falas do beijo. Para adicionar um capítulo, aumente o tamanho de **Cenas** e crie um novo recurso `CenaRomance`.

Para mudar onde Helena fica, abra `scenes/ZonaIso.tscn` e mova o nó **Helena**. Para alterar a caixa de diálogo, as cores ou o espaçamento, abra `scenes/VisualNovel.tscn`. As imagens estão em `assets/retratos/`; use imagens com fundo transparente para os retratos.

## Rodar pelo terminal e exportar para a web

```bash
godot --path presa
```

No Godot, use **Projeto → Exportar → Web**. Na primeira vez, instale os modelos de exportação pelo próprio Godot. A predefinição Web já está configurada sem threads, o que facilita hospedar o jogo em um servidor estático.

```bash
mkdir -p presa/build/web
godot --headless --path presa --export-release Web "$PWD/presa/build/web/index.html"
python3 -m http.server 8080 --directory presa/build/web
```

Abra `http://localhost:8080`. Para Android, adicione uma predefinição Android em **Projeto → Exportar** e configure o SDK do Android.

## Créditos

Os ambientes, a música e os efeitos sonoros estão sob a licença CC0 1.0. A origem de cada arquivo e os créditos estão em [LICENCAS.md](assets/audio/presa/LICENCAS.md), com os documentos originais em `assets/audio/presa/licencas/`.

Os modelos foram criados para este projeto. Os personagens em `assets/visual/` usam uma malha base do MakeHuman sob licença CC0; consulte `assets/visual/LICENSE-MakeHuman-CC0.md`. Fontes Bebas Neue e DM Sans distribuídas sob a SIL Open Font License; as licenças estão em `assets/fonts/`.

## Abrir no Windows com dois cliques

Extraia o ZIP do jogo inteiro e dê dois cliques em `JOGAR.bat`, na raiz da pasta extraída. O jogo abre automaticamente no navegador, sem precisar instalar Python. O iniciador escolhe uma porta local disponível. Mantenha a janela do iniciador aberta durante o jogo e feche-a quando terminar.

## Instalar ComfyUI e Blender no Windows

Dê dois cliques em `INSTALAR-FERRAMENTAS.bat`, na raiz do repositório. O instalador verifica a placa de vídeo e o espaço livre, instala os aplicativos e cria atalhos na Área de Trabalho. É necessária conexão com a internet. Você pode escolher se deseja baixar também os modelos de imagem.

## Versão web pronta para publicar

A pasta `web/`, na raiz do repositório, contém uma exportação pronta para hospedagem estática. Ela não usa threads e não exige cabeçalhos de isolamento de origem. Depois de alterar o jogo, execute `./publicar-web.sh` na raiz do repositório para atualizar essa pasta (use `GODOT=/caminho/para/godot` se o executável tiver outro nome).

```bash
python3 -m http.server 8081 --bind 127.0.0.1 --directory web
```

No Godot 4.3, a exportação web sem threads pode deixar de desenhar todo o cenário 3D quando há mais de 1000 objetos visíveis. Por isso, `rendering/limits/spatial_indexer/threaded_cull_minimum_instances` está definido como `100000` em `project.godot`. Mantenha esse valor acima do número de objetos da cena.
