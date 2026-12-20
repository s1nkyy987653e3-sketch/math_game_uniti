extends SceneTree

const Q = preload("res://scripts/questions.gd")
const Rules = preload("res://scripts/rules.gd")
var failures := 0

func check(value: bool, message: String) -> void:
 if not value:
  failures += 1
  printerr("FAIL: " + message)

func _initialize() -> void:
 test_questions()
 test_scoring()
 test_mechanics()
 test_progress()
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
