extends Node
## Sons synthétisés (voir tools/gen_audio.py) + musique.

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _slides: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var music_on := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["beep", "go", "boost", "bump", "hit", "jump", "land", "pickup", "shield", "throw", "drop", "ice", "win", "ui", "slide", "avalanche"]:
		_streams[n] = load("res://assets/audio/%s.wav" % n)
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	var sl: AudioStreamWAV = _streams.slide
	sl.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sl.loop_begin = 0
	sl.loop_end = int(sl.get_length() * sl.mix_rate)
	for i in 4:
		var p := AudioStreamPlayer.new()
		p.stream = sl
		p.volume_db = -80
		add_child(p)
		_slides.append(p)
	_music = AudioStreamPlayer.new()
	var m: AudioStreamOggVorbis = load("res://assets/audio/reel.ogg")
	m.loop = true
	_music.stream = m
	_music.volume_db = -13
	add_child(_music)

func play(n: String, vol := 0.0) -> void:
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _streams[n]
	p.volume_db = vol - 6.0
	p.pitch_scale = randf_range(0.95, 1.05) if n not in ["beep", "go", "win"] else 1.0
	p.play()

func slide(i: int, v: float, pitch: float) -> void:
	var p := _slides[i]
	if not p.playing:
		p.play()
	p.volume_db = lerpf(p.volume_db, linear_to_db(clampf(v, 0.0, 1.2) * 0.22 + 0.0001), 0.25)
	p.pitch_scale = clampf((0.6 + v * 0.6) * pitch, 0.3, 2.0)

func quiet() -> void:
	for p in _slides:
		p.stop()
		p.volume_db = -80

func music(on: bool) -> void:
	if on and music_on:
		if not _music.playing:
			_music.play()
	else:
		_music.stop()
