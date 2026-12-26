extends Control

const GOLD = Color("e6bc7e")
const PAPER = Color("fff3db")
const PALE = Color("c4b8ad")
const DARK = Color("101017f6")
const FONT = 24
var serif = SystemFont.new()
var font = SystemFont.new()
var hotspots = []
var highlight := -1
var timer := 0.0
var s

func _ready():
	serif.font_names = PackedStringArray(["Bodoni 72","Baskerville","Georgia","Times New Roman"])
	font.font_names = PackedStringArray(["Avenir Next","Segoe UI","Helvetica Neue","Arial"])
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func text_at(x,y,value,size=FONT,tint=PAPER,book=false):
	draw_string(serif if book else font,Vector2(x,y),str(value),HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)

func rule(x,y,w):
	draw_line(Vector2(x,y),Vector2(x+w,y),Color("cba46789"),1.5,true)

func paragraph(x,y,width,value,size=FONT):
	draw_multiline_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,width,size,-1,PALE)

func button(x,y,w,title,key,primary=false):
	var r = Rect2(x,y,w,58)
	var over = r.has_point(get_local_mouse_position()) or highlight==hotspots.size()
	draw_rect(r,GOLD if primary or over else Color("26232be8"))
	if over: draw_rect(r.grow(4),GOLD,false,1.3)
	text_at(x+18,y+37,title,22,DARK if primary or over else PAPER)
	text_at(x+w-37,y+37,"›",26,DARK if primary or over else GOLD)
	hotspots.append([r,key])

func plan(x,y):
	var rooms = [[118,210,310,238,"Saal",1],[149,58,248,145,"Bühne",2],[435,210,117,82,"Büro",3],[0,210,111,102,"Keller",3]]
	if s.tour: rooms = s.V.get_meta("map")
	for a in rooms:
		var r = Rect2(x+a[0],y+a[1],a[2],a[3])
		draw_rect(r,Color("33282a"))
		draw_rect(r,GOLD,false,1.5)
		text_at(r.position.x+14,r.get_center().y+7,a[4]+"  "+str(a[5]),19,PAPER)
	if s.tour:
		text_at(x+202,y+492,"Haupteingang",19,PALE)
		return
	rule(x+150,y+110,245)
	text_at(x+164,y+91,"Fundus",18,GOLD)
	text_at(x+215,y+476,"Hauptportal",19,PALE)
	text_at(x+128,y+533,"1   Gast      2   Personal      3   Wache",18,PALE)

func cycle(i):
	var ids = ["grosse_hand","grosser_vorhang"] if i==7 else (s.db.spells.keys().slice(0,7) if i<4 else s.db.props.keys().slice(0,5))
	var k = ids.find(s.game.loadout[i])
	for j in ids.size():
		k = (k+1)%ids.size()
		if not ids[k] in s.game.loadout:
			s.game.loadout[i] = ids[k]
			break

func choose(key):
	highlight = -1
	if key is int: cycle(key)
	elif key in s.db.venues:
		if not s.dev and not s.game.unlocked(key): return
		if key==s.db.current: s.menu("prep")
		else:
			s.db.activate(key)
			s.game.set_meta("prepare",true)
			get_tree().reload_current_scene()
			return
	elif key=="quit": get_tree().quit()
	elif key=="restart": get_tree().reload_current_scene()
	elif key=="go":
		if s.db.selection_valid(s.game.loadout): s.begin()
	else: s.menu(key)
	queue_redraw()

func _input(e):
	if s.running or not s.screen: return
	if e is InputEventMouseButton and e.pressed and e.button_index==1:
		for b in hotspots:
			if b[0].has_point(get_local_mouse_position()):
				get_viewport().set_input_as_handled()
				choose(b[1])
				return
	if e is InputEventMouseMotion:
		highlight = -1
		queue_redraw()
	if e is InputEventKey and e.pressed and not hotspots.is_empty():
		if e.keycode in [KEY_DOWN,KEY_UP,KEY_TAB]:
			highlight = posmod(highlight+(-1 if e.keycode==KEY_UP else 1),hotspots.size())
			queue_redraw()
		elif e.keycode in [KEY_ENTER,KEY_SPACE]:
			get_viewport().set_input_as_handled()
			choose(hotspots[maxi(0,highlight)][1])

func _process(dt):
	timer -= dt
	if s.running and timer<=0:
		timer = 0.05
		queue_redraw()

