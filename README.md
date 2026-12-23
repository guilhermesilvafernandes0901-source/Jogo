# Genesis — Mundos e Civilizações · v0.4.1

Sandbox original de história emergente para um jogador. Observe um mundo autônomo, crie civilizações ou assuma o governo temporariamente. A prioridade é a profundidade da simulação e a compreensão das consequências, com gráficos 2D simples e originais.

## v0.4.1 — domínio territorial

- Nova prioridade de governo **Domínio territorial**: permite a ocupação de uma região de terra livre por mês, em vez de a cada três meses, desde que haja alimento, madeira e estabilidade. O planejamento de novas cidades ocorre a cada três meses, com requisito populacional reduzido (24 habitantes por cidade, em vez de 32; primeira nova cidade a partir de 24). A expansão não toma territórios de outros reinos nem inicia guerras por si só. Governos autônomos expansionistas podem escolher essa prioridade em condições favoráveis e trocá-la em caso de crise.
- No painel Reino, escolha **Assumir governo**, selecione **Domínio territorial** e clique em **Aplicar política**. A prioridade vigente é exibida no painel e as conquistas de terra livre são registradas na Crônica.

## O que mudou na v0.4 — povoados vivos

Esta versão responde à experiência de muitos habitantes visualmente comprimidos no mesmo quadrado. A população cresce com mais calma, a arquitetura ocupa locais reais e a rotina é mais legível.

- **Escala humana:** o mundo de demonstração começa com 60 pessoas em quatro povoados; novos reinos começam com 14 colonos por padrão (entre 5 e 80 na fundação). Os nascimentos são mais espaçados e dependem de moradia, comida e satisfação. O limite de novos nascimentos é 240 por reino e 1.200 no mundo; guerras, anexações ou salvamentos antigos podem superar o teto de um reino sem apagar ninguém.
- **Locais reais:** cada cidade reserva terras habitáveis de seu próprio reino para moradias, lavouras, serrarias, minas, oficinas, templos, mercados e quartéis. Construções conservam suas posições durante a expansão, salvo mudança de soberania ou reorganização do território. Estradas conectam essas instalações; os registros de construções não são inflados pela renderização.
- **Rotinas:** moradores recebem uma casa e local de trabalho associados ao seu ofício e à infraestrutura construída. Famílias podem compartilhar uma moradia. Trabalhadores seguem trajetos entre os locais, permanecem no trabalho e voltam para casa; os agricultores aparecem nos campos e trabalhadores informais são identificados quando ainda não há instalação própria. A produtividade considera a disponibilidade do local de trabalho.
- **Movimento tranquilo:** a animação local representa uma rotina diária e tem ritmo independente da velocidade dos meses. A economia, a demografia e a política continuam sendo simuladas mensalmente. Pausar também congela as rotinas.
- **Sem multidões sobrepostas:** no zoom detalhado, o mapa limita a quantidade de pessoas desenhadas por região e evita sprites muito próximos. Todos os indivíduos permanecem no simulador e no seletor de pessoas; o HUD informa quantos foram omitidos por lotação. O habitante selecionado tem prioridade.
- **Arte nova:** terreno e sprites com resolução de 32×32 pixels, campos cercados com culturas que mudam conforme a estação, árvores variadas, casas com janelas e telhados detalhados, trajes distintos por profissão e pequenas animações de trabalho. Caminhos e clareiras menores deixam o ambiente menos quadriculado.
- **Visão local:** inicia perto de um povoado, crônica recolhida para ganhar espaço, zoom até 2200%, botão Povoado e vista geral no indicador de zoom. Shift+clique em uma instalação para ver seus moradores ou trabalhadores; clique em um personagem para investigar sua vida.

### Prévia da arte e de um povoado gerado

Estas imagens mostram a arte e os locais produzidos pelo código. São prévias geradas separadamente, não capturas da interface na GPU.

![Povoado inicial, com moradias, lavouras e trabalhadores atribuídos](docs/previews/village.png)

![Sprites de construções e profissões](docs/previews/sprites.png)

![Terreno procedural](docs/previews/terrain.png)

## Como jogar

1. Use o Godot 4.8 (versão padrão, não .NET): https://godotengine.org/download/windows/
2. Extraia o ZIP do repositório em uma pasta nova e importe `project.godot`.
3. Abra o projeto e pressione **F5**. Quatro civilizações de demonstração aparecerão com o tempo pausado, e a câmera aproxima um dos povoados.
4. Pressione **Rodar** para observar as rotinas locais e o tempo avançar, ou **+1 mês** para avançar a simulação manualmente. A velocidade de 1× é mais calma; até 36× continua disponível para longos períodos.

### Controles

