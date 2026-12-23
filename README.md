# Genesis — Mundos e Civilizações

Protótipo original de sandbox de história emergente, com visão aérea simples e prioridade à simulação. O projeto é pessoal, single-player, e roda no Godot 4 (GDScript, renderizador Compatibility).

## Executar

1. Baixe o Godot 4 padrão: https://godotengine.org/download/windows/
2. Importe o arquivo `project.godot` pelo gerenciador de projetos.
3. Pressione F5. Um mapa com três reinos já será criado, inicialmente pausado.

### Controles
- Pausar/Rodar, +1 mês, velocidades: controla o tempo.
- + Fundar reino: configure a civilização e clique em terra livre.
- Novo mapa: cria um mundo vazio para experimentos.
- Clique em um território para inspecionar o reino. Roda do mouse aproxima; botão direito/médio arrasta.
- Assumir governo permite definir tributo e prioridade de alimento, e voltar ao modo observador.
- Editar características altera regime, economia, ideologia, religião oficial e orientação militar.
- Salvar/Carregar preserva mapa, reinos, calendário, estado aleatório e crônica.

## Estado da versão 0.1

Implementado: mapa procedural, territórios, reinos configuráveis, recursos e moradias, crescimento populacional agregado, produção sazonal, estabilidade, expansão autônoma, intervenções simples e log causal, salvamento local.

**Limites:** os modelos políticos, ideológicos e religiosos são dados editáveis, mas ainda não têm efeitos sistêmicos específicos. A população é simulada de maneira agregada; não existe IA individual nem animação de pessoas. Guerras, exércitos, conquistas, facções e revoluções ainda não foram implementados. Os valores econômicos são provisórios, sem balanceamento histórico. Esta é uma fundação técnica, não o jogo completo.

## Arquitetura

- `scripts/world_sim.gd`: núcleo da simulação e eventos, independente do renderizador.
- `scripts/world_map.gd`: visualização e seleção do mapa.
- `scripts/main.gd`: interface, tempo, criação e edição de reinos.
- `tests/test_sim.gd`: teste headless de criação, expansão, políticas e salvamento.

Teste (com Godot 4 no PATH):

```sh
godot --headless --editor --path . --import --quit
godot --headless --path . --script tests/test_sim.gd
```

## Próximas versões

1. Habitantes individuais (identidade, profissões, necessidades, personalidade e memória).
2. Assentamentos com cadeias produtivas; leis, efeitos de modelos econômicos e religião.
3. Diplomacia, exércitos e guerras; transferência de território mantendo sua história.
4. Facções e crises; separatismo, revoluções, guerras civis e mudanças de regime.
5. Otimização de grandes mundos e painéis de investigação e genealogia.
