# Genesis Legado — v0.7: Os dez fundadores

## Como jogar
Importe `project.godot` no Godot 4.8 e pressione F5. O jogo inicia pausado, no Vale de Auren.
Use a ficha Pessoas ou clique no personagem. Escolha um trabalhador adulto, clique em
"Cortar madeira", "Coletar pedra", "Cultivar lavoura" ou "Construir obra" e clique no alvo.
O personagem caminha, trabalha e carrega a produção até o armazém. Você também pode
atribuir um ofício contínuo; coletores buscam outro nó quando o anterior se esgota.
Use a roda para ampliar e arraste com o botão direito para mover o mapa.

Comece com Afonso (governante), cinco homens e cinco mulheres ao todo, todos adultos.
Há quatro agricultores, dois lenhadores, um pedreiro, um construtor e um servo.
A aldeia começa com um solar, três casas, duas lavouras, armazém e recursos de partida.
Consulte a fome, cansaço, necessidade social, saúde, lealdade, ação e carga de cada pessoa.
O tempo é dividido em 48 passos por dia (7 segundos/dia em 1×). Espaço pausa/roda;
"+1 dia" executa os passos até o dia seguinte. Eventos governamentais bloqueiam o relógio.

## Obras e população
- Aba Obras: escolha o projeto, posicione e designe um construtor. Madeira/pedra são
  reservadas do estoque; o construtor retira lotes de até 12 no armazém, leva ao
  canteiro e só constrói depois da entrega de todos os materiais.
- Coleta extrai árvores e rochas finitas. O estoque aumenta só quando o trabalhador
  chega ao armazém. Lavouras param de colher quando o estoque está suficiente; as
  estações e a prioridade Abastecimento modificam o rendimento.
- Os adultos podem se casar por ordem do governante (12 moedas); afinidades se formam
  quando convivem na praça e permitem casamentos espontâneos. O casamento exige
  adultos solteiros de famílias diferentes e de sexos opostos, neste modelo.
- Casais podem ter filhos após gestação de 90 dias de jogo, com saúde e reserva de
  alimento adequadas. Há intervalo mínimo de 20 dias entre nascimentos no povoado,
  120 dias para cada mãe voltar a engravidar e limite de 48 moradores / capacidade
  das casas. Uma criança trabalha apenas aos 18 anos de jogo (120 dias/ano).
  Pais e filhos são vinculados; um filho da dinastia pode ser designado herdeiro.
- A diplomacia e as decisões da v0.6 continuam. Primeira exigência de tributo no
  dia 45, e não no dia 12, para dar mais tempo de desenvolver a aldeia.
- Salve e carregue pelo menu. O arquivo v0.7 é separado do v0.6 e inclui posições,
  cargas, nós, vínculos, gravidez, estado do relógio e estoque.

## Testes e limitações
Executar na raiz do projeto (Godot 4.8):
```sh
godot --headless --path . --script tests/legado07_test.gd
godot --headless --path . --script tests/legado07_ui_test.gd
godot --headless --path . --script tests/test_legado.gd
godot --headless --path . --script tests/test_legado_ui.gd
```
Nesta revisão: 17 verificações de simulação e 9 de interface sem falhas; testes
antigos de simulação e interface também sem falhas. 120 dias simulados com a
configuração inicial, resolvendo as decisões, mantiveram os dez adultos vivos,
com 119,5 alimentos ao final. Nascimento testado com gestação configurada por
teste para verificar prazo e genealogia. Um segundo cenário de 210 dias confirmou concepção e nascimento naturais após o casamento, sem exceder a capacidade.
A interface foi exercitada em modo headless; não houve teste manual gráfico no Windows.

Limitações conhecidas:
- Deslocamento contínuo, mas em linha reta; ainda não há navegação por obstáculos
  ou entrada em interiores. A arte é procedural e não há animações de ferramentas.
- Agricultura usa ciclos curtos de cultivo/colheita, sem semeadura individual,
  irrigação ou estoque perecível. Recursos naturais são finitos, sem regeneração.
- Fome, descanso e vínculos são simplificados; não há doenças, inventário pessoal
  complexo, educação infantil, partos com risco ou sistema avançado de consentimento.
- Construções usam estoque central; não há um sistema geral de carreteiros,
  cancelamento de projetos com reembolso ou entregas físicas para comércio externo.
- Casais compartilham moradia se houver vaga; não existe planejamento completo de
  quartos e famílias podem permanecer em casas diferentes. O limite de população
  é intencional para manter legibilidade.
- Exércitos e diplomacia continuam abstratos, como na v0.6; não há guerra tática.
- Salvamentos v0.6 não são migrados automaticamente. A cena e os scripts da v0.6
  permanecem intactos em `legacy.tscn` e `scripts/legacy_reform/`.
