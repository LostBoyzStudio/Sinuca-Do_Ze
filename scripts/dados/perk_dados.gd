class_name PerkDados
extends Resource
## Um perk do Rei da Mesa. Nome, texto e limite são daqui; o efeito é programado no jogo
## pelo id (run.gd e physics.gd), então um id novo precisa de código para fazer algo.

@export var id := ""
@export var nome := ""
@export var descricao := ""
@export_range(1, 9) var maximo := 1 ## Quantas vezes pode ser pego numa corrida.
@export var mundo: MundoDados ## Se preenchido, só é oferecido até esse mundo passar.
@export_enum("ball8", "ball", "crown", "duo", "cue", "chalk", "note", "gear", "beer", "heart", "star", "bar", "camera", "vinyl", "wrench", "sun", "palm", "fire", "moon", "coco", "level", "boot", "power", "cash", "key", "plus") var icone := "star"
