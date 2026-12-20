extends RefCounted

# A stylised original adult character. All clothing is generated geometry; no
# photos, face likeness, external textures, animations or collision shapes.
static func part(parent: Node3D, name: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
 var instance := MeshInstance3D.new()
 instance.name = name
 var mesh := BoxMesh.new()
 mesh.size = size
 instance.mesh = mesh
 var material := StandardMaterial3D.new()
 material.albedo_color = color
 material.roughness = 0.9
 instance.material_override = material
 instance.position = pos
 parent.add_child(instance)
 return instance

static func make() -> Node3D:
 var root := Node3D.new()
 root.name = "Appearance"
 var skin := Color("b98568")
 var hair := Color("332e35")
 # Same neutral, stylised silhouette for both outfits.
 part(root,"Torso",Vector3(0,1.27,0),Vector3(0.48,0.65,0.26),skin)
 part(root,"Head",Vector3(0,1.90,0),Vector3(0.36,0.40,0.31),skin)
 part(root,"Hair",Vector3(0,2.08,0.02),Vector3(0.38,0.13,0.34),hair)
 part(root,"FaceMarker",Vector3(0,1.90,-0.165),Vector3(0.055,0.055,0.04),Color("815d4e"))
 for side in [-1,1]:
  part(root,"Arm",Vector3(side*0.32,1.27,0),Vector3(0.15,0.59,0.16),skin)
  part(root,"Leg",Vector3(side*0.13,0.46,0),Vector3(0.16,0.82,0.18),skin)
 var white := Node3D.new()
 white.name = "WhiteOutfit"
 root.add_child(white)
 var ivory := Color("e5e1dc")
 var trim := Color("bdb5ac")
 part(white,"Jacket",Vector3(0,1.29,-0.006),Vector3(0.50,0.65,0.28),ivory)
 part(white,"Skirt",Vector3(0,0.83,0),Vector3(0.53,0.37,0.30),ivory)
 for side in [-1,1]:
  part(white,"Sleeve",Vector3(side*0.32,1.29,0),Vector3(0.16,0.58,0.17),ivory)
  part(white,"Shoe",Vector3(side*0.13,0.07,-0.05),Vector3(0.18,0.13,0.31),Color("f6f3e9"))
 # Fine lines suggest a woven fabric rather than copying a photograph.
 for i in range(7):
  part(white,"WeaveH",Vector3(0,1.03+i*0.085,-0.148),Vector3(0.49,0.008,0.005),trim)
 for i in range(6):
  part(white,"WeaveV",Vector3(-0.22+i*0.088,1.29,-0.150),Vector3(0.006,0.64,0.005),trim)
 for i in range(3):
  part(white,"Button",Vector3(0,1.14+i*0.14,-0.157),Vector3(0.035,0.035,0.015),Color("d2bf86"))
 var swim := Node3D.new()
 swim.name = "SwimOutfit"
 root.add_child(swim)
 var coral := Color("f05d76")
 var dark := Color("28575c")
 part(swim,"Top",Vector3(0,1.43,-0.01),Vector3(0.49,0.26,0.28),coral)
 part(swim,"Bottom",Vector3(0,0.93,0),Vector3(0.49,0.22,0.28),dark)
 # Flat stylised coloured flower marks and side bows, not a copied texture.
 var petals := [Color("f36a85"), Color("e4c6c6"), Color("e88e72")]
 for i in range(6):
  var x := -0.19 + float(i%3)*0.19
  var y := 0.88 + float(i/3)*0.08
  for offset in [Vector2.ZERO,Vector2(-0.022,0),Vector2(0.022,0),Vector2(0,-0.02),Vector2(0,0.02)]:
   part(swim,"FlowerPetal",Vector3(x+offset.x,y+offset.y,-0.148),Vector3(0.025,0.023,0.012),petals[i%3])
 for side in [-1,1]:
  part(swim,"SideTie",Vector3(side*0.28,0.96,0),Vector3(0.1,0.035,0.10),coral)
  part(swim,"Shoe",Vector3(side*0.13,0.07,-0.05),Vector3(0.18,0.13,0.31),Color("dfd3b9"))
 swim.visible = false
 return root
