extends RefCounted
## Save recovery is per table. Never replace a damaged file on focus loss or exit.
const Rail = preload("res://src/railway.gd")
const TABLES = 3
var notice := ""
var recovering := false
var read_only := false

func _read(path:String) -> Dictionary:
	var file=FileAccess.open(path,FileAccess.READ)
	if not file: return {}
	var json=JSON.new()
	if json.parse(file.get_as_text())!=OK or not json.data is Dictionary: return {}
	if not json.data.get("layouts") is Array: return {}
	return json.data

func _table(data:Dictionary,index:int) -> Dictionary:
	if data.is_empty() or index>=data.layouts.size(): return {}
	var sheet=data.layouts[index]
	var model=Rail.new()
	if not sheet is Dictionary or not model.restore(sheet): return {}
	var raw_version=data.get("version",1)
	var version=int(raw_version) if raw_version is int or raw_version is float else 0
	if index<2 and version in [1,2]:
		# Only untouched early examples should expand to the current grid.
		var example=Rail.new()
		example.preset(index,version)
		if model.origin==example.origin and model.forward==example.forward and model.tiles==example.tiles and model.stops==example.stops:
			model.preset(index)
	return model.encode()

func _preserve(path:String) -> bool:
	var digest=FileAccess.get_sha256(path)
	if digest.is_empty(): return false
	var date=Time.get_date_string_from_system().replace("-","")
	var copy=path+".dañado-"+date+"-"+digest.left(12)
	if not FileAccess.file_exists(copy) and DirAccess.copy_absolute(path,copy)!=OK:
		return false
	return FileAccess.get_sha256(copy)==digest

func read_game(path:String) -> Dictionary:
	notice=""
	recovering=false
	read_only=false
	var exists=FileAccess.file_exists(path)
	var has_backup=FileAccess.file_exists(path+".bak")
	if not exists and not has_backup: return {}
	var data=_read(path) if exists else {}
	var sheets=[]
	var missing=[]
	for i in TABLES:
		sheets.append(_table(data,i))
		if sheets[i].is_empty(): missing.append(i)
	if not missing.is_empty() or data.layouts.size()!=TABLES:
		recovering=true
		if exists and not _preserve(path): read_only=true
		var backup=_read(path+".bak") if has_backup else {}
		var reset=PackedStringArray()
		var restored=PackedStringArray()
		for i in missing:
			sheets[i]=_table(backup,i)
			if not sheets[i].is_empty():
				restored.append(str(i+1))
			else:
				var example=Rail.new()
				example.preset(i)
				sheets[i]=example.encode()
				reset.append(str(i+1))
		if data.is_empty(): data=backup
		if has_backup and not reset.is_empty() and not _preserve(path+".bak"): read_only=true
		if exists: notice="Se protegió el archivo dañado. "
		if not restored.is_empty(): notice+="Se recuperó de la copia "+("la mesa " if restored.size()==1 else "el contenido de las mesas ")+", ".join(restored)+". "
		if not reset.is_empty(): notice+="Modelo inicial en "+("la mesa " if reset.size()==1 else "las mesas ")+", ".join(reset)+"."
		if read_only: notice="No se pudo proteger el archivo. El guardado está desactivado."
	data["layouts"]=sheets
	return data

func write_game(path:String,data:Dictionary,edited:bool) -> Error:
	if read_only: return ERR_FILE_NO_PERMISSION
	if recovering and not edited: return ERR_SKIP
	var temp=path+".new"
	var file=FileAccess.open(temp,FileAccess.WRITE)
	if not file: return FileAccess.get_open_error()
	var bytes=JSON.stringify(data).to_utf8_buffer()
	var written=file.store_buffer(bytes)
	file.flush()
	var ok=written and file.get_error()==OK and file.get_length()==bytes.size()
	file.close()
	if not ok:
		DirAccess.remove_absolute(temp)
		return ERR_FILE_CANT_WRITE
	# In recovery the primary is already archived. Keep the last good .bak.
	var rotate=not recovering and FileAccess.file_exists(path)
	if rotate and DirAccess.rename_absolute(path,path+".bak")!=OK:
		DirAccess.remove_absolute(temp)
		return ERR_FILE_CANT_WRITE
	var result=DirAccess.rename_absolute(temp,path)
	if result!=OK:
		if rotate and not FileAccess.file_exists(path):
			DirAccess.copy_absolute(path+".bak",path)
		DirAccess.remove_absolute(temp)
		return result
	recovering=false
	notice=""
	return OK
