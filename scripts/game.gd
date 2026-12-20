extends Node3D

const Rules = preload("res://scripts/rules.gd")
const Cosmetics = preload("res://scripts/cosmetics.gd")
const TeacherVisual = preload("res://scripts/teacher_visual.gd")
var appearance = Cosmetics.new()
var appearance_path := "user://appearance.json"
var skin_selector: OptionButton
var skin_status: Label
var rules = Rules.new()
var player: CharacterBody3D
var camera: Camera3D
var teacher: Node3D
var student: Node3D
var hud: Label
var hint: Label
var exam_panel: PanelContainer
var question_label: Label
var answer: LineEdit
var menu: Control
var end_panel: PanelContainer
var end_label: Label
var playing := false
var teacher_clock := 0.0
var move_speed := 4.5
var mouse_sensitivity := 0.002
var sound_player: AudioStreamPlayer
var music_level := 0.5
var sound_bank := {}
var ambient_player: AudioStreamPlayer
var school_light: DirectionalLight3D
var footstep_time := 0.0

func _ready() -> void:
 appearance.load_choice(appearance_path)
 _build_world()
 _build_ui()
 _make_sound()
 if "--smoke-test" in OS.get_cmdline_user_args():
  print("GALAKTIKA_SMOKE_OK")
  get_tree().quit(0)
  return
 _show_menu()

func _make_material(color: Color) -> StandardMaterial3D:
 var mat := StandardMaterial3D.new()
 mat.albedo_color = color
 mat.roughness = 0.9
 return mat

func _box(pos: Vector3, size: Vector3, color: Color, collision := false) -> MeshInstance3D:
 var mesh := MeshInstance3D.new()
 var shape := BoxMesh.new()
 shape.size = size
 mesh.mesh = shape
 mesh.material_override = _make_material(color)
 mesh.position = pos
 add_child(mesh)
 if collision:
  var body := StaticBody3D.new()
  var col := CollisionShape3D.new()
  var box := BoxShape3D.new()
  box.size = size
  col.shape = box
  body.position = pos
  body.add_child(col)
  add_child(body)
 return mesh

