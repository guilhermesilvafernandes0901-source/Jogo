# Genesis Legado v0.8 — A vida no vale

## Início rápido
Importe o arquivo `project.godot` no Godot 4.8 e pressione F5.
O jogo inicia pausado com dez adultos (cinco homens e cinco mulheres), uma aldeia,
trinta animais selvagens e quatro animais domésticos. O governante é Afonso.

1. Escolha um morador na faixa inferior ou clique nele no mapa.
2. Escolha Madeira, Pedra, Frutos, Cultivar, Construir, Caçar ou Domesticar na barra
   inferior, depois clique no alvo. O morador caminha, executa e transporta o recurso.
3. Use a lista **+ Nova obra** para posicionar um projeto. Construtores entregam
   materiais reservados antes de construir.
4. Espaço inicia/pausa o tempo. A roda altera o zoom, o botão direito arrasta a
   câmera, WASD/setas deslocam a câmera, e o minimapa permite saltar pelo terreno.
   **Centro** retorna à aldeia e **Mapa todo** mostra a extensão do vale.
5. O painel **Animais** lista a fauna, saúde, produtos, rebanho e comercio de lã.
   **Marcos** mostra objetivos opcionais com recompensas. **Governo** e **Dipl.**
   mantêm as decisões dinásticas e relações externas. O botão **Painel** esconde
   ou mostra o inspetor para dar mais espaço ao mapa.

## O que mudou
- Mapa local de 64 x 48 células (3.072 células contra 800 na v0.7: 3,84 vezes a área),
  2.560 x 1.920 unidades de mundo, com florestas, afloramentos minerais, arbustos
  de frutos, rio, trilhas, prados e quatro níveis de materiais/cores sazonais.
- Arte original procedural: textura de terreno em cache, variação de vegetação,
  telhados com ripas e interiores com piso, paredes e mobiliário, fazendas,
  armazenamento visível, personagens ampliados, animais identificáveis e minimapa.
- Barra de comandos permanente na parte inferior; seleção rápida de moradores;
  inspector recolhível, construção por lista e painel de objetivos.
- Caminhos de trabalhadores calculados com AStarGrid2D em torno de edificações
  prontas. Mapa e câmera usam escala ampliada com zoom e visão geral.
- Seis espécies: ovelha, vaca, galinha, cervo, javali e lebre. Animais se deslocam
  e possuem identificação, sexo, saúde e estado selvagem/doméstico.
- Caçar rende alimentos que precisam ser levados ao armazém. Javali pode ferir o
  caçador. Domesticáveis: ovelha, vaca e galinha; é necessário espaço no curral
  e dois alimentos. Pastor cuida do rebanho e transporta lã, leite/ovos (alimento).
  Reprodução por pares, limitada pelas vagas; fauna selvagem reposta por migração.
- Construções novas: curral, horta, poço e enfermaria. Poço reduz impacto da seca;
  chuva favorece colheitas; curandeiro aproxima-se de pessoas feridas e as trata.
  Frutos se regeneram em ciclos.
- Mercado permite vender cinco unidades de lã por 18 moedas; intervalo de três
  dias entre negociações. Marcos dão ouro por caça, domesticação, casa, poço,
  igreja e designação de herdeiro.
- Encontros com viajantes a partir do dia 18: aceitar dois agricultores custa 18
  alimentos e duas vagas de moradia. O limite de moradores é 64; filhos e
  casamentos da versão anterior continuam.
- Salvamento independente em `user://genesis_legado_v08.dat`; v0.7 e v0.6 intactas.
  
## Validação
Godot 4.8:
```sh
godot --headless --path . --script tests/legado08_test.gd
godot --headless --path . --script tests/legado08_ui_test.gd
godot --headless --path . --script tests/legado07_test.gd
godot --headless --path . --script tests/legado07_ui_test.gd
```
23 verificações de simulação e 14 verificações de interface v0.8 aprovadas.
17 verificações de simulação e 9 de interface v0.7 também aprovadas.
Cenário de 120 dias na v0.8 com escolhas de eventos resolvidas pelo teste:
14 moradores vivos, 178,5 alimentos e 143,8 moedas. Não é garantia de
sobrevivência para qualquer combinação de ordens, clima ou decisões do jogador.

## Limitações
- Arte procedural original, sem pacote de sprites comercial, animações de
  ferramentas detalhadas, iluminação física, som ou móveis individuais interativos.
  A interface foi testada em headless a 1280 x 800; o display gráfico virtual
  não pôde ser iniciado neste ambiente. A apresentação em Windows não foi
  verificada manualmente.
- O caminho evita construções prontas pelo grid; há casos especiais de saída
  de células ocupadas que recorrem a deslocamento direto. Animais usam movimento
  simples, com desvio local; não há colisão individual entre todos os habitantes.
- Pastoreio e reprodução simplificados, produtos de vacas/galinhas entram como
  alimento genérico, não há inventário de rações nem estábulos individuais.
  Todas as vagas de currais contam para o limite, mas os animais se concentram
  no primeiro curral. Caça exige novo alvo depois de abater.
- Clima, agricultura, poço e enfermaria são abstrações de jogabilidade, não
  um simulador fisiológico; não há irrigação/água individual ou diagnósticos.
- A guerra externa continua por eventos e estatísticas, não combate tático.
- Salvamentos v0.7 e v0.6 não migram para v0.8.
