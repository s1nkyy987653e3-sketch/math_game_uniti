extends SceneTree

const NAMES = ["base_body_anim","hair_long01","clothing_jacket","clothing_skirt","clothing_bra","clothing_panties","clothing_shoes"]
var failed := false
var reference_bones: Array = []

func _initialize() -> void:
 call_deferred("run_checks")

func run_checks() -> void:
 print("CCPROBE Godot: ", Engine.get_version_info().string)
 print("CCPROBE SpringBoneSimulator3D exists: ", ClassDB.class_exists("SpringBoneSimulator3D"))
 for name in NAMES:
  var resource: Resource = load("res://assets/" + name + ".glb")
  if not resource is PackedScene:
   printerr("CCPROBE ERROR ", name, " did not load as PackedScene")
   failed = true
   continue
  var scene := (resource as PackedScene).instantiate()
  root.add_child(scene)
  var skeletons := scene.find_children("*", "Skeleton3D", true, false)
  var meshes := scene.find_children("*", "MeshInstance3D", true, false)
  var animations := scene.find_children("*", "AnimationPlayer", true, false)
  var materials: Array[String] = []
  var bound := 0
  var surfaces := 0
  for child in meshes:
   var mesh := child as MeshInstance3D
   if mesh.mesh != null:
    surfaces += mesh.mesh.get_surface_count()
    for i in range(mesh.mesh.get_surface_count()):
     var material := mesh.mesh.surface_get_material(i)
     if material != null: materials.append(material.resource_name)
   if mesh.skin != null and mesh.get_node_or_null(mesh.get_skeleton_path()) is Skeleton3D:
    bound += 1
  var bones: Array = []
  var hair_bones: Array[String] = []
  for child in skeletons:
   var sk := child as Skeleton3D
   for i in range(sk.get_bone_count()):
    var b := sk.get_bone_name(i)
    bones.append([b, sk.get_bone_parent(i)])
    if "hair" in b.to_lower() or "skirt" in b.to_lower() or "cloth" in b.to_lower(): hair_bones.append(b)
  var clips: Array[String] = []
  for child in animations:
   for clip in (child as AnimationPlayer).get_animation_list(): clips.append(clip)
  print("CCPROBE ", name, " meshes=", meshes.size(), " surfaces=", surfaces, " materials=", materials, " skeletons=", skeletons.size(), " bones=", bones.size(), " bound_meshes=", bound, " secondary_bones=", hair_bones, " animations=", clips)
  if meshes.is_empty() or skeletons.is_empty() or bound == 0 or surfaces == 0 or materials.is_empty():
   printerr("CCPROBE ERROR ", name, " missing mesh/material/skin/skeleton binding")
   failed = true
  if name == "base_body_anim":
   reference_bones = bones
   if clips.is_empty():
    printerr("CCPROBE ERROR body animations missing")
    failed = true
  elif bones != reference_bones:
   printerr("CCPROBE ERROR ", name, " bone names or parents differ from body")
   failed = true
  scene.free()
 if failed:
  quit(1)
 else:
  print("CCPROBE PASS resource and bone-structure checks; fit/animation appearance are not visually verified")
  quit(0)
