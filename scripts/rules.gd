extends RefCounted

const Questions = preload("res://scripts/questions.gd")
var exam := 0
var question := 0
var answers: Array = []
var suspicion := 0.0
var caught := 0
var time_left := 360.0
var permission := false
var signal_ready := false
var distraction := 0.0
var hints_used := 0
var total_correct := 0
var completed := false

func begin(index: int) -> void:
 exam = index
 question = 0
 answers = []
 suspicion = 0.0
 caught = 0
 time_left = 360.0
 permission = false
 signal_ready = false
 distraction = 0.0
 hints_used = 0

func current() -> Dictionary:
 return Questions.get_exam(exam)[question]

func tick(delta: float) -> void:
 time_left = maxf(0.0, time_left - delta)
 distraction = maxf(0.0, distraction - delta)
 suspicion = maxf(0.0, suspicion - delta * 0.35)

func cheat(method: String, zone: String, visible: bool) -> String:
 var allowed := false
 var risk := 0.0
 match method:
  "paper":
   allowed = zone == "class"
   risk = 17.0
  "phone":
   allowed = zone != "class" and permission
   risk = 12.0
  "neighbor":
   allowed = zone == "class" and signal_ready
   risk = 22.0
  "signal":
   allowed = zone == "class"
   risk = 12.0
  "exit":
   allowed = zone == "class"
   risk = 6.0
  _:
   return "Неизвестное действие."
 if not allowed:
  return "Сейчас нельзя: телефон — с разрешения вне класса, сосед — после сигнала."
 if method == "exit":
  permission = true
  distraction = 15.0
 elif method == "signal":
  signal_ready = true
 else:
  hints_used += 1
  if method == "neighbor":
   signal_ready = false
 suspicion = minf(100.0, suspicion + risk * (2.0 if visible and distraction <= 0.0 else 1.0))
 if suspicion >= 70.0:
  caught += 1
  suspicion = 25.0
  time_left = maxf(0.0, time_left - 45.0)
  if not answers.is_empty():
   answers[answers.size()-1] = null
  return "Учитель заметил! Минус 45 секунд и предыдущий ответ аннулирован."
 match method:
  "signal": return "Сигнал передан. Теперь можно подсмотреть ответ соседа."
  "exit": return "Учитель разрешил выйти и отвлечён на 15 секунд."
  _: return "Подсказка: ответ — %d. %s" % [current().answer,current().explanation]

func submit(value: Variant) -> bool:
 if question >= 6:
  return false
 answers.append(value)
 question += 1
 return question == 6

func score() -> int:
 var count := 0
 var qs := Questions.get_exam(exam)
 for i in range(answers.size()):
  if answers[i] != null and int(answers[i]) == qs[i].answer:
   count += 1
 return count

func finish_exam() -> String:
 var n := score()
 total_correct += n
 if exam == 4:
  completed = true
  return ending()
 exam += 1
 return "Пробник завершён: %d из 6. Следующий этап: %d." % [n,exam+1]

func ending() -> String:
 if total_correct >= 25: return "Отличный результат: вы уверенно освоили алгебру!"
 if total_correct >= 15: return "Зачёт: есть знания, над остальным ещё можно поработать."
 return "Понадобится подготовка: ошибки — повод вернуться к темам."

func save_progress(path: String) -> bool:
 var f := FileAccess.open(path, FileAccess.WRITE)
 if f == null: return false
 f.store_string(JSON.stringify({"exam":exam,"total_correct":total_correct,"completed":completed}))
 return true

func load_progress(path: String) -> bool:
 if not FileAccess.file_exists(path): return false
 var f := FileAccess.open(path, FileAccess.READ)
 if f == null: return false
 var data: Variant = JSON.parse_string(f.get_as_text())
 if not data is Dictionary: return false
 if not data.has("exam") or not data.has("total_correct") or not data.has("completed"): return false
 if not data.exam is float or not data.total_correct is float or not data.completed is bool: return false
 if data.exam < 0 or data.exam > 4 or data.total_correct < 0 or data.total_correct > 30: return false
 exam = int(data.exam)
 total_correct = int(data.total_correct)
 completed = data.completed
 return true
