# Genesis Legado v0.9 · Cartas e fronteiras

Abra project.godot no Godot 4.8 e pressione F5. Consulte o [guia da v0.9](docs/LEGADO_V09.md) para ordens contextuais, eventos, defesa e correspondência.

---

# Genesis Legado v0.8 — A vida no vale

Novo mapa local ampliado, animais, barra de ordens inferior, caça, criação, comércio, clima e objetivos. Consulte [o guia e os testes da v0.8](docs/LEGADO_V08.md). As versões anteriores permanecem em branches e cenas independentes.

---

# Genesis Legado v0.7 — Os dez fundadores

A versão atual inicia com dez adultos e tarefas individuais com transporte físico. Consulte [o guia, testes e limitações da v0.7](docs/LEGADO_V07.md). A v0.6 permanece em seu ramo e em sua cena original.

---

# Genesis — Legado · v0.6 (protótipo jogável)

**Reformulação:** o jogador governa um personagem e sua dinastia em uma comunidade medieval, não observa um mundo de civilizações sem metas. A versão antiga continua no projeto (`main.tscn`) e na ramificação principal v0.5.

## Primeira partida

1. Abra o projeto com Godot 4.8 e pressione **F5**. O senhorio de Vale de Auren começa **pausado** com 28 habitantes, dois soldados, dois campos, sete moradias incluindo o solar e reservas disponíveis. Afonso de Valença é o governante, e Martim é seu herdeiro.
2. Clique em **Obras → Lavoura** e em terreno livre. A obra reserva madeira/moedas e os construtores avançam a cada dia. Clique na obra para ver seu progresso e estabelecer prioridade. Para outras construções, repita o processo.
3. Em **Pessoas**, clique nos moradores do mapa ou procure seus nomes, veja famílias, saúde, lealdade, idade, trabalho e faça ordens de ofício. Nomeie um conselheiro, conceda favores, designe herdeiro ou celebre casamentos entre adultos elegíveis.
4. Construa uma igreja, quartel e ferraria. Recrute soldados reais no painel Guerra (armas necessárias); o treinamento evolui e deixa menos moradores nas atividades produtivas.
5. **Mapa regional** mostra quatro potências vizinhas, com forças e população maiores. Mande presentes, negocie alimentos e armas, forme alianças e estabeleça novos domínios. Várdena enviará a primeira exigência no dia 12. Recusar inicia uma ameaça anunciada; prepare a defesa ou negocie.
6. Use Rodar ou +1 dia. Velocidade ajustável de 1× a 4×. O jogo pausa ao perder o foco e em eventos críticos, incluindo falta de comida, sucessão, exigências de tributo e ameaças. A barra de espaço alterna a pausa. Esc cancela a colocação de edifícios.
7. Salve e carregue pelo menu; o arquivo `user://genesis_legado_v06.dat` é separado dos mundos antigos. O botão Nova pede confirmação.

## O que mudou

- Mapa local de 32 × 25 células com arte procedural 2D original em vista superior inclinada: personagens maiores com roupas por profissão, árvores, rio, caminhos, lavouras sazonais, telhados, interiores estilizados, obras e muralhas. Roda para zoom; arraste com botão direito para mover a câmera. Clique diretamente em um cidadão ou edifício. O modo **Interiores** alterna telhados e visualização interna.
- Economia diária e estoque real de alimentos, madeira, pedra, tesouro e armas. Produção depende de trabalhadores e instalações; capacidade habitacional limita o crescimento; colheitas variam conforme a estação. A população tem idade e necessidades persistentes, emigração não modelada, novos moradores e nascimentos quando há espaço e alimento. A passagem do tempo foi desenhada em 120 dias por ano de jogo, não como uma equivalência histórica.
- Construção encomendada de casa, lavoura, serraria, pedreira, armazém, igreja, quartel, ferraria, mercado e muralha. Custos são debitados antes de iniciar; avanços consomem trabalho efetivo. Sobreposição e margem do rio são bloqueadas.
- Dinastia, sucessão por herdeiro adulto ou membro da família, casamentos, crianças, conselheiro e risco de golpe quando a legitimidade cai. Se um golpe triunfa, o jogador pode continuar com um novo governante. A igreja aumenta satisfação e legitimidade. Tributação e prioridade afetam economia e estabilidade.
- Diplomacia, comércio, tributos, alianças e ataques anunciados no mapa regional. A expansão requer recursos e preparação militar. Objetivos sugeridos orientam a primeira partida sem uma vitória final obrigatória.

## Limites desta versão