func _draw():
	hotspots.clear()
	if not s.screen:
		hud()
		return
	if s.screen=="main":
		for i in 160:
			draw_rect(Rect2(i*9,0,9,1080),Color(0.034,0.026,0.06,0.97*(1-smoothstep(38,160,i))))
		rule(125,206,184)
		draw_polyline(PackedVector2Array([Vector2(325,194),Vector2(336,206),Vector2(325,218),Vector2(314,206),Vector2(325,194)]),GOLD,2,true)
		rule(341,206,184)
		text_at(127,272,"K A L T B R U N N      /      1 9 7 8",22,GOLD)
		text_at(115,426,"Kunststück",132,PAPER,true)
		text_at(132,493,"A K T   I     /     D I E   A U F T R I T T E",20,GOLD)
		var j=0
		for id in s.db.venues:
			var title = ["I      Der Eröffnungstrick","II     Die Probe","III    Das Zelt"][j]
			var y = 543+j*84
			if s.dev or s.game.unlocked(id):
				button(130,y,437,title,id,id==s.db.current)
				if s.game.completed.has(id): text_at(597,y+38,s.game.completed[id].rank,21,GOLD)
			else: text_at(149,y+36,title+"    /    gesperrt",21,PALE)
			j+=1
		button(130,835,315,"Spiel beenden","quit")
		if not s.dev and not s.game.unlocked("circus"): text_at(131,948,"Der nächste Auftrag öffnet sich nach dem Abschluss.",19,PALE)
		return
	draw_rect(Rect2(0,0,1920,1080),Color(0.02,0.012,0.03,0.61))
	var wide = s.screen in ["prep","case","map","pause"]
	draw_rect(Rect2(96,66,1728 if wide else 1056,950),DARK)
	rule(152,153,1612 if wide else 936)
	text_at(152,127,"K U N S T S T Ü C K       /       I       •       "+s.V.get_meta("venue",s.V.resource_name).to_upper(),18,GOLD)
	var heading = {"prep":s.mission.resource_name,"pause":"Pause","map":"Grundriss","case":"Kofferfach","score":"Die Abrechnung","story":"Nach der Vorstellung","letter":"Ein Brief von Reim","fail":"Auftrag gescheitert"}
	text_at(148,247,heading[s.screen],64,PAPER,true)
	match s.screen:
		"prep","case":
			if s.screen=="prep":
				paragraph(154,298,846,s.mission.get_meta("brief"),20)
			else:
				paragraph(154,321,820,"Am Koffer können Sie Ihre Requisiten wechseln. Die große Nummer lässt sich nur einmal spielen.")
			button(154,870,380,"Auftrag beginnen" if s.screen=="prep" else "Koffer schließen","go",true)
			if s.screen=="prep": button(555,870,290,"Zurück","main")
			for i in 8:
				var id = s.game.loadout[i]
				var item = s.db.spells.get(id,s.db.props.get(id))
				if s.screen=="case" and (i<4 or i==7): continue
				var x = 153 if i<4 else 550
				var y = 566+72*(i%4)
				button(x,y,380,("G" if i==7 else str(i+1))+"     "+item[0]+("   ·   "+str(item[1]) if id in s.db.spells else ""),i)
				if hotspots.back()[0].has_point(get_local_mouse_position()) and id in s.db.spells: text_at(154,982,item[6],19,GOLD)
			text_at(154,536,"Taschenspielerei und Schein     /     Artist     /     Zum Wechseln anklicken",20,GOLD)
			plan(1100,230)
			text_at(1115,907,"WASD   Laufen     ·     Maus ziehen   Drehen",21,PAPER)
			text_at(1115,948,"E   Benutzen     ·     Esc   Alle Tasten",21,PALE)
		"pause","map":
			plan(180,269)
			for i in 11:
				if s.tour and i>=9:
					text_at(891,286+53*i,s.V.get_meta("help")[i-9],21,GOLD)
					continue
				text_at(891,286+53*i,["W A S D     Laufen     /     Umschalt   Gehen","Strg oder rechte Maus     Schleichen","Linke Maus ziehen     Drehen     /     Q und R   Lehnen","E     Benutzen, öffnen und schließen","F     Verkleiden, einsteigen oder verschieben","X     Ablegen     /     B     Blick durch Wände","1 bis 4     Zauber     /     G     Große Nummer","5 bis 7     Requisiten     /     Rad und Klick   Wählen und nutzen","M     Grundriss     /     Esc     Pause","Auftritt     Minute 18 bis 22","Kessel trägt ein goldenes Jackett und eine rote Nelke."][i],21,GOLD if i>=9 else PAPER)
			button(154,880,340,"Weiter","go",true)
			button(524,880,340,"Zum Hauptmenü","restart")
			button(894,880,340,"Beenden","quit")
		"fail":
			text_at(156,374,s.outcome,34)
			button(154,875,440,"Neu beginnen","restart",true)
		"score":
			var result = s.run.evaluate(s.seconds)
			for i in 8:
				text_at(158,334+i*51,s.db.score.categories[i],24,PALE)
				text_at(950,334+i*51,result[0][i],26)
			rule(154,730,932)
			text_at(155,808,result[2]+"    /    "+str(result[1]),42,GOLD,true)
			button(154,884,420,"Herausforderungen","story",true)
			if s.outcome: text_at(596,924,s.outcome,18)
		"story":
			for i in 4:
				var task = s.mission.get_meta("challenges")[i]
				text_at(156,337+i*60,("✓     " if task in s.run.tasks() else "–     ")+task,23,GOLD if task in s.run.tasks() else PALE)
			text_at(156,593,"Freigeschaltet    /    Auftrag wiederholen",22)
			paragraph(156,673,860,s.mission.get_meta("ledger") if s.game.found else "Sie haben das Fundstück nicht gefunden.")
			button(154,875,420,"Brief öffnen","letter",true)
		"letter":
			paragraph(156,354,858,s.mission.get_meta("letter"),29)
			button(154,875,420,"Zum Hauptmenü","restart",true)

