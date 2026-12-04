class_name AndarDados
extends Resource
## Um andar da corrida. A ordem dos andares fica na Campanha (dados/campanha.tres).

enum Tipo { DESAFIO, DUELO }

@export var mundo: MundoDados ## Onde o andar acontece (cenário e regra).
## Desafio: limpar a mesa com tacadas contadas. Duelo: Bola 8 contra um bot.
@export var tipo := Tipo.DESAFIO
## Desafio: bolas na mesa (até 14). Duelo: bolas de cada lado, lisas e listradas (até 7), mais a 8.
@export_range(1, 14) var bolas := 3
@export_range(0, 20) var tacadas_extras := 3 ## Desafio: tacadas além de uma por bola.
@export var segundo_andar := false ## Usa a regra forte do mundo e liga o "Andar2" do cenário.

@export_group("Duelo")
@export var adversario := "" ## Nome do bot.
@export var personagem: PackedScene ## Quem fica em pé ao lado da mesa (cenas/personagens/*.tscn).
@export_enum("Fácil", "Médio", "Difícil") var nivel_do_bot := 0
## O jeito dele de complicar (scripts/manhas.gd): Ajeitadinha = empurra bola dele escondido;
## Cartola = tampa uma caçapa na sua vez; Crochê = deixa paninhos que freiam a bola;
## Lei do Rei = tampa uma caçapa e joga de novo quando erra.
@export_enum("Nenhuma", "Ajeitadinha", "Cartola", "Crochê", "Lei do Rei") var manha := 0

@export_group("Chefe")
@export var chefe := "" ## Texto do chefe ("O Avarento: caçapas apertadas"). Vazio = andar normal.
@export_range(0.5, 1.5, 0.05) var cacapas := 1.0 ## Tamanho das caçapas (0.85 = 15% menores).
@export_range(0.0, 0.5, 0.05) var atrito_extra := 0.0 ## Pano mais pesado.
## Armadilhas a mais só neste andar (somam com as do mundo). Bom para chefes.
@export var armadilhas_extras: Array[ArmadilhaDados] = []

func is_duel() -> bool:
	return tipo == Tipo.DUELO
