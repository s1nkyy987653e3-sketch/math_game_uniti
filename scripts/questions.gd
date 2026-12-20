extends RefCounted

# Each answer is independently derived from the parameters in tests/test_game.gd.
# Questions are generated from original parameter sets, not an external collection.
const SETS = [
 [["system",2,6],["linear",3,12],["square",3,0],["progression",2,3],["percent",200,15],["value",2,3]],
 [["system",4,20],["linear",5,15],["square",4,0],["progression",5,2],["percent",300,20],["value",3,2]],
 [["system",6,42],["linear",7,28],["square",5,0],["progression",1,4],["percent",400,25],["value",4,1]],
 [["system",8,16],["linear",9,54],["square",6,0],["progression",3,5],["percent",500,10],["value",5,2]],
 [["system",11,77],["linear",12,36],["square",7,0],["progression",4,6],["percent",800,5],["value",6,3]]
]

static func make_question(spec: Array) -> Dictionary:
 var kind: String = spec[0]
 var a: int = spec[1]
 var b: int = spec[2]
 var prompt := ""
 var answer := 0
 var explanation := ""
 match kind:
  "system":
   answer = int(b / a)
   var sum := answer + a
   var difference := answer - a
   prompt = "Решите систему: x + y = %d; x − y = %d. Найдите x." % [sum,difference]
   explanation = "Складываем уравнения: 2x = %d, поэтому x = %d." % [sum+difference,answer]
  "linear":
   prompt = "Решите уравнение %dx = %d. Найдите x." % [a,b]
   answer = int(b / a)
   explanation = "Делим обе части на %d: x = %d." % [a,answer]
  "square":
   prompt = "Найдите положительный корень уравнения x² = %d." % (a*a)
   answer = a
   explanation = "%d² = %d, берём положительный корень." % [a,a*a]
  "progression":
   prompt = "Арифметическая прогрессия: a₁ = %d, разность d = %d. Найдите a₅." % [a,b]
   answer = a + 4*b
   explanation = "a₅ = a₁ + 4d = %d." % answer
  "percent":
   prompt = "Найдите %d%% от числа %d." % [b,a]
   answer = int(a*b/100)
   explanation = "%d · %d / 100 = %d." % [a,b,answer]
  "value":
   prompt = "Вычислите x² + %d при x = %d." % [b,a]
   answer = a*a+b
   explanation = "%d² + %d = %d." % [a,b,answer]
 return {"kind":kind,"a":a,"b":b,"prompt":prompt,"answer":answer,"explanation":explanation}

static func get_exam(index: int) -> Array:
 var result: Array = []
 for spec in SETS[index]:
  result.append(make_question(spec))
 return result
