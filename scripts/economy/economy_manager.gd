class_name EconomyManager
extends Node
## Gerencia o saldo financeiro do jogador, compras, bônus e recebimento de aluguéis.

signal money_changed(new_balance: int, delta: int, reason: String)

var balance: int = 24000
var total_rent_earned: int = 0
var total_spent: int = 0
var last_month_rent_income: int = 0


func reset(starting_money: int) -> void:
	balance = starting_money
	total_rent_earned = 0
	total_spent = 0
	last_month_rent_income = 0
	money_changed.emit(balance, 0, "Saldo inicial")


func can_afford(amount: int) -> bool:
	return balance >= amount


func spend(amount: int, reason: String) -> bool:
	if amount < 0 or not can_afford(amount):
		return false
	balance -= amount
	total_spent += amount
	money_changed.emit(balance, -amount, reason)
	return true


func add_money(amount: int, reason: String, count_as_rent: bool = false) -> void:
	if amount <= 0:
		return
	balance += amount
	if count_as_rent:
		total_rent_earned += amount
		last_month_rent_income += amount
	money_changed.emit(balance, amount, reason)


func begin_monthly_cycle() -> void:
	last_month_rent_income = 0


static func format_currency(value: int) -> String:
	var negative: bool = value < 0
	var digits: String = str(absi(value))
	var out: String = ""
	var count: int = 0
	for i in range(digits.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "." + out
		out = digits[i] + out
		count += 1
	return ("-R$ %s" if negative else "R$ %s") % out


func to_dict() -> Dictionary:
	return {
		"balance": balance,
		"total_rent_earned": total_rent_earned,
		"total_spent": total_spent,
		"last_month_rent_income": last_month_rent_income,
	}


func from_dict(data: Dictionary) -> void:
	balance = int(data.get("balance", 24000))
	total_rent_earned = int(data.get("total_rent_earned", 0))
	total_spent = int(data.get("total_spent", 0))
	last_month_rent_income = int(data.get("last_month_rent_income", 0))
	money_changed.emit(balance, 0, "Partida carregada")
