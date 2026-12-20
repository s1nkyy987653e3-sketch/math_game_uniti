extends SceneTree
func _initialize() -> void:
 call_deferred("check")
func check() -> void:
 var res := ResourceLoader.load("res://asset.glb", "PackedScene", ResourceLoader.CACHE_MODE_IGNORE)
 if not res is PackedScene:
  printerr("LOAD FAILED: GLB is not a PackedScene")
  quit(1)
  return
 var scene := (res as PackedScene).instantiate()
 if scene == null:
  printerr("LOAD FAILED: PackedScene.instantiate returned null")
  quit(1)
  return
 root.add_child(scene)
 var meshes := scene.find_children("*", "MeshInstance3D", true, false)
 var skeletons := scene.find_children("*", "Skeleton3D", true, false)
 var bound := 0
 var surfaces := 0
 var materials := 0
 var names: Array[String] = []
 for item in meshes:
  var m := item as MeshInstance3D
  names.append(m.name)
  if m.mesh != null:
   surfaces += m.mesh.get_surface_count()
   for i in range(m.mesh.get_surface_count()):
    if m.mesh.surface_get_material(i) != null: materials += 1
  if m.skin != null and m.get_node_or_null(m.get_skeleton_path()) is Skeleton3D: bound += 1
 var bones := 0
 var extra_bones: Array[String] = []
 for item in skeletons:
  var sk := item as Skeleton3D
  bones += sk.get_bone_count()
  for i in range(sk.get_bone_count()):
   var n := sk.get_bone_name(i)
   if "hair" in n.to_lower() or "skirt" in n.to_lower() or "cloth" in n.to_lower(): extra_bones.append(n)
 print("LOAD meshes=", meshes.size(), " mesh_names=", names, " surfaces=", surfaces, " materials=", materials, " skeletons=", skeletons.size(), " bones=", bones, " bound_meshes=", bound, " named_secondary_bones=", extra_bones)
 scene.free()
 if meshes.is_empty() or skeletons.is_empty() or bound==0 or surfaces==0 or materials==0:
  printerr("LOAD FAILED: missing mesh, material, skeleton or skin binding")
  quit(1)
 else:
  print("LOAD PASS")
  quit(0)
