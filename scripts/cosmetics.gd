extends RefCounted

const WHITE := 0
const SWIM := 1
var selected := WHITE

# Cosmetic preferences are separate from campaign saves, so old progress remains intact.
func load_choice(path: String) -> bool:
 selected = WHITE
 if not FileAccess.file_exists(path): return false
 var file := FileAccess.open(path, FileAccess.READ)
 if file == null: return false
 var data: Variant = JSON.parse_string(file.get_as_text())
 if not data is Dictionary or not data.has("teacher_skin"): return false
 var value: Variant = data.teacher_skin
 if not value is float or (value != WHITE and value != SWIM): return false
 selected = int(value)
 return true

func save_choice(value: int, path: String) -> bool:
 if value != WHITE and value != SWIM: return false
 var file := FileAccess.open(path, FileAccess.WRITE)
 if file == null: return false
 file.store_string(JSON.stringify({"teacher_skin":value}))
 if file.get_error() != OK: return false
 file.close()
 selected = value
 return true

func apply(visual: Node3D) -> bool:
 var white := visual.get_node_or_null("WhiteOutfit") as Node3D
 var swim := visual.get_node_or_null("SwimOutfit") as Node3D
 if white == null or swim == null: return false
 white.visible = selected == WHITE
 swim.visible = selected == SWIM
 return true
