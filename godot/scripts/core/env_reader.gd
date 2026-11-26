extends RefCounted
## Lee el archivo .env de la raíz del proyecto (ruta relativa al juego, sin rutas fijas).
## Solo para mostrar en pantalla los datos de acceso al OpenPLC Runtime del laboratorio.
## Los valores NUNCA se escriben en logs, checkpoints ni archivos.

const Catalog := preload("res://scripts/core/mission_catalog.gd")


static func env_path() -> String:
	var p := Catalog.project_root().path_join(".env").simplify_path()
	return p.replace("/", "\\") if OS.get_name() == "Windows" else p


static func read_env() -> Dictionary:
	## {} si no existe. Soporta comentarios (#), líneas vacías, comillas simples/dobles
	## y comentarios al final de línea en valores sin comillas.
	var path := env_path()
	if not FileAccess.file_exists(path):
		return {}
	return parse_env_text(FileAccess.get_file_as_string(path))


static func parse_env_text(text: String) -> Dictionary:
	var out := {}
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("#") or not line.contains("="):
			continue
		if line.begins_with("export "):
			line = line.trim_prefix("export ").strip_edges()
		var key := line.get_slice("=", 0).strip_edges()
		var value := line.substr(line.find("=") + 1).strip_edges()
		if value.length() >= 2 and (value[0] == "\"" or value[0] == "'"):
			var q := value[0]
			var end := value.find(q, 1)
			value = value.substr(1, end - 1) if end > 0 else value.substr(1)
		else:
			var cut := value.find(" #")
			if cut >= 0:
				value = value.substr(0, cut).strip_edges()
		if key != "":
			out[key] = value
	return out