func prompt(k):
	if s.hidden: return "E     Aussteigen"
	if k in ["suit","staff"] and s.game.costume==(1 if k=="staff" else 3): return "E     Frack wieder anlegen"
	if k in s.hall.moving:
		return "E     Tür "+("schließen" if s.hall.opened[k] else "öffnen")
	if s.game.carrying:
		return "X     Ablegen" if k=="drop" else ("E     Aus dem Fenster werfen" if k=="window" else "E     Verstecken")
	if k in s.hall.lid:
		if s.hall.opened[k]: return "E     Deckel schließen        F     Verstecken"
		return "E     Kiste öffnen"+("        F     Unter die Falltür schieben" if k=="crate" and s.run.progress[3]==1 else "")
	if k=="body": return "E     Tragen        F     Jackett nehmen"
	return "E     "+s.V.get_meta("labels").get(k,{"guard":"Uniform nehmen","subdue":"Wache überwältigen","finish":s.target_name+" töten"}.get(k,""))

func hud():
	if s.magic.dark==s.area: draw_rect(Rect2(0,0,1920,1080),Color.BLACK)
	if s.seconds>=s.moment_time and s.seconds<s.moment_time+1 and (s.tour or s.area==1): return
	var t = int(s.seconds)
	draw_rect(Rect2(42,35,497,99),Color("0c0b11d8"))
	text_at(64,75,"%02d:%02d" % [t/60,t%60],27,GOLD)
	text_at(169,75,s.V.get_meta("rooms")[s.area]+"   ·   "+s.C.get_meta("titles")[s.alarm.level],22)
	text_at(64,112,s.db.disguises[s.game.costume]+"    /    Atem "+str(int(s.magic.breath))+"    /    Blick "+str(s.game.charges),19,PALE)
	draw_rect(Rect2(42,132,4.97*s.magic.breath,3),GOLD)
	var task = s.target_name+" finden" if not s.run.victim else "Ort verlassen"
	if s.tour and not s.run.victim and s.hall.opera:
		task += "   /   "+("Orchester spielt" if s.hall.audible(s.seconds) else "Pause")
	if s.tour and not s.run.victim and absf(s.seconds-s.moment_time)<3: task = "Zum Einsatz" if s.hall.opera else "Zwischen die Wagen"
	if s.season and not s.run.victim: task = "Ihr Auftritt    /    bis 22:00"
	if s.alarm.remaining>0: task = "Untersuchung    "+str(ceili(s.alarm.remaining))+" s"
	if not s.game.allowed(s.area,s.booked): task += "    /    Kein Zutritt"
	draw_rect(Rect2(1388,36,490,62),Color("0c0b11dc"))
	text_at(1410,76,task,22,GOLD)
	var hint = s.message if s.seconds<s.message_until else ""
	if hint:
		draw_rect(Rect2(220,851,1480,58),DARK)
		draw_string(font,Vector2(249,888),hint,HORIZONTAL_ALIGNMENT_CENTER,1420,21,PAPER)
	if s.current or s.left>0:
		var h = prompt(s.current) if s.left<=0 else "Noch %.1f s" % s.left
		draw_rect(Rect2(527,925,866,56),DARK)
		draw_string(font,Vector2(536,962),h,HORIZONTAL_ALIGNMENT_CENTER,848,23,GOLD)
	draw_rect(Rect2(42,997,1836,51),Color("0c0b11dc"))
	var x = 66
	for i in 8:
		var item = s.game.loadout[i]
		var label = s.db.spells.get(item,s.db.props.get(item))[0]
		text_at(x,1030,("G" if i==7 else str(i+1))+"   "+label,19,GOLD if i==s.peek+4 else PAPER)
		x += 198
	text_at(1720,1030,"Esc   Hilfe",19,PALE)
	if s.game.look>0:
		text_at(64,175,"Stufe "+str(s.V.get_meta("access")[s.area])+"    /    %.1f s" % s.game.look,23,GOLD)
		var cam = s.player.camera
		for n in s.actors:
			var p = n.position+Vector3.UP
			if n.down or cam.is_position_behind(p) or p.distance_to(s.player.position)>20: continue
			var at = cam.unproject_position(p)
			var col = [Color.GRAY,Color.GOLD,Color.ORANGE,Color.RED][s.sense.state(n.suspicion)]
			draw_circle(at,7,col)
			for angle in [-50,0,50]:
				var end = p-n.basis.z.rotated(Vector3.UP,deg_to_rad(angle))*1.5
				if not cam.is_position_behind(end): draw_line(at,cam.unproject_position(end),col,2)
		for p in s.magic.marks:
			if not cam.is_position_behind(p): draw_circle(cam.unproject_position(p),11,Color.AQUA,false,2)
		for mark in s.magic.traces:
			if not cam.is_position_behind(mark.at): draw_circle(cam.unproject_position(mark.at),9,GOLD,false,2)