É um primeiro recorte jogável da nova direção. O mapa regional tem regiões fixas e a expansão cria marcadores, ainda não povoados locais independentes. Batalhas são resolvidas por força militar e decisões de conselho, sem combate tático individual. Rotinas de caminhada são representação de casa/trabalho; não há ainda navegação com desvios de obstáculos, colisões físicas nem interiores arquitetônicos completos. Arte é desenhada proceduralmente; não é arte final de produção. Não há simulação integral de propriedade agrária, eleições, regência ou sistemas econômicos históricos nesta nova versão. O modo antigo mantém seus sistemas próprios.

## Verificação

Executar no Godot 4.8:

```sh
godot --headless --path . --script res://tests/test_legado.gd
godot --headless --path . --script res://tests/test_legado_ui.gd
```

Testes cobrem construção, consumo de materiais, sobreposição, treinamento, ameaça e pausa em crise, decisões diplomáticas, sucessão, salvamento, dois anos de simulação inicial e navegação dos painéis. A renderização visual não foi validada em janela gráfica nesta sessão; o Godot foi executado em modo headless.

---

# Histórico da versão anterior (sandbox v0.5)

# Genesis — Mundos e Civilizações · v0.5

Sandbox original de história emergente para um jogador. Observe um mundo autônomo, crie civilizações ou assuma o governo temporariamente. A prioridade é a profundidade da simulação e a compreensão das consequências, com gráficos 2D simples e originais.

## v0.5 — Civilizações em conflito

A atualização aprofunda as decisões dos reinos sem exigir que o jogador controle cada pessoa. Sistemas de governo, crenças, economia, sociedade e exército participam do mesmo ciclo mensal.

- **Instituições políticas:** democracias e repúblicas elegem líderes a cada quatro anos, com até três candidatos reais e votos dos habitantes adultos; afinidade ideológica, relações e avaliação do governo influenciam o resultado. Na monarquia, descendentes adultos têm preferência na sucessão; a teocracia procura um membro do clero. Militares insatisfeitos podem iniciar golpes de Estado. Reformas, divisões e revoluções alteram a política e podem criar novos reinos.
- **Economia:** capitalismo, comunismo, economia mista, feudalismo e cooperativa têm parâmetros distintos de produção, mercado, rendimentos e redistribuição. As riquezas individuais e a desigualdade aparecem na inspeção. O comércio internacional transfere excedentes e moedas entre os tesouros.
- **Arsenal e profissão:** ferro extraído das minas; ferreiros e ferrarias consomem recursos para produzir espadas, lanças, machados, arcos, bestas, escudos e armaduras. Equipamentos são retirados do estoque ao mobilizar um soldado e recuperados na desmobilização. A ficha informa equipamento, treinamento e função militar.
- **Guerra:** recrutamento voluntário ou obrigatório; cidadãos reais integram exércitos com diferentes equipamentos, treinamento, saúde e moral. Marcha por terra, fornecimento de suprimentos, muralhas e cercos tornam a conquista gradual. Tropas aparecem em formações no zoom próximo, com a quantidade real indicada; a diplomacia mostra perdas, forças, paz, trégua e rendição.
- **Intervenções:** como observador, use **Intervir** no painel Reino para adicionar recursos ou colonos, abençoar um cidadão, nomear um líder ou escolher terra livre adjacente. Edite nomes, governo, economia, ideologia, religião e política de recrutamento; crenças pessoais não são sobrescritas automaticamente. Também é possível provocar uma guerra ou revolta e assumir ou devolver o controle do reino.
- **Cenário jogável:** em **Novo mundo → Cinco reinos em disputa**, Valória, Irídia, Auren, Montara e Eldória iniciam com instituições diferentes e 94 pessoas no total. A configuração foi projetada para gerar interações sem determinar resultados; você pode intervir quando quiser. O mundo vazio continua disponível.
- **Leitura da simulação:** os painéis Reino, Sociedade, Pessoas, Cidades e Diplomacia mostram os dados novos; a Crônica registra causas e consequências de eleições, sucessões, comércio, reformas, revoluções, arsenais, confrontos e conquistas.

### Experimente esta partida

1. Abra **Novo mundo → Cinco reinos em disputa**.
2. Observe no modo Observador, velocidade 4× ou avance meses manualmente.
3. Escolha um reino e abra Sociedade para conhecer as facções e o próximo pleito. Em Diplomacia veja as relações, a guerra e o exército.
4. Assuma um reino militarista e escolha Domínio territorial ou Defesa. Experimente mudar essa prioridade se os alimentos ou a estabilidade ficarem baixos.
5. Volte a Observador e deixe a simulação seguir autonomamente. Use a Crônica para investigar o motivo dos acontecimentos.

