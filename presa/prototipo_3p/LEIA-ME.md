# PRESA — Teste de câmera em terceira pessoa

Protótipo isolado para comparar a câmera sobre o ombro com a isométrica, apenas no pátio do posto de gasolina. O jogo principal não foi alterado; a única mudança fora desta pasta exclui o teste da exportação web.

## Como rodar

No Godot 4.3, abra `Teste3P.tscn` e pressione **F6**, ou rode:

```
godot --path presa res://prototipo_3p/Teste3P.tscn
```

Para gerar o pacote Windows (requer os modelos de exportação do Godot 4.3):

```
GODOT=godot presa/prototipo_3p/empacotar.sh
```

Verificação automática:

```
godot --headless --path presa -s res://prototipo_3p/testes/teste_logica.gd
```

## Controles

| Tecla | Ação |
| --- | --- |
| WASD / mouse | Andar / olhar |
| Shift | Correr |
| C ou Ctrl | Agachar |
| V ou F | Ataque furtivo com a faca |
| Botão direito / esquerdo | Mirar / atirar |
| 1, 2, X | Trocar arma |
| R | Recarregar |
| E | Pegar munição |
| B | Bandagem |
| L | Lanterna |
| Q | Trocar ombro |
| Tab | Alternar câmera: primeira, terceira, isométrica |
| H, F11, Esc | Ajuda, tela cheia, pausa |

## Organização

- `scripts/Teste3P.gd`: controle, câmera, combate e a interface esperada pelos scripts reaproveitados.
- `scripts/Posto3D.gd`: cenário, luzes e colisão.
- `scripts/Faca3P.gd`, `Pistola3P.gd`, `Audio3P.gd`, `Infectado3P.gd`: estendem os scripts do jogo principal.
- `LICENCAS.md`: origem e licença dos assets.

## Limitações

- Só o exterior do posto; os prédios são fechados e o chão é plano.
- Não há animações próprias de agachar, andar de lado, recarregar ou morrer. Agachar e cair são poses procedurais.
- A câmera isométrica do teste mostra o mesmo cenário 3D, e não as ilustrações do jogo principal.
- Pegar munição não abre o inventário.
