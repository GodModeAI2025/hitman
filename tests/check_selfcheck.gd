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
	for area in ["M1","M2/opera","M2/circus","M3/salon","M3/train"]:
		report = FileAccess.get_file_as_string("res://docs/REPORT_"+area.get_slice("/",0)+".md")
		var moment = "1320." if area=="M1" else "720."
		for n in [1,2,3]:
			var folder = "res://docs/selfcheck/%s/pass%d/"%[area,n]
			var log_text = FileAccess.get_file_as_string(folder+"run.log")
			var fps = ""
			for line in log_text.split("\n"):
				if line.begins_with("FPS min "): fps = line.get_slice(" | ",0)
			if fps.is_empty() or not report.contains("pass%d · "%n+fps) or not log_text.contains("Zauber 0 · Bilder 12"):
				push_error(folder+"Messung oder Spielende fehlt")
				errors += 1
			var files = DirAccess.get_files_at(folder)
			var total := 0
			for file in files:
				if not file.ends_with(".png"): continue
				var img = Image.load_from_file(folder+file)
				if not img or img.get_size()!=Vector2i(1920,1080) or not log_text.contains("BILD "+file.get_basename()+" ·"):
					push_error(folder+file+" ohne Log oder falsche Größe")
					errors += 1
				total += 1
			if total!=12 or not ("moment_a.png" in files and "moment_b.png" in files) or not (log_text.contains("BILD moment_a · "+moment) and log_text.contains("BILD moment_b · "+moment)):
				push_error(folder+"Bildsatz unvollständig")
				errors += 1
	print("M0 bis M3 · 188 Bilder geprüft · Fehler ",errors)
	quit(0 if errors==0 else 1)
