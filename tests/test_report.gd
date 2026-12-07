extends RefCounted
var passed := 0
var failed := 0
var failures: Array = []
var suite := ""

func begin(name: String) -> void:
	suite = name

func check(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		failures.append("%s: %s" % [suite, what])

func eq(a, b, what: String) -> void:
	check(a == b, "%s (got %s, expected %s)" % [what, str(a), str(b)])

func total() -> int:
	return passed + failed
