extends SceneTree

const Q = preload("res://scripts/questions.gd")
const Rules = preload("res://scripts/rules.gd")
const Cosmetics = preload("res://scripts/cosmetics.gd")
const TeacherVisual = preload("res://scripts/teacher_visual.gd")
var failures := 0

func check(value: bool, message: String) -> void:
 if not value:
  failures += 1
  printerr("FAIL: " + message)

func _initialize() -> void:
 call_deferred("_run_tests")

func _run_tests() -> void:
 test_questions()
 test_scoring()
 test_mechanics()
 test_progress()
 test_appearance()
 test_appearance_menu()
 if failures == 0:
  print("ALL TESTS PASSED")
  quit(0)
 else:
  printerr("TEST FAILURES: %d" % failures)
  quit(1)

func test_questions() -> void:
 var independently_calculated = [
  [3,4,3,14,30,7], [5,3,4,13,60,11], [7,4,5,17,100,17],
  [2,6,6,23,50,27], [7,3,7,28,40,39]
 ]
 var seen := {}
 for exam in range(5):
  var questions: Array = Q.get_exam(exam)
  check(questions.size() == 6,"six tasks %d" % exam)
  for i in range(questions.size()):
   var q: Dictionary = questions[i]
   var expected: int = independently_calculated[exam][i]
   check(q.answer == expected,"independent key %d:%d" % [exam,i])
   if q.kind == "system":
    var y: int = q.a
    check(expected + y == int(q.b / q.a) + q.a and expected - y == int(q.b / q.a) - q.a,"system substitution")
   check(q.explanation.contains(str(expected)),"explanation %d:%d" % [exam,i])
   check(not seen.has(q.prompt),"unique problem %d:%d" % [exam,i])
   seen[q.prompt] = true
 check(seen.size() == 30,"thirty unique tasks")

func test_scoring() -> void:
 var r = Rules.new()
 r.begin(0)
 for i in range(6):
  var done: bool = r.submit(Q.get_exam(0)[i].answer if i < 4 else -1)
  check(done == (i == 5),"submission boundary")
 check(r.score() == 4,"score four of six")
 check(not r.submit(5),"no seventh answer")

func test_mechanics() -> void:
 var r = Rules.new()
 r.begin(0)
 check(r.cheat("paper","corridor",false).begins_with("Сейчас нельзя"),"paper restricted")
 check(r.cheat("phone","corridor",false).begins_with("Сейчас нельзя"),"phone needs permission")
 check(r.cheat("neighbor","class",false).begins_with("Сейчас нельзя"),"neighbor needs signal")
 check(r.cheat("paper","class",false).contains("ответ — 3"),"paper hint")
 check(r.cheat("signal","class",false).begins_with("Сигнал"),"signal")
 check(r.cheat("neighbor","class",false).contains("ответ — 3"),"neighbor hint")
 check(not r.signal_ready,"signal consumed")
 check(r.cheat("exit","class",false).begins_with("Учитель разрешил"),"exit")
 check(r.permission and r.distraction > 0.0,"permission and distraction")
 check(r.cheat("phone","corridor",false).contains("ответ — 3"),"phone hint")
 check(r.hints_used == 3,"hint count")
 r.begin(0)
 r.submit(3)
 r.suspicion = 60
 var before: float = r.time_left
 check(r.cheat("paper","class",true).begins_with("Учитель заметил"),"caught")
 check(r.caught == 1 and r.time_left == before-45 and r.answers[0] == null,"caught penalty")
 r.begin(0)
 r.cheat("paper","class",true)
 check(r.suspicion == 34,"visible doubles risk")
 r.tick(10)
 check(r.suspicion < 34 and r.time_left == 350,"timer and suspicion decay")
 for exam in range(5):
  r.begin(exam)
  for i in range(6):
   var expected: String = "ответ — %d" % Q.get_exam(exam)[i].answer
   r.suspicion = 0
   check(r.cheat("paper","class",false).contains(expected),"paper key")
   r.cheat("signal","class",false)
   check(r.cheat("neighbor","class",false).contains(expected),"neighbor key")
   r.cheat("exit","class",false)
   check(r.cheat("phone","corridor",false).contains(expected),"phone key")
   r.submit(null)

func test_progress() -> void:
 var r = Rules.new()
 r.begin(0)
 for i in range(6): r.submit(Q.get_exam(0)[i].answer)
 r.finish_exam()
 check(r.exam == 1 and r.total_correct == 6,"next stage")
 var path := "user://test_progress.json"
 check(r.save_progress(path),"save")
 var other = Rules.new()
 check(other.load_progress(path),"load")
 check(other.exam == 1 and other.total_correct == 6 and not other.completed,"saved values")
 for e in range(1,5):
  other.begin(e)
  for i in range(6): other.submit(Q.get_exam(e)[i].answer)
  other.finish_exam()
 check(other.completed and other.total_correct == 30,"campaign completion")
 check(other.ending().begins_with("Отличный"),"good ending")
 other.total_correct = 18
 check(other.ending().begins_with("Зачёт"),"middle ending")
 other.total_correct = 2
 check(other.ending().begins_with("Понадобится"),"low ending")
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

