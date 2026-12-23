# Genesis — Mundos e Civilizações · v0.2

Sandbox original de história emergente para um jogador. Observe um mundo autônomo, crie civilizações ou assuma o governo temporariamente. A prioridade é a profundidade da simulação e a compreensão das consequências, com gráficos 2D simples e originais.

## Como jogar

1. Use o Godot 4.8 (versão padrão, não .NET): https://godotengine.org/download/windows/
2. Extraia o ZIP do repositório em uma pasta nova e importe `project.godot`.
3. Abra o projeto e pressione **F5**. Quatro civilizações de demonstração aparecerão com o tempo pausado.
4. Pressione **Rodar** ou **+1 mês**. A velocidade pode chegar a 36×.

### Controles

- **Fundar reino:** defina nome, população, governo, economia, ideologia, fé oficial, política religiosa e orientação militar; escolha terra habitável livre.
- **Novo mundo:** comece com um mapa procedural vazio (salve antes).
- **Mapa:** roda do mouse para zoom, botão direito ou médio para arrastar, clique no território para selecionar um reino. Com bastante zoom, clique em um habitante; Ctrl+clique em uma cidade. Clique em um exército para investigar.
- **Camadas:** política, terreno, religião, ideologia e estabilidade; o botão Pessoas permite ocultar habitantes.
- **Reino:** inspecione recursos, estabilidade, liderança, políticas e exércitos. Assuma o governo para editar tributo e prioridades ou volte a observador.
- **Pessoas:** escolha cidadãos, veja profissão, idade, personalidade, crença, humor, fome, lealdade, clã, família, relações e localização.
- **Cidades:** acompanhe produção, população, edifícios, a infraestrutura e a situação local.
- **Sociedade:** veja clãs, facções, religião, ideologia e risco de instabilidade. É possível provocar uma revolta como observador.
- **Diplomacia:** selecione outro reino para investigar suas relações, comércio, aliança, guerra ou trégua. A guerra requer fronteira terrestre.
- **Crônica:** eventos com causas, consequências e filtros.
- **Salvar/Carregar:** arquivo local do mundo, independente do repositório. A v0.2 usa um novo arquivo, sem alterar os saves da v0.1 (não há migração automática).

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
- `scripts/world_map.gd`: desenho original do mapa, visualização e seleção.
- `scripts/main.gd`: interface, inspeção e controles.
- `tests/test_sim.gd`: simulação de dez anos, integridade da população e territórios, famílias, construções, diplomacia, guerra civil, batalhas, anexação, salvamento e continuação determinística.
- `tests/test_ui.gd`: teste headless de painéis, governo, inspeção, fundação e crônica.

Com Godot 4.8 no PATH:

```sh
godot --headless --editor --path . --import --quit
godot --headless --path . --script tests/test_sim.gd
godot --headless --path . --script tests/test_ui.gd
```