func _build_world() -> void:
 var env := WorldEnvironment.new()
 var environment := Environment.new()
 environment.background_mode = Environment.BG_COLOR
 environment.background_color = Color("a9bac6")
 environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 environment.ambient_light_color = Color("d6e1eb")
 environment.ambient_light_energy = 0.8
 env.environment = environment
 add_child(env)
 var light := DirectionalLight3D.new()
 school_light = light
 light.rotation_degrees = Vector3(-58, 25, 0)
 light.light_energy = 0.7
 light.shadow_enabled = false
 add_child(light)
 _box(Vector3(4,-0.2,0),Vector3(32,0.4,12),Color("777f80"),true)
 _box(Vector3(4,3.2,0),Vector3(32,0.2,12),Color("dddcd4"))
 _box(Vector3(4,1.6,-6),Vector3(32,3.2,0.2),Color("aeb4aa"),true)
 _box(Vector3(4,1.6,6),Vector3(32,3.2,0.2),Color("c3c0b1"),true)
 _box(Vector3(-12,1.6,0),Vector3(0.2,3.2,12),Color("d1cabb"),true)
 _box(Vector3(20,1.6,0),Vector3(0.2,3.2,12),Color("d1cabb"),true)
 # Distinct classroom, corridor and stairwell zones share an open passage.
 _box(Vector3(-11.85,1.9,-1),Vector3(0.1,1.4,5),Color("244f44"))
 for x in [-8.0,-5.0,-2.0,1.0]:
  for z in [-2.5,1.0,4.0]:
   _box(Vector3(x,0.75,z),Vector3(1.5,0.12,0.8),Color("9b7957"),true)
   _box(Vector3(x,0.36,z),Vector3(0.10,0.72,0.10),Color("4d4d4d"))
 # Colour bands and signs distinguish the open-plan school zones.
 _box(Vector3(8.5,0.015,0),Vector3(9,0.03,11.5),Color("92918a"))
 _box(Vector3(17.0,0.02,0),Vector3(5.6,0.04,11.5),Color("6f777b"))
 for sign in [["КЛАСС",Vector3(-4,2.8,-5.7)],["КОРИДОР",Vector3(9,2.8,-5.7)],["ЛЕСТНИЦА",Vector3(17,2.8,-5.7)]]:
  var label := Label3D.new()
  label.text = sign[0]
  label.font_size = 48
  label.pixel_size = 0.01
  label.position = sign[1]
  add_child(label)
 # The neighbour is seated beside a desk; their help requires a signal.
 student = Node3D.new()
 student.position = Vector3(-1.0,0,1.0)
 var student_body := MeshInstance3D.new()
 var student_mesh := CapsuleMesh.new()
 student_mesh.radius = 0.25
 student_mesh.height = 1.1
 student_body.mesh = student_mesh
 student_body.material_override = _make_material(Color("685a70"))
 student_body.position.y = 0.85
 student.add_child(student_body)
 var student_head := MeshInstance3D.new()
 var student_head_mesh := SphereMesh.new()
 student_head_mesh.radius = 0.2
 student_head_mesh.height = 0.4
 student_head.mesh = student_head_mesh
 student_head.material_override = _make_material(Color("cba789"))
 student_head.position.y = 1.55
 student.add_child(student_head)
 add_child(student)
 for x in [7.0,10.0,13.0,16.0]:
  _box(Vector3(x,1.8,-5.85),Vector3(1.8,1.4,0.08),Color("a5d1dd"))
 for i in range(5):
  _box(Vector3(17+i*0.5,0.1+i*0.12,3.5),Vector3(0.5,0.2+i*0.24,3.0),Color("777d80"),true)
 player = CharacterBody3D.new()
 player.position = Vector3(2,0.1,-4)
 var collider := CollisionShape3D.new()
 var capsule := CapsuleShape3D.new()
 capsule.radius = 0.3
 capsule.height = 1.7
 collider.shape = capsule
 collider.position.y = 0.9
 player.add_child(collider)
 camera = Camera3D.new()
 camera.position.y = 1.6
 player.add_child(camera)
 add_child(player)
 teacher = Node3D.new()
 teacher.add_child(TeacherVisual.make())
 appearance.apply(teacher.get_node("Appearance"))
 add_child(teacher)

func _label(text: String, font_size := 20) -> Label:
 var l := Label.new()
 l.text = text
 l.add_theme_font_size_override("font_size",font_size)
 l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 return l

func _button(text: String, parent: Node, callback: Callable) -> Button:
 var b := Button.new()
 b.text = text
 b.custom_minimum_size = Vector2(220,38)
 b.pressed.connect(callback)
 parent.add_child(b)
 return b

