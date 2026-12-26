extends Node

# Eigener CC0-Platzhalter für das Klopfen des Taktstocks. Kein Musikstück.
var taps := []

func _ready():
	var rng=RandomNumberGenerator.new()
	rng.seed=1978
	for accent in [0.14,0.22]:
		var data=PackedByteArray()
		data.resize(2800)
		var prev=0.0
		for i in 1400:
			var v=rng.randf_range(-1,1)
			prev=prev*.55+v*.45
			data.encode_s16(i*2,int(32767*prev*accent*exp(-i/195.)))
		var wav=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=22050
		wav.data=data
		var tap=AudioStreamPlayer.new()
		tap.stream=wav
		add_child(tap)
		taps.append(tap)

func click(accent):
	if DisplayServer.get_name()!="headless": taps[int(accent)].play()