# The same sequence is executed for both cosmetic choices; game rules never
# receive the appearance object. Compare outcomes, including penalties.
func scenario(skin: int) -> Dictionary:
 var settings = Cosmetics.new()
 settings.selected = skin
 var visual: Node3D = TeacherVisual.make()
 check(settings.apply(visual),"apply appearance in scenario")
 var r = Rules.new()
 r.begin(0)
 var outputs: Array = []
 outputs.append(r.cheat("signal","class",true))
 outputs.append(r.cheat("neighbor","class",false))
 outputs.append(r.cheat("exit","class",false))
 outputs.append(r.cheat("phone","corridor",false))
 outputs.append(r.cheat("paper","class",true))
 r.submit(3)
 r.suspicion = 65
 outputs.append(r.cheat("paper","class",true))
 r.tick(10)
 var result := {"outputs":outputs,"score":r.score(),"answers":r.answers.duplicate(),"suspicion":r.suspicion,"caught":r.caught,"time":r.time_left,"permission":r.permission,"hints":r.hints_used}
 visual.free()
 return result

func test_appearance() -> void:
 var path := "user://test_appearance.json"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 var c = Cosmetics.new()
 check(not c.load_choice(path) and c.selected == Cosmetics.WHITE,"missing appearance defaults to white")
 var model: Node3D = TeacherVisual.make()
 check(c.apply(model),"apply white")
 check(model.find_children("*","CollisionObject3D",true,false).is_empty(),"cosmetic model has no collision objects")
 check(model.get_node("WhiteOutfit").visible and not model.get_node("SwimOutfit").visible,"white visual only")
 check(c.save_choice(Cosmetics.SWIM,path),"save swim")
 check(c.apply(model),"apply swim")
 check(not model.get_node("WhiteOutfit").visible and model.get_node("SwimOutfit").visible,"swim visual only")
 var reloaded = Cosmetics.new()
 check(reloaded.load_choice(path) and reloaded.selected == Cosmetics.SWIM,"reload swim after restart")
 check(not reloaded.save_choice(77,path),"reject invalid selection")
 var after_invalid = Cosmetics.new()
 check(after_invalid.load_choice(path) and after_invalid.selected == Cosmetics.SWIM,"invalid selection preserves file")
 check(reloaded.save_choice(Cosmetics.WHITE,path),"save white")
 var again = Cosmetics.new()
 check(again.load_choice(path) and again.selected == Cosmetics.WHITE,"reload white after restart")
 var corrupt := FileAccess.open(path,FileAccess.WRITE)
 corrupt.store_string('{"teacher_skin": 123}')
 corrupt.close()
 check(not again.load_choice(path) and again.selected == Cosmetics.WHITE,"invalid saved value falls back")
 var malformed := FileAccess.open(path,FileAccess.WRITE)
 malformed.store_string("not json")
 malformed.close()
 check(not again.load_choice(path) and again.selected == Cosmetics.WHITE,"malformed save falls back")
 check(not again.save_choice(Cosmetics.SWIM,"user://no-such-directory/appearance.json"),"failed write reported")
 check(again.selected == Cosmetics.WHITE,"failed write preserves selection")
 check(scenario(Cosmetics.WHITE) == scenario(Cosmetics.SWIM),"appearance does not affect mechanics")
 model.free()
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func test_appearance_menu() -> void:
 var path := "user://test_appearance_ui.json"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 var scene := load("res://main.tscn") as PackedScene
 var game = scene.instantiate()
 game.appearance_path = path
 root.add_child(game)
 check(game.skin_selector.selected == Cosmetics.WHITE,"menu defaults to white")
 var original_teacher_transform: Transform3D = game.teacher.transform
 game.skin_selector.select(Cosmetics.SWIM)
 game.skin_selector.item_selected.emit(Cosmetics.SWIM)
 check(game.appearance.selected == Cosmetics.SWIM,"menu selects swim")
 check(game.teacher.get_node("Appearance/SwimOutfit").visible,"menu applies swim")
 check(game.teacher.transform == original_teacher_transform,"skin selection does not move teacher")
 var saved = Cosmetics.new()
 check(saved.load_choice(path) and saved.selected == Cosmetics.SWIM,"menu saves selection")
 game.free()
 var restarted = scene.instantiate()
 restarted.appearance_path = path
 root.add_child(restarted)
 check(restarted.skin_selector.selected == Cosmetics.SWIM,"menu reloads on restart")
 check(restarted.teacher.get_node("Appearance/SwimOutfit").visible,"model reloads on restart")
 restarted.appearance_path = "user://no-such-directory/appearance.json"
 restarted.skin_selector.select(Cosmetics.WHITE)
 restarted.skin_selector.item_selected.emit(Cosmetics.WHITE)
 check(restarted.skin_selector.selected == Cosmetics.SWIM and restarted.appearance.selected == Cosmetics.SWIM,"menu rolls back failed save")
 restarted.free()
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