func _build_ui() -> void:
 var layer := CanvasLayer.new()
 add_child(layer)
 hud = _label("",18)
 hud.position = Vector2(16,12)
 hud.size = Vector2(1220,80)
 layer.add_child(hud)
 hint = _label("",19)
 hint.position = Vector2(16,630)
 hint.size = Vector2(1230,80)
 layer.add_child(hint)
 menu = Control.new()
 menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 layer.add_child(menu)
 var shade := ColorRect.new()
 shade.color = Color(0.03,0.06,0.10,0.94)
 shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 menu.add_child(shade)
 var scroll := ScrollContainer.new()
 scroll.position = Vector2(60,30)
 scroll.size = Vector2(1160,660)
 menu.add_child(scroll)
 var column := VBoxContainer.new()
 column.custom_minimum_size = Vector2(1100,0)
 scroll.add_child(column)
 column.add_child(_label("ГАЛАКТИКА: ПРОБНИК",36))
 column.add_child(_label("Вымышленная школа. Пять пробников по алгебре, шесть задач в каждом.",21))
 column.add_child(_label("WASD — движение; мышь — обзор; E — задания; 1 — шпаргалка; 2 — телефон; 3 — сосед рядом; 4 — сигнал; 5 — попроситься выйти. Esc — меню.",18))
 column.add_child(_label("Телефон: только вне класса после разрешения. Сосед: сначала сигнал. Риск выше, когда учитель смотрит на вас. При подозрении 70 — штраф. Прогресс сохраняется между пробниками.",18))
 _button("Новая кампания",column,_new_game)
 _button("Продолжить сохранение",column,_continue_game)
 _button("Вернуться в игру",column,_resume)
 column.add_child(_label("Образ учительницы (только внешний вид)",16))
 skin_selector = OptionButton.new()
 skin_selector.name = "TeacherSkinSelector"
 skin_selector.custom_minimum_size = Vector2(300,38)
 skin_selector.add_item("Белый костюм",Cosmetics.WHITE)
 skin_selector.add_item("Коралловый купальник",Cosmetics.SWIM)
 skin_selector.select(appearance.selected)
 column.add_child(skin_selector)
 skin_status = _label("Выбор сохраняется между запусками.",15)
 column.add_child(skin_status)
 skin_selector.item_selected.connect(_select_skin)
 var volume := HSlider.new()
 volume.min_value = 0
 volume.max_value = 1
 volume.step = 0.05
 volume.value = 0.5
 volume.custom_minimum_size = Vector2(300,30)
 column.add_child(_label("Громкость звуков",16))
 column.add_child(volume)
 volume.value_changed.connect(func(v):
  music_level = v
  if ambient_player != null: ambient_player.volume_db = linear_to_db(maxf(0.001,v)) - 24.0
 )
 column.add_child(_label("Чувствительность мыши",16))
 var sensitivity := HSlider.new()
 sensitivity.min_value = 0.0005
 sensitivity.max_value = 0.006
 sensitivity.step = 0.0005
 sensitivity.value = mouse_sensitivity
 sensitivity.custom_minimum_size = Vector2(300,30)
 sensitivity.value_changed.connect(func(v): mouse_sensitivity = v)
 column.add_child(sensitivity)
 _button("Графика: низкая (без теней)",column,func(): school_light.shadow_enabled = false)
 _button("Графика: тени включены",column,func(): school_light.shadow_enabled = true)
 _button("Разрешение 1280 × 720",column,func(): DisplayServer.window_set_size(Vector2i(1280,720)))
 _button("Разрешение 960 × 540",column,func(): DisplayServer.window_set_size(Vector2i(960,540)))
 _button("Выход",column,func(): get_tree().quit())
 exam_panel = PanelContainer.new()
 exam_panel.position = Vector2(220,120)
 exam_panel.size = Vector2(820,450)
 layer.add_child(exam_panel)
 var exam_box := VBoxContainer.new()
 exam_panel.add_child(exam_box)
 question_label = _label("",24)
 question_label.custom_minimum_size = Vector2(760,130)
 exam_box.add_child(question_label)
 answer = LineEdit.new()
 answer.placeholder_text = "Введите целое число"
 exam_box.add_child(answer)
 answer.text_submitted.connect(func(_t): _answer_question())
 _button("Ответить",exam_box,_answer_question)
 _button("Пропустить",exam_box,func(): _submit(null))
 _button("Закрыть задания",exam_box,_close_exam)
 end_panel = PanelContainer.new()
 end_panel.position = Vector2(200,150)
 end_panel.size = Vector2(880,400)
 layer.add_child(end_panel)
 var end_box := VBoxContainer.new()
 end_panel.add_child(end_box)
 end_label = _label("",25)
 end_label.custom_minimum_size = Vector2(800,200)
 end_box.add_child(end_label)
 _button("Продолжить",end_box,_after_result)
 exam_panel.hide()
 end_panel.hide()

