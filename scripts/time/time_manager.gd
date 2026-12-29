class_name TimeManager
extends Node
## Controla calendário (dias, meses, anos), consumo de dias por ação e virada mensal
## protegida contra duplicação de processamento.

signal date_changed(day: int, month: int, year: int, days_per_month: int)
signal month_completed(completed_month_index: int, completed_label: String)

const MONTH_NAMES: Array[String] = [
	"Jan", "Fev", "Mar", "Abr", "Mai", "Jun",
	"Jul", "Ago", "Set", "Out", "Nov", "Dez",
]

var day: int = 1
var month: int = 1
var year: int = 1
var days_per_month: int = 30
var total_days_elapsed: int = 0
var current_month_index: int = 0
var months_completed: int = 0

var _last_processed_month_index: int = -1
var _is_processing_month: bool = false


func reset(cfg: GameConfig) -> void:
	day = cfg.start_day
	month = cfg.start_month
	year = cfg.start_year
	days_per_month = maxi(1, cfg.days_per_month)
	total_days_elapsed = 0
	current_month_index = 0
	months_completed = 0
	_last_processed_month_index = -1
	_is_processing_month = false
	date_changed.emit(day, month, year, days_per_month)


func get_date_short() -> String:
	var m_name: String = MONTH_NAMES[(month - 1) % MONTH_NAMES.size()]
	return "Dia %02d · %s / Ano %d" % [day, m_name, year]


func get_month_label(m: int = -1, y: int = -1) -> String:
	var use_m: int = month if m == -1 else m
	var use_y: int = year if y == -1 else y
	var m_name: String = MONTH_NAMES[(use_m - 1) % MONTH_NAMES.size()]
	return "%s / Ano %d" % [m_name, use_y]


func consume_days(amount: int) -> void:
	if amount <= 0:
		return
	day += amount
	total_days_elapsed += amount

	while day > days_per_month:
		day -= days_per_month
		_rollover_month_once()

	date_changed.emit(day, month, year, days_per_month)


func advance_month_manual() -> bool:
	if _is_processing_month:
		return false
	if current_month_index <= _last_processed_month_index:
		return false

	var remaining: int = maxi(1, days_per_month - day + 1)
	total_days_elapsed += remaining
	day = 1
	_rollover_month_once()
	date_changed.emit(day, month, year, days_per_month)
	return true


func _rollover_month_once() -> void:
	if _is_processing_month:
		return
	if current_month_index <= _last_processed_month_index:
		return

	_is_processing_month = true
	var completed_idx: int = current_month_index
	var completed_label: String = get_month_label(month, year)

	_last_processed_month_index = completed_idx
	months_completed += 1
	current_month_index += 1

	month += 1
	if month > 12:
		month = 1
		year += 1

	month_completed.emit(completed_idx, completed_label)
	_is_processing_month = false


func to_dict() -> Dictionary:
	return {
		"day": day,
		"month": month,
		"year": year,
		"days_per_month": days_per_month,
		"total_days_elapsed": total_days_elapsed,
		"current_month_index": current_month_index,
		"months_completed": months_completed,
		"last_processed_month_index": _last_processed_month_index,
	}


func from_dict(data: Dictionary) -> void:
	day = int(data.get("day", 1))
	month = int(data.get("month", 1))
	year = int(data.get("year", 1))
	days_per_month = maxi(1, int(data.get("days_per_month", 30)))
	total_days_elapsed = int(data.get("total_days_elapsed", 0))
	current_month_index = int(data.get("current_month_index", 0))
	months_completed = int(data.get("months_completed", 0))
	_last_processed_month_index = int(data.get("last_processed_month_index", -1))
	_is_processing_month = false
	date_changed.emit(day, month, year, days_per_month)
