


# Arte pendente da nova história (posto 3D)

Tudo aqui deve ser feito no PC do ANDRAP, que tem ComfyUI e Blender (RTX 3060). Nada foi gerado na nuvem.
No jogo, cada quadro usa por enquanto uma imagem provisória de `presa/prototipo_3p/assets/gibi/`.
Para trocar, basta salvar o arquivo final com o mesmo nome nessa pasta (WebP, 1536 × 864) e exportar de novo.

## Estilo comum dos quadros

Use o mesmo estilo das cenas anteriores de PRESA: ilustração de HQ, traço marcado, cores frias e dessaturadas, luz de fim de tarde virando noite, sombras longas. Formato 16:9.
O protagonista tem 38 anos, barba curta, cachecol vermelho, jaqueta bege, mochila grande e escura. Helena tem 36 anos, cabelo escuro preso, jaqueta azul, camiseta clara e bolsa a tiracolo. Os dois devem manter a aparência dos modelos atuais.
O texto do gibi fica numa faixa abaixo do quadro, então o rosto pode ficar em qualquer parte da imagem.

Prompt negativo comum: `texto, letras, marca d'água, logotipo, moldura, balão de fala, baixa qualidade, deformado, dedos extras, rosto duplicado, gore explícito, cartoon infantil`.

## Quadros (16)

| Arquivo | Cena | Prompt |
|---|---|---|
| `nova-01-ruas.webp` | hq-abertura | Rua comercial de cidade pequena vista de cima, vazia, carros parados de portas abertas, semáforo apagado, vitrines quebradas, manhã nublada, silêncio, nenhum vivo à vista. |
| `nova-02-ataque-rua.webp` | hq-abertura | Mesma rua, três infectados de roupa comum avançando sobre uma pessoa caída perto de um carro, outra pessoa fugindo ao fundo, tensão, sem sangue explícito. |
| `nova-03-fuga.webp` | hq-abertura | O protagonista de costas, correndo por uma rua vazia com a mochila escura, olhando por cima do ombro, infectados desfocados atrás, movimento. |
| `nova-04-posto.webp` | hq-abertura | Posto de gasolina 24H ao anoitecer, visto da estrada, cobertura com luzes piscando, bombas vermelhas e brancas, loja com faixa vermelha, névoa baixa, o protagonista pequeno chegando a pé. |
| `nova-05-tiros.webp` | hq-ataque | Pátio do posto, clarão de um disparo perto das bombas, fumaça, infectados se virando para o som, luzes da cobertura piscando. |
| `nova-06-mulher.webp` | hq-ataque | Helena entre as bombas golpeando um infectado com um cano de ferro, outros dois se aproximando, expressão de medo e esforço, jaqueta azul. |
| `nova-07-porta.webp` | hq-ataque | Helena ferida, mão no braço, atravessando a porta da loja do posto e empurrando a porta, infectados logo atrás, luz quente saindo da loja. |
| `nova-08-desarmado.webp` | hq-ataque | Ponto de vista do protagonista escondido atrás de um carro no pátio, dois infectados batendo na porta da loja, outros vagando entre as bombas, mãos vazias em primeiro plano. |
| `nova-09-ferimento.webp` | ferimento | Interior simples da loja à noite, lampião, Helena apoiada no balcão apertando o braço ensanguentado, rosto pálido, rádio quebrado sobre o balcão. |
| `nova-10-corte.webp` | ferimento | Close do braço de Helena sob a luz do lampião, manga rasgada, corte fundo e irregular, mão do protagonista segurando o braço, dúvida no olhar dele ao fundo. |
| `nova-11-decisao.webp` | ferimento | Helena olhando para o protagonista, vulnerável mas firme, esperando a decisão dele, lampião entre os dois, interior escuro da loja. |
| `nova-12-lanterna.webp` | hq-bandidos | Noite atrás da oficina, o protagonista saindo de uma casinha de ferramentas com cobertores nos braços, facho de lanterna batendo no rosto dele. |
| `nova-13-bandidos.webp` | hq-bandidos | Dois bandidos no escuro: um com revólver baixo junto da perna e lanterna, outro com pedaço de cano, roupas sujas, sorrisos ameaçadores. |
| `nova-14-confronto.webp` | hq-bandidos | Confronto visto de lado: o protagonista de frente para os dois bandidos, mão perto da cintura, ninguém sabe quem está armado, casinha de ferramentas ao fundo. |
| `nova-15-tiro.webp` | bandidos-tiro | Clarão de tiro no escuro, um bandido caindo, o outro fugindo para a estrada, infectados se virando ao longe atraídos pelo som. |
| `nova-16-radio.webp` | hq-final | Interior da loja com papelões e cobertores no chão, Helena segurando o rádio consertado perto do ouvido, luz fraca do alto-falante, protagonista ao lado, primeira esperança. |

Os quadros seguidos de uma mesma cena precisam ser imagens diferentes, com mudança real de pose, enquadramento ou ação.

## Modelos 3D para o Blender

Hoje o jogo usa formas provisórias feitas de caixas. Exportar em glTF (.glb), escala em metros, origem no chão, texturas de até 1024 px.

| Arquivo final | Onde entra | Descrição |
|---|---|---|
| `presa/prototipo_3p/assets/modelos/casinha_ferramentas/casinha_ferramentas.glb` | Atrás da oficina, centro em (-14,5, 0, -10,5) | Casinha de madeira e zinco, 3,6 × 3,0 m, 2,5 m de altura, porta de 1,1 m na frente com cadeado, prateleira interna. |
| `presa/prototipo_3p/assets/modelos/radio_mesa/radio_mesa.glb` | Balcão da loja | Rádio de mesa antigo, 42 × 18 × 24 cm, tampa aberta mostrando a placa, três fios soltos (vermelho, preto, amarelo) e um capacitor eletrolítico estufado. |
| `presa/prototipo_3p/assets/modelos/porta_loja/porta_loja.glb` | Entrada da loja | Porta de madeira com vidro pequeno e maçaneta, 1,26 × 2,24 m, dobradiça na lateral esquerda. |

Os bandidos usam por enquanto `presa/assets/visual/bandido.glb`. Se quiser dois bandidos diferentes, modele um segundo personagem com revólver e outro com cano, no mesmo esqueleto.
