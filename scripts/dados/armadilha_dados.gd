class_name ArmadilhaDados
extends Resource
## Uma armadilha de mesa do roguelite. Fica na lista "armadilhas" de um mundo (MundoDados) ou
## de um andar (AndarDados, as do chefe). O lugar na mesa é sorteado a cada andar, sempre longe
## das caçapas e fora da linha da saída. Crie com "Novo Recurso > ArmadilhaDados".

## O que ela faz com a bola:
## Obstáculo: a bola bate e volta. Grude: zona que freia. Bicho: obstáculo que anda enquanto
## as bolas rolam. Bombinha: explode na primeira batida e espalha tudo. Portal: vem em par,
## a bola entra numa e sai na outra.
@export_enum("Obstáculo", "Grude", "Bicho", "Bombinha", "Portal") var tipo := 0
## Como ela aparece (scripts/armadilhas.gd desenha cada uma).
@export_enum("copo", "poca", "balde", "areia", "caranguejo", "garrafa", "lama", "bombinha", "pedra", "cratera", "croche") var aparencia := "copo"
@export var nome := "" ## Como o jogo chama ela na abertura do andar ("Copo americano").
@export_range(0, 6) var quantidade := 1 ## No 1º andar do mundo (portal: pares).
@export_range(0, 6) var quantidade_segundo_andar := 2 ## No 2º andar do mundo (o mais difícil).
@export_range(0.02, 0.25, 0.005) var raio := 0.04 ## Tamanho na mesa (a bola tem 0.0286).
## Grude: atrito extra dentro da zona. Bombinha: força do estouro. Bicho: velocidade.
@export_range(0.1, 3.0, 0.05) var forca := 1.0

func count(second: bool) -> int:
	return quantidade_segundo_andar if second else quantidade
