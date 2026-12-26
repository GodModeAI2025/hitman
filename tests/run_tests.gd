extends SceneTree

var count := 0
var failures := 0

func _initialize():
	_run.call_deferred()

func check(ok: bool, label: String):
	count += 1
	if not ok:
		failures += 1
		push_error(label)
	else:
		print("OK ", label)

func _run():
	await preload("res://tests/test_toolchain.gd").new().run(self)
	print("TESTS %d/%d bestanden" % [count-failures,count])
	quit(0 if count>0 and failures==0 else 1)
