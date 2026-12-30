class_name SaveManager
extends RefCounted
## Persistência determinística em JSON (user://savegame.json).
## Salva TODO o mapa gerado para garantir que carregar uma partida nunca regenere o mundo.

const DEFAULT_SAVE_PATH: String = "user://savegame.json"
## v2: preço/aluguel derivados de valor base fixo + fatores externos (renda da chunk e prédios especiais).
## v3: guarda o valor efetivamente pago (`purchase_price`) para a revenda com perda de 10% e taxas mensais.
## v4: guarda os pets do jogador (instâncias, seleção, elemento/textura/aura) e mantém saves v1-v3 válidos.
const SAVE_VERSION: int = 4


static func has_save_file(path: String = DEFAULT_SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


static func save_game(
	chunk_manager: ChunkManager,
	economy_manager: EconomyManager,
	time_manager: TimeManager,
	property_manager: PropertyManager,
	inventory_manager: InventoryManager,
	unlock_manager: UnlockManager,
	camera_controller: CameraController,
	map_config: MapConfig,
	path: String = DEFAULT_SAVE_PATH,
	pet_manager: PetManager = null
) -> Dictionary:
	var payload: Dictionary = {
		"save_version": SAVE_VERSION,
		"saved_at_unix": Time.get_unix_time_from_system(),
		"world_seed": chunk_manager.world_seed,
		"map_config": {
			"total_chunks": map_config.total_chunks,
			"chunk_cols": map_config.chunk_cols,
			"chunk_rows": map_config.chunk_rows,
			"tile_size": map_config.tile_size,
		},
		"chunks": chunk_manager.serialize_chunks(),
		"unlocked_chunk_ids": chunk_manager.get_unlocked_chunk_ids(),
		"economy": economy_manager.to_dict(),
		"time": time_manager.to_dict(),
		"properties": property_manager.serialize_properties(),
		"inventory": inventory_manager.serialize_items(),
		"unlocks": unlock_manager.to_dict(),
		"pets": pet_manager.to_dict() if pet_manager != null else {"pets": [], "selected_pet_id": ""},
		"camera": {
			"x": camera_controller.position.x,
			"y": camera_controller.position.y,
			"zoom": camera_controller.get_zoom_level(),
		},
	}

	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {
			"ok": false,
			"error": "Falha ao abrir arquivo de salvamento (%d)." % FileAccess.get_open_error(),
		}

	var json_text: String = JSON.stringify(payload, "\t")
	file.store_string(json_text)
	file.close()
	return {"ok": true, "path": path}


static func load_game(path: String = DEFAULT_SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "Nenhum arquivo de salvamento encontrado."}

	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": "Não foi possível ler o arquivo salvo."}

	var raw_text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "error": "Arquivo de salvamento inválido ou corrompido."}

	var data: Dictionary = parsed
	if not data.has("chunks") or not data.has("economy") or not data.has("time"):
		return {"ok": false, "error": "Dados essenciais ausentes no salvamento."}

	var version: int = int(data.get("save_version", 1))
	if version > SAVE_VERSION:
		return {
			"ok": false,
			"error": "Salvamento da versão %d não é suportado por esta versão do jogo." % version,
		}

	return {"ok": true, "data": data, "version": version}
