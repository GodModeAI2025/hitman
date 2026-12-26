extends Node
var progress := []
var victim := ""
var method := ""
var escaped := ""
var witnesses := 0
var on_stage := false
var kill_time := 0.0
var discovery := 0.0
var impact := 0.0
var end_reason := ""
var silent := false
var suspicion_time := 0.0
var unlocked := false
var answer := -1

func reset():
	progress.resize(Database.opportunities.size())
	progress.fill(0)
	victim = ""
	method = ""
	escaped = ""
	witnesses = 0
	on_stage = false
	kill_time = 0
	discovery = 0
	impact = 0
	end_reason = ""
	silent = false
	unlocked = false
	answer = -1
	suspicion_time = 0

func step(i, n):
	if n==-1 or progress[i]==n-1:
		progress[i] = n
		print("WEG ",Database.opportunities[i]," ",n)

func opportunities(s, station, reached):
	if Database.current!="opening":
		for i in progress.size():
			var end = Database.V.get_meta("deadlines")[i]
			if progress[i] in [-1,3]: continue
			if s>=end+Database.TOUR.get_meta("window") or (s>=end and progress[i]<2): step(i,-1)
			elif s>=end and progress[i]==2 and station=="route"+str(i) and reached: step(i,3)
		return
	for i in 4:
		if progress[i] in [-1,3]: continue
		if s>=Database.V.get_meta("deadlines")[i] and (i!=3 or progress[i]<2):
			step(i,-1)
		elif progress[i]==2 and reached and (station==["cash","visitor","box","stage"][i]) and (i!=2 or s>=1080):
			step(i,3)

func kill(seconds, how, count):
	if victim: return
	victim = "floor"
	kill_time = seconds
	on_stage = seconds>=Database.V.get_meta("show_start") and seconds<Database.V.get_meta("applause")+int(Database.current!="opening")
	method = how
	witnesses = count
	EventBus.target_died.emit(how)
	print("ZIEL %.2f s · %s · Zeugen %d · Zauber %d" % [seconds,how,count,Magic.casts])

func can_exit(id):
	if not victim: return false
	match id:
		"portal": return true
		"yard": return Database.V.get_meta("levels")[GameState.costume]>=2 and Alarm.level<2
		"hatch": return Database.current!="salon" and unlocked and Alarm.level==0
	return false

func tasks():
	var done = []
	for i in 4:
		if [on_stage,Magic.casts==0,silent,not GameState.knockout][i]: done.append(Database.missions[Database.current].get_meta("challenges")[i])
	return done

func evaluate(s):
	var sc = Database.score
	var pay = sc.points.duplicate()
	pay[0] *= int(not victim.is_empty())
	pay[1] = maxi(0,pay[1]-witnesses*sc.penalties[0])
	pay[2] = maxi(0,pay[2]-Magic.traces.size()*sc.penalties[1])
	pay[3] -= maxi(Alarm.peak,int(escaped=="portal"))*sc.penalties[2]
	pay[4] *= 1 if method=="Unfall" else (-1 if method=="Magie" else 0)
	pay[6] *= int(s<sc.quick)
	pay[7] *= int(on_stage)
	var total = 0
	for v in pay: total += v
	for i in sc.levels.size():
		if total>=sc.levels[i]:
			return [pay,total,sc.names[maxi(i,3) if method=="Magie" else i]]