**Salvamentos:** a v0.5 escreve em `genesis_world_v3.dat`. Quando não existe um save v3, o botão Carregar procura o save v2 (v0.2–v0.4.1), migra os campos novos e mantém o arquivo antigo separado. A população existente é preservada. O formato v3 não é compatível com as versões anteriores.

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
- **Novo mundo:** escolha um mapa vazio, a demonstração ou o cenário Cinco reinos em disputa (salve antes).
- **Mapa:** roda do mouse ou +/− para zoom, botão direito ou médio para arrastar. Povoado aproxima a capital; o botão de porcentagem retorna à vista geral. Clique no território ou no nome da capital para selecionar um reino. Com bastante zoom, clique em um habitante; Ctrl+clique em uma cidade e Shift+clique em uma instalação (ex.: lavoura), evitando que um personagem sobre ela receba o clique. Clique em um exército para investigar. O minimapa permite centralizar outra região. Use Ampliar mapa para ocultar/restaurar os painéis.
- **Camadas:** política, terreno, religião, ideologia e estabilidade; os botões Pessoas e Nomes permitem ocultar habitantes e rótulos. Passe o cursor sobre o mapa para ver as informações da camada ativa.
- **Reino:** inspecione recursos, estabilidade, liderança, políticas e exércitos. Assuma o governo para editar tributo, recrutamento e prioridades ou volte a observador; no modo observador, Intervir oferece poderes adicionais.
- **Pessoas:** procure cidadãos pelo nome, localize-os no mapa, veja profissão, idade, personalidade, crença, humor, fome, lealdade, clã, família, relações e localização.
- **Cidades:** acompanhe produção, população, edifícios, a infraestrutura e a situação local. Selecione uma lavoura, moradia ou outra instalação no mapa para ver quem trabalha ou reside nela.
- **Sociedade:** veja clãs, facções, religião, ideologia e risco de instabilidade. É possível provocar uma revolta como observador.
- **Diplomacia:** selecione outro reino para investigar suas relações, comércio, aliança, guerra ou trégua. A guerra requer fronteira terrestre.
- **Crônica:** eventos com causas, consequências e filtros. Clique em Investigar para abrir um habitante relacionado ou o reino correspondente. Recolha a crônica para ganhar espaço no mapa.
- **Salvar/Carregar:** arquivo local do mundo, independente do repositório. A v0.5 lê saves v2/v3 e escreve o v3 em arquivo separado. Salvamentos antigos mantêm a população já existente; para sentir a nova escala desde o início, abra o mundo de demonstração sem carregar o save antigo, ou crie um novo mundo. Saves v0.1 não são sobrescritos nem migrados automaticamente.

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

Esta versão já oferece uma partida autônoma, mas ainda está em fase de testes e balanceamento. As economias não simulam propriedade individual de cada empresa; o modelo político não pretende reproduzir sistemas reais de forma integral. Não há regência, munições ou logística individual. Os locais de residência e trabalho e os trajetos por território são calculados no plano do povoado, mas a rotina visual é uma representação contínua do mês, não uma simulação de cada dia em tempo real. Não há colisão física entre todos os agentes e edifícios; em locais extremamente congestionados, parte dos cidadãos e das construções sem espaço não é desenhada. A população real permanece intacta. As batalhas ocorrem em nível de exércitos, não com combate tático de cada indivíduo; não há guerra naval. A aparência, economia, diplomacia, IA e frequência das revoltas precisam de refinamento e balanceamento. As ideologias e religiões são modelos ficcionais simplificados, não simulações históricas ou científicas. Há limites de população para proteger o desempenho. O jogo não exige internet ou IA externa para rodar.

## Arquitetura e testes

- `scripts/society_rules.gd`: parâmetros e regras.
- `scripts/world_sim.gd`: simulação independente da interface.
- `scripts/civilization_politics.gd`: eleições, sucessão, reformas e golpes.
- `scripts/civilization_military.gd`: estoque, fabricação, equipamento, força militar e funções dos soldados.
- `scripts/settlement_layout.gd`: divisão do território, locais reais, persistência dos edifícios, estrada, residências e emprego.
- `scripts/world_art.gd`: pixel art procedural original, determinística.
- `scripts/world_map.gd`: desenho original do mapa, visualização e seleção.
- `scripts/main.gd`: interface, inspeção e controles.
- `tests/test_sim.gd`: simulação de dez anos, integridade da população e territórios, famílias, construções, diplomacia, guerra civil, batalhas, anexação, salvamento e continuação determinística.
- `tests/test_ui.gd`: teste headless de layout em múltiplas resoluções, painéis, governo, zoom, seleção por clique, busca, inspeção, fundação e crônica.
- `tests/test_art.gd`: teste headless das texturas, determinismo, animação e estações.
- `tests/test_civilizations.gd`: testes de sistemas políticos, economia e comércio, arsenal, mobilização, treinamento, rendição, intervenções, migração de save e simulação de 20–25 anos em várias seeds.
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
godot --headless --path . --script tests/test_civilizations.gd
```

A validação visual das texturas e sprites é feita separadamente; o layout e as interações são validados em testes automatizados headless. A aparência final na GPU e no Windows deve ser conferida ao jogar.