func _select_skin(index: int) -> void:
 var chosen := skin_selector.get_item_id(index)
 if appearance.save_choice(chosen,appearance_path):
  appearance.apply(teacher.get_node("Appearance"))
  skin_status.text = "Образ сохранён. На игровой процесс он не влияет."
 else:
  skin_selector.select(appearance.selected)
  skin_status.text = "Не удалось сохранить образ; предыдущий образ остаётся активным."

func _tone(frequency: float, duration: float, texture: String, looping := false) -> AudioStreamWAV:
 var wave := AudioStreamWAV.new()
 wave.format = AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate = 22050
 var frames := int(22050.0 * duration)
 var data := PackedByteArray()
 data.resize(frames * 2)
 for i in range(frames):
  var t := float(i) / 22050.0
  var envelope := 1.0 if looping else maxf(0.0,1.0-t/duration)
  var sample := sin(TAU * frequency * t)
  if texture == "noise": sample = sin(i*12.9898) * sin(i*78.233)
  if texture == "bell": sample = (sample + 0.4*sin(TAU*frequency*2.01*t)) / 1.4
  data.encode_s16(i*2,int(sample * 6500.0 * envelope))
 wave.data = data
 if looping:
  wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
  wave.loop_begin = 0
  wave.loop_end = frames
 return wave

func _make_sound() -> void:
 sound_player = AudioStreamPlayer.new()
 add_child(sound_player)
 sound_bank = {
  "bell": _tone(660.0,0.8,"bell"),
  "paper": _tone(250.0,0.12,"noise"),
  "phone": _tone(900.0,0.15,"bell"),
  "neighbor": _tone(400.0,0.1,"tone"),
  "signal": _tone(520.0,0.1,"tone"),
  "exit": _tone(300.0,0.15,"tone"),
  "step": _tone(120.0,0.08,"noise")
 }
 ambient_player = AudioStreamPlayer.new()
 ambient_player.stream = _tone(60.0,1.0,"tone",true)
 ambient_player.volume_db = linear_to_db(music_level) - 24.0
 add_child(ambient_player)
 ambient_player.play()

func _beep(kind := "bell") -> void:
 sound_player.stream = sound_bank.get(kind,sound_bank["bell"])
 sound_player.volume_db = linear_to_db(maxf(0.001,music_level))
 sound_player.play()

func _show_menu() -> void:
 menu.show()
 Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _new_game() -> void:
 rules.total_correct = 0
 rules.completed = false
 rules.begin(0)
 _start_exam()

func _continue_game() -> void:
 if not rules.load_progress("user://progress.json"):
  hint.text = "Сохранение не найдено или повреждено."
  return
 if rules.completed:
  end_label.text = rules.ending()
  end_panel.show()
  menu.hide()
  return
 rules.begin(rules.exam)
 _start_exam()

func _start_exam() -> void:
 playing = true
 player.position = Vector3(2,0.1,-4)
 menu.hide()
 end_panel.hide()
 exam_panel.hide()
 Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
 hint.text = "Откройте задания в классе клавишей E."
 _beep("bell")

func _resume() -> void:
 if playing:
  menu.hide()
  Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _zone() -> String:
 if player.position.x < 4: return "class"
 if player.position.x < 14: return "corridor"
 return "stairs"

