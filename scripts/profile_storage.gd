extends RefCounted

# Writes stay in the same directory so a successful rename replaces the
# previous file atomically. A failed write leaves the previous save usable.
static func replace_text(path: String, contents: String) -> Error:
	var temporary := path + ".pending"
	var file := FileAccess.open(temporary,FileAccess.WRITE)
	if file==null:return FileAccess.get_open_error()
	file.store_string(contents)
	file.flush()
	var status := file.get_error()
	file.close()
	if status==OK:
		status=DirAccess.rename_absolute(temporary,path)
	if status!=OK:
		DirAccess.remove_absolute(temporary)
	return status
