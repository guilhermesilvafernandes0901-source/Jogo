# Genesis Legado v0.9 · Cartas e fronteiras

Extraia o ZIP completo da branch genesis-legado-v0.9, importe project.godot pelo Godot 4.8 e pressione F5. O jogo começa pausado. Espaço inicia ou pausa. O botão +1 dia avança até o próximo dia ou uma decisão.

## Primeiros minutos

- Clique em um adulto no mapa ou em Pessoas. A barra mostra sete ordens ilustradas. Escolha Madeira e clique em uma árvore para acompanhar a entrega. O governante e crianças não executam trabalho manual.
- Esc ou Fechar encerra a seleção. Sem ordem pendente, clicar no chão também fecha a barra. Obras permite novos projetos mesmo sem selecionar um morador.
- Em Dipl., selecione Monteluz e solicite uma patrulha. O mensageiro cobra três moedas. Leia a resposta dois dias depois. Relação de pelo menos 30 ou aliança garante ajuda por 12 dias. Saudações aumentam a relação em 6. Patrulhas renovam a duração sem acumular bônus.
- A primeira ocorrência aleatória chega entre os dias 3 e 6. A próxima demora de 6 a 11 dias. Os irmãos precisam de duas vagas e 12 alimentos. Granizo e enchentes ameaçam os estoques.
- Bandidos vêm do oeste e piratas desembarcam a leste. Pague pela passagem, mobilize habitantes ou defenda com a força disponível. Clique no aviso para localizar o grupo. Recrute em Guerra antes da chegada. Após dois dias, uma defesa igual ou superior à força inimiga impede o saque.
- Os invasores seguem uma rota direta ilustrada. O combate é calculado em grupo, sem controle individual dos soldados. As cartas oferecem escolhas predefinidas.
- Salvar e Carregar usam user://genesis_legado_v09.dat. A v0.8 mantém seu arquivo separado.

## Verificação

Execute os comandos na pasta do projeto após importar os recursos.

```sh
godot --headless --script tests/legado09_test.gd
godot --headless --script tests/legado09_ui_test.gd
```

Os testes cobrem um cenário de 120 dias, persistência de incursão e mensageiro, respostas, custos, vitórias e derrotas, e interface a 1280 × 800. A aparência gráfica no Windows ainda precisa de avaliação manual.