func _teacher_sees() -> bool:
 if _zone() != "class" or rules.distraction > 0: return false
 var diff := player.global_position - teacher.global_position
 if diff.length() > 8.0: return false
 var facing := -teacher.global_transform.basis.z
 if facing.normalized().dot(diff.normalized()) <= 0.25: return false
 var query := PhysicsRayQueryParameters3D.create(teacher.global_position+Vector3(0,1.7,0),player.global_position+Vector3(0,1.5,0))
 query.exclude = [player.get_rid()]
 return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _physics_process(delta: float) -> void:
 if not playing or menu.visible or end_panel.visible: return
 rules.tick(delta)
 teacher_clock += delta
 teacher.position = Vector3(-6.0 + sin(teacher_clock*0.35)*4.0,0,-4.7)
 teacher.rotation.y = PI + sin(teacher_clock*0.6)*1.2
 var dir := Vector3.ZERO
 if not exam_panel.visible and Input.is_key_pressed(KEY_W): dir.z -= 1
 if not exam_panel.visible and Input.is_key_pressed(KEY_S): dir.z += 1
 if not exam_panel.visible and Input.is_key_pressed(KEY_A): dir.x -= 1
 if not exam_panel.visible and Input.is_key_pressed(KEY_D): dir.x += 1
 dir = (player.basis * dir.normalized())
 player.velocity.x = dir.x * move_speed
 player.velocity.z = dir.z * move_speed
 player.velocity.y = -8.0
 player.move_and_slide()
 footstep_time -= delta
 if dir.length() > 0.1 and footstep_time <= 0.0:
  _beep("step")
  footstep_time = 0.5
 var zone_name: String = {"class":"класс","corridor":"коридор","stairs":"лестница"}[_zone()]
 hud.text = "Пробник %d/5 | Задание %d/6 | Время %d:%02d | Подозрение %d%% | %s | Учитель: %s" % [rules.exam+1,mini(rules.question+1,6),int(rules.time_left)/60,int(rules.time_left)%60,int(rules.suspicion),zone_name,"смотрит" if _teacher_sees() else "не смотрит"]
 if rules.time_left <= 0:
  _finish()

func _unhandled_input(event: InputEvent) -> void:
 if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
  if exam_panel.visible:
   _close_exam()
  elif not end_panel.visible:
   if menu.visible: _resume()
   else: _show_menu()
  get_viewport().set_input_as_handled()
  return
 if not playing or menu.visible or exam_panel.visible or end_panel.visible: return
 if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
  player.rotate_y(-event.relative.x*mouse_sensitivity)
  camera.rotation.x = clampf(camera.rotation.x-event.relative.y*mouse_sensitivity,-1.3,1.3)
 if event is InputEventKey and event.pressed and not event.echo:
  if event.keycode == KEY_E:
   if _zone() == "class": _open_exam()
   else: hint.text = "Задания доступны в классе. Вернитесь за парту."
  var methods := {KEY_1:"paper",KEY_2:"phone",KEY_3:"neighbor",KEY_4:"signal",KEY_5:"exit"}
  if methods.has(event.keycode):
   if event.keycode == KEY_3 and player.global_position.distance_to(student.global_position) > 2.5:
    hint.text = "Для ответа соседа подойдите к нему ближе. Сначала передайте сигнал (4)."
   else:
    hint.text = rules.cheat(methods[event.keycode],_zone(),_teacher_sees())
    _beep(methods[event.keycode])

func _open_exam() -> void:
 if rules.question >= 6: return
 exam_panel.show()
 Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
 _refresh_question()

func _refresh_question() -> void:
 var q: Dictionary = rules.current()
 question_label.text = "Задание %d из 6\n\n%s" % [rules.question+1,q.prompt]
 answer.text = ""
 answer.grab_focus()

func _answer_question() -> void:
 if not answer.text.strip_edges().is_valid_int():
  question_label.text = "Введите целое число.\n\n" + rules.current().prompt
  return
 _submit(int(answer.text.strip_edges()))

func _submit(value: Variant) -> void:
 var done: bool = rules.submit(value)
 _beep()
 if done:
  _finish()
 else:
  _refresh_question()

func _close_exam() -> void:
 exam_panel.hide()
 Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _finish() -> void:
 _beep("bell")
 playing = false
 exam_panel.hide()
 var score: int = rules.score()
 var result: String = rules.finish_exam()
 rules.save_progress("user://progress.json")
 end_label.text = "Результат: %d из 6.\nПопаданий: %d; подсказок: %d.\n%s" % [score,rules.caught,rules.hints_used,result]
 end_panel.show()
 Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _after_result() -> void:
 end_panel.hide()
 if rules.completed:
  _show_menu()
 else:
  rules.begin(rules.exam)
  _start_exam()
