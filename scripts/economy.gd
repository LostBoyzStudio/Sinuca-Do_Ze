extends RefCounted
## Carteira do jogador: dinheiro, apostas, cervejas e o quanto ele está bêbado. Salva sozinha.

const SAVE_PATH := "user://carteira.json"
const START := 100
const FEE := 2   ## Ficha para jogar valendo dinheiro (não volta).
const STEP := 5  ## A aposta sobe e desce de 5 em 5.
const BEER := 10
const DRUNK_MAX := 20.0 ## Com 20 cervejas na cabeça a mira fica no "modo impossível".
## Quanto o bot põe na mesa, em relação à sua aposta: quanto mais difícil, mais ele banca.
const COVER := [1.0, 1.5, 2.0]

var money := START
var beers := 0 ## Fechadas, esperando na mesa.
var drunk := 0.0 ## Em cervejas: cada gole soma 1/3.
var skins: Array = ["classico"] ## Tacos comprados (o do bar já vem).
var skin := "classico" ## Taco em uso.

func _init() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if data is Dictionary:
			money = int(data.get("money", START))
			beers = int(data.get("beers", 0))
			drunk = float(data.get("drunk", 0.0))
			skins = data.get("skins", skins)
			skin = str(data.get("skin", skin))

func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"money": money, "beers": beers, "drunk": drunk, "skins": skins, "skin": skin}))

# ---------- Apostas ----------

## Maior aposta possível depois de pagar a ficha (múltiplo de 5).
func max_bet() -> int:
	return maxi(0, (money - FEE) / STEP * STEP)

func can_bet() -> bool:
	return max_bet() >= STEP

## Atalho "10% do que você tem", arredondado para o múltiplo de 5 mais perto (mínimo 5).
func ten_percent() -> int:
	return clampi(roundi(money * 0.1 / STEP) * STEP, STEP, max_bet())

func clamp_bet(bet: int) -> int:
	return clampi(bet, STEP, max_bet())

## Quanto você leva se ganhar: sua aposta de volta + o que o bot bancou.
func prize(bet: int, level: int) -> int:
	return bet + roundi(bet * COVER[level])

## Paga ficha + aposta na entrada (se perder, o dinheiro já foi).
func pay_in(bet: int) -> void:
	money -= FEE + bet
	save()

## Multa (trapaça flagrada numa partida valendo): uma fração do que você tem, no mínimo R$ 1.
func fine(fraction: float) -> int:
	if money <= 0:
		return 0 # sem dinheiro não tem o que tirar
	var amount := mini(money, maxi(1, ceili(money * fraction)))
	money -= amount
	save()
	return amount

func win(bet: int, level: int) -> int:
	var amount := prize(bet, level)
	money += amount
	save()
	return amount

# ---------- Loja de tacos ----------

func owns(id: String) -> bool:
	return skins.has(id)

func buy_skin(id: String, price: int) -> bool:
	if owns(id) or money < price:
		return false
	money -= price
	skins.append(id)
	skin = id # comprou, já usa
	save()
	return true

func equip(id: String) -> void:
	if owns(id):
		skin = id
		save()

# ---------- Cerveja ----------

func buy_beer() -> bool:
	if money < BEER:
		return false
	money -= BEER
	beers += 1
	save()
	return true

func sip() -> void:
	drunk = minf(DRUNK_MAX * 1.5, drunk + 1.0 / 3.0)
	save()

## Jogar dá uma "curada": cada tacada tira um pouco da bebedeira.
func sober(amount: float) -> void:
	drunk = maxf(0.0, drunk - amount)
	save()

## 0 = sóbrio, 1 = modo impossível.
func impairment() -> float:
	return clampf(drunk / DRUNK_MAX, 0.0, 1.0)
