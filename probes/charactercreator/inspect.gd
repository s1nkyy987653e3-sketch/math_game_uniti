extends SceneTree

const FILES = [
 "base_body_anim", "hair_long01", "clothing_jacket", "clothing_skirt",
 "clothing_bra", "clothing_panties", "clothing_shoes"
]
var failed := false

func _initialize() -> void:
 call_deferred("inspect_all")

func inspect_all() -> void:
 print("PROBE Godot version: ", Engine.get_version_info().string)
 print("PROBE SpringBoneSimulator3D available: ", ClassDB.class_exists("SpringBoneSimulator3D"))
 print("PROBE KHR_mesh_quantization supported: ", GLTFDocument.get_supported_gltf_extensions().has("KHR_mesh_quantization"))
 for name in FILES:
  var document := GLTFDocument.new()
  var state := GLTFState.new()
  var error := document.append_from_file("res://assets/" + name + ".glb", state)
  print("PROBE ", name, " append_from_file code=", error, " ", error_string(error))
  if error != OK:
   failed = true
   continue
  var scene := document.generate_scene(state)
  if scene == null:
   print("PROBE ", name, " generate_scene returned null")
   failed = true
   continue
  root.add_child(scene)
  describe(scene, name)
  scene.free()
 if failed:
  printerr("PROBE FAIL: at least one required file could not be loaded; no character is integrated.")
  quit(1)
 else:
  print("PROBE PASS: all files loaded. Visual and clothing-fit checks remain necessary.")
  quit(0)

func describe(node: Node, file_name: String) -> void:
 if node is Skeleton3D:
  var skeleton := node as Skeleton3D
  var spring_bones: Array[String] = []
  for i in range(skeleton.get_bone_count()):
   var bone := skeleton.get_bone_name(i).to_lower()
   if "hair" in bone or "cloth" in bone or "skirt" in bone:
    spring_bones.append(bone)
  print("PROBE ", file_name, " skeleton=", node.name, " bones=", skeleton.get_bone_count(), " possible_secondary_bones=", spring_bones)
 if node is MeshInstance3D:
  var instance := node as MeshInstance3D
  var materials: Array[String] = []
  if instance.mesh != null:
   for surface in range(instance.mesh.get_surface_count()):
    var material := instance.mesh.surface_get_material(surface)
    materials.append(material.resource_name if material != null else "none")
  var target := instance.get_node_or_null(instance.get_skeleton_path())
  print("PROBE ", file_name, " mesh=", node.name, " materials=", materials, " skin_present=", instance.skin != null, " skeleton_resolves=", target is Skeleton3D)
 if node is AnimationPlayer:
  print("PROBE ", file_name, " animations=", (node as AnimationPlayer).get_animation_list())
 for child in node.get_children():
  describe(child, file_name)