- **Fundar reino:** defina nome, população, governo, economia, ideologia, fé oficial, política religiosa e orientação militar; escolha terra habitável livre.
- **Novo mundo:** comece com um mapa procedural vazio (salve antes).
- **Mapa:** roda do mouse ou +/− para zoom, botão direito ou médio para arrastar. Povoado aproxima a capital; o botão de porcentagem retorna à vista geral. Clique no território ou no nome da capital para selecionar um reino. Com bastante zoom, clique em um habitante; Ctrl+clique em uma cidade e Shift+clique em uma instalação (ex.: lavoura), evitando que um personagem sobre ela receba o clique. Clique em um exército para investigar. O minimapa permite centralizar outra região. Use Ampliar mapa para ocultar/restaurar os painéis.
- **Camadas:** política, terreno, religião, ideologia e estabilidade; os botões Pessoas e Nomes permitem ocultar habitantes e rótulos. Passe o cursor sobre o mapa para ver as informações da camada ativa.
- **Reino:** inspecione recursos, estabilidade, liderança, políticas e exércitos. Assuma o governo para editar tributo e prioridades ou volte a observador.
- **Pessoas:** procure cidadãos pelo nome, localize-os no mapa, veja profissão, idade, personalidade, crença, humor, fome, lealdade, clã, família, relações e localização.
- **Cidades:** acompanhe produção, população, edifícios, a infraestrutura e a situação local. Selecione uma lavoura, moradia ou outra instalação no mapa para ver quem trabalha ou reside nela.
- **Sociedade:** veja clãs, facções, religião, ideologia e risco de instabilidade. É possível provocar uma revolta como observador.
- **Diplomacia:** selecione outro reino para investigar suas relações, comércio, aliança, guerra ou trégua. A guerra requer fronteira terrestre.
- **Crônica:** eventos com causas, consequências e filtros. Clique em Investigar para abrir um habitante relacionado ou o reino correspondente. Recolha a crônica para ganhar espaço no mapa.
- **Salvar/Carregar:** arquivo local do mundo, independente do repositório. A v0.4 preserva a leitura dos saves v0.2/v0.3 e cria o plano dos povoados na primeira leitura. Salvamentos antigos mantêm a população já existente; para sentir a nova escala desde o início, abra o mundo de demonstração sem carregar o save antigo, ou crie um novo mundo. Saves v0.1 não são sobrescritos nem migrados automaticamente.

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

A versão implementa a primeira iteração de todos os sistemas acima. Os locais de residência e trabalho e os trajetos por território são calculados no plano do povoado, mas a rotina visual é uma representação contínua do mês, não uma simulação de cada dia em tempo real. Não há colisão física entre todos os agentes e edifícios; em locais extremamente congestionados, parte dos cidadãos e das construções sem espaço não é desenhada. A população real permanece intacta. As batalhas ocorrem em nível de exércitos, não com combate tático de cada indivíduo; não há guerra naval. A aparência, economia, diplomacia, IA e frequência das revoltas precisam de refinamento e balanceamento. As ideologias e religiões são modelos ficcionais simplificados, não simulações históricas ou científicas. Há limites de população para proteger o desempenho. O jogo não exige internet ou IA externa para rodar.

## Arquitetura e testes

- `scripts/society_rules.gd`: parâmetros e regras.
- `scripts/world_sim.gd`: simulação independente da interface.
- `scripts/settlement_layout.gd`: divisão do território, locais reais, persistência dos edifícios, estrada, residências e emprego.
- `scripts/world_art.gd`: pixel art procedural original, determinística.
- `scripts/world_map.gd`: desenho original do mapa, visualização e seleção.
- `scripts/main.gd`: interface, inspeção e controles.
- `tests/test_sim.gd`: simulação de dez anos, integridade da população e territórios, famílias, construções, diplomacia, guerra civil, batalhas, anexação, salvamento e continuação determinística.
- `tests/test_ui.gd`: teste headless de layout em múltiplas resoluções, painéis, governo, zoom, seleção por clique, busca, inspeção, fundação e crônica.
- `tests/test_art.gd`: teste headless das texturas, determinismo, animação e estações.
- `tests/test_village.gd`: locais e trajetos válidos, estabilidade das construções, população moderada, salvamento e caso de 564 moradores.
- `tests/test_ui.gd` também verifica o limite visual de densidade em um mundo legado muito apertado.
- `assets/fonts/`: fonte Fraunces sob SIL Open Font License, licença incluída.

Com Godot 4.8 no PATH:

```sh
godot --headless --editor --path . --import --quit
godot --headless --path . --script tests/test_sim.gd
godot --headless --path . --script tests/test_ui.gd
godot --headless --path . --script tests/test_art.gd
godot --headless --path . --script tests/test_village.gd
```

A validação visual das texturas e sprites é feita separadamente; o layout e as interações são validados em testes automatizados headless. A aparência final na GPU e no Windows deve ser conferida ao jogar.
