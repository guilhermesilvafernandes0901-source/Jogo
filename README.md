# Genesis — Mundos e Civilizações · v0.3

Sandbox original de história emergente para um jogador. Observe um mundo autônomo, crie civilizações ou assuma o governo temporariamente. A prioridade é a profundidade da simulação e a compreensão das consequências, com gráficos 2D simples e originais.

## O que mudou na v0.3

Uma atualização visual e de usabilidade, mantendo o núcleo de simulação e os salvamentos da v0.2.

- Terreno desenhado em pixel art original: mar, praias, planícies, árvores e montanhas com variações determinadas pela semente do mundo.
- Construções próprias por tipo (moradia, campo, serraria, mina, oficina, mercado, templo, quartel e muralha). Cidades maiores ocupam visualmente mais células já pertencentes ao reino; as quantidades exatas permanecem nos painéis.
- Personagens com cor do reino, visual de profissão, idade e variação de aparência; os soldados mobilizados têm marcadores de exército e efetivo.
- Mapa com zoom de até 1600%, minimapa interativo ao aproximar, nomes selecionáveis, realce, fronteiras, inspeção do terreno e modo de mapa ampliado.
- Interface em português com tema próprio, indicadores mundiais, cartões de recursos, barras de estabilidade e legitimidade, retratos, busca de habitantes e crônica com links para investigação.
- Controles de zoom, pausa, localização, recolher/expandir a crônica e restaurar os painéis. O jogo continua funcionando sem internet nem serviços externos.

### Prévia da arte gerada pelo próprio jogo

Estas imagens são prévias das texturas originais e dos sprites; não são capturas da interface em execução.

![Terreno procedural](docs/previews/terrain.png)

![Sprites de construções e profissões](docs/previews/sprites.png)

## Como jogar

1. Use o Godot 4.8 (versão padrão, não .NET): https://godotengine.org/download/windows/
2. Extraia o ZIP do repositório em uma pasta nova e importe `project.godot`.
3. Abra o projeto e pressione **F5**. Quatro civilizações de demonstração aparecerão com o tempo pausado.
4. Pressione **Rodar** ou **+1 mês**. A velocidade pode chegar a 36×.

### Controles

- **Fundar reino:** defina nome, população, governo, economia, ideologia, fé oficial, política religiosa e orientação militar; escolha terra habitável livre.
- **Novo mundo:** comece com um mapa procedural vazio (salve antes).
- **Mapa:** roda do mouse ou +/− para zoom, botão direito ou médio para arrastar. Clique no território ou no nome da capital para selecionar um reino. Com bastante zoom, clique em um habitante; Ctrl+clique em uma cidade (incluindo quarteirões visuais). Clique em um exército para investigar. O minimapa permite centralizar outra região. Use Ampliar mapa para ocultar/restaurar os painéis.
- **Camadas:** política, terreno, religião, ideologia e estabilidade; os botões Pessoas e Nomes permitem ocultar habitantes e rótulos. Passe o cursor sobre o mapa para ver as informações da camada ativa.
- **Reino:** inspecione recursos, estabilidade, liderança, políticas e exércitos. Assuma o governo para editar tributo e prioridades ou volte a observador.
- **Pessoas:** procure cidadãos pelo nome, localize-os no mapa, veja profissão, idade, personalidade, crença, humor, fome, lealdade, clã, família, relações e localização.
- **Cidades:** acompanhe produção, população, edifícios, a infraestrutura e a situação local.
- **Sociedade:** veja clãs, facções, religião, ideologia e risco de instabilidade. É possível provocar uma revolta como observador.
- **Diplomacia:** selecione outro reino para investigar suas relações, comércio, aliança, guerra ou trégua. A guerra requer fronteira terrestre.
- **Crônica:** eventos com causas, consequências e filtros. Clique em Investigar para abrir um habitante relacionado ou o reino correspondente. Recolha a crônica para ganhar espaço no mapa.
- **Salvar/Carregar:** arquivo local do mundo, independente do repositório. A v0.3 preserva o formato e o arquivo da v0.2. Saves v0.1 não são sobrescritos nem migrados automaticamente.

## O que foi implementado

- Habitantes persistentes com profissões, diferentes traços, necessidades, movimento, vínculos sociais, casamentos, filhos, envelhecimento e mortes.
- Clãs, parentesco, lideranças e crenças individuais distintas da política oficial.
- Cidades que fundam construções, geram recursos, crescem e expandem suas fronteiras; novos assentamentos.
- Políticas que alteram produção, tributação, recrutamento, satisfação e lealdade. Modelos simplificados de diferentes regimes, economias, ideologias e políticas religiosas.
- Diplomacia autônoma, comércio, alianças, disputas, guerra e tréguas.
- Mobilização de cidadãos como militares, movimento de exércitos, batalhas, conquista e anexação de território/cidades, preservando os registros da população conquistada.
- Facções e separatismo, pressão política, crises e guerras civis; possibilidade de novos reinos após revoltas.
- Modo observador e modo governo, intervenções diretas, mapa temático, histórico de eventos e salvamento.

## Ainda é um protótipo

A versão implementa a primeira iteração de todos os sistemas acima. O movimento não é navegação individual sofisticada: as posições são atualizadas pela simulação e interpoladas graficamente. As batalhas ocorrem em nível de exércitos, não com combate tático de cada indivíduo; não há guerra naval. A aparência, economia, diplomacia, IA e frequência das revoltas precisam de refinamento e balanceamento. As ideologias e religiões são modelos ficcionais simplificados, não simulações históricas ou científicas. Há limites de população para proteger o desempenho. O jogo não exige internet ou IA externa para rodar.

## Arquitetura e testes

- `scripts/society_rules.gd`: parâmetros e regras.
- `scripts/world_sim.gd`: simulação independente da interface.
- `scripts/world_art.gd`: pixel art procedural original, determinística.
- `scripts/world_map.gd`: desenho original do mapa, visualização e seleção.
- `scripts/main.gd`: interface, inspeção e controles.
- `tests/test_sim.gd`: simulação de dez anos, integridade da população e territórios, famílias, construções, diplomacia, guerra civil, batalhas, anexação, salvamento e continuação determinística.
- `tests/test_ui.gd`: teste headless de layout em múltiplas resoluções, painéis, governo, zoom, seleção por clique, busca, inspeção, fundação e crônica.
- `tests/test_art.gd`: teste headless das texturas, determinismo e sprites.
- `assets/fonts/`: fonte Fraunces sob SIL Open Font License, licença incluída.

Com Godot 4.8 no PATH:

```sh
godot --headless --editor --path . --import --quit
godot --headless --path . --script tests/test_sim.gd
godot --headless --path . --script tests/test_ui.gd
godot --headless --path . --script tests/test_art.gd
```

A validação visual das texturas e sprites é feita separadamente; o layout e as interações são validados em testes automatizados headless. A aparência final na GPU e no Windows deve ser conferida ao jogar.
