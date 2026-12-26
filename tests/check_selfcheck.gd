extends SceneTree

# M0 hat zwei Durchläufe zu vier Bildern. Die Nachweise bleiben lokal.
func _initialize():
	var report := FileAccess.get_file_as_string("res://docs/REPORT_M0.md")
	var errors := 0
	for n in [1,2]:
		var folder := "res://docs/selfcheck/M0/pass%d/" % n
		var log_text := FileAccess.get_file_as_string(folder+"run.log")
		var fps := ""
		for line in log_text.split("\n"):
			if line.begins_with("FPS min "): fps = line.get_slice(" | ",0)
		if fps.is_empty() or not report.contains("pass%d · " % n + fps) or not log_text.contains("BILD moment_a t=158 im Frustum=70 Sicht=true"):
			push_error(folder+"Messung, Moment oder Bericht fehlt")
			errors += 1
		for label in ["01_start","moment_a","03_ende","04_nah"]:
			var filename: String = label if label=="moment_a" else "p%d_" % n + label
			var path := folder + filename + ".png"
			var img := Image.load_from_file(path)
			if not img or img.get_size()!=Vector2i(1920,1080):
				push_error(path+" fehlt oder hat die falsche Größe")
				errors += 1
	print("M0 · 2 Durchläufe, 8 Bilder, 2 Messwerte · Fehler ",errors)
	quit(0 if errors==0 else 1)
