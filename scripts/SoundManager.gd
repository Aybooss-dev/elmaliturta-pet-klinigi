extends Node

const MIX_RATE: int = 22050

var muted: bool = false
var music_muted: bool = false
var bgm_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_index: int = 0

var wav_doorbell: AudioStreamWAV
var wav_purr: AudioStreamWAV
var wav_sweep: AudioStreamWAV
var wav_coin: AudioStreamWAV
var wav_unlock: AudioStreamWAV
var wav_heartbeat: AudioStreamWAV
var wav_heal_tick: AudioStreamWAV
var wav_click: AudioStreamWAV
var wav_bgm: AudioStreamWAV

func _ready() -> void:
	# 6 kanallı SFX havuzu
	for i: int in range(6):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.volume_db = -5.0
		add_child(p)
		sfx_players.append(p)

	bgm_player = AudioStreamPlayer.new()
	bgm_player.volume_db = -14.0
	add_child(bgm_player)

	_generate_all_sounds()
	start_bgm()
	var cfg=ConfigFile.new()
	if cfg.load("user://audio.cfg")==OK:
		set_preferences(cfg.get_value("audio","sound_muted",false),cfg.get_value("audio","music_muted",false))

func set_preferences(sound_off:bool,music_off:bool):
	muted=sound_off
	music_muted=music_off
	AudioServer.set_bus_mute(0,false)
	bgm_player.volume_db=-80.0 if music_off else -14.0
	for p in sfx_players:
		if sound_off:p.stop()
	var cfg=ConfigFile.new()
	cfg.set_value("audio","sound_muted",muted)
	cfg.set_value("audio","music_muted",music_muted)
	cfg.save("user://audio.cfg")

func toggle_mute() -> bool:
	set_preferences(not muted,music_muted)
	return muted

func start_bgm() -> void:
	if wav_bgm != null and not bgm_player.playing:
		bgm_player.stream = wav_bgm
		bgm_player.play()

func _play_sfx(stream: AudioStreamWAV, vol_db: float = -5.0, pitch: float = 1.0) -> void:
	if muted or stream == null:
		return
	var p: AudioStreamPlayer = sfx_players[sfx_index]
	sfx_index = (sfx_index + 1) % sfx_players.size()
	p.stream = stream
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()

func play_doorbell() -> void:
	_play_sfx(wav_doorbell, -4.0, 1.0)

func play_purr() -> void:
	_play_sfx(wav_purr, -3.0, randf_range(0.96, 1.05))

func play_sweep() -> void:
	_play_sfx(wav_sweep, -3.0, 1.0)

func play_coin() -> void:
	_play_sfx(wav_coin, -5.0, 1.0)

func play_unlock() -> void:
	_play_sfx(wav_unlock, -4.0, 1.0)

func play_heartbeat(pitch: float = 1.0) -> void:
	_play_sfx(wav_heartbeat, -2.0, pitch)

func play_heal_tick(pitch: float = 1.0) -> void:
	_play_sfx(wav_heal_tick, -6.0, pitch)

func play_click() -> void:
	_play_sfx(wav_click, -10.0, randf_range(0.95, 1.06))

func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var count: int = samples.size()
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	for i: int in range(count):
		var s: float = clampf(samples[i], -1.0, 1.0)
		var val: int = int(round(s * 32760.0))
		if val < 0:
			val += 65536
		bytes[i * 2] = val & 0xFF
		bytes[i * 2 + 1] = (val >> 8) & 0xFF

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = count
	return wav

func _generate_all_sounds() -> void:
	wav_doorbell = _gen_doorbell()
	wav_purr = _gen_purr()
	wav_sweep = _gen_sweep()
	wav_coin = _gen_arpeggio([523.25, 659.25, 783.99, 1046.50], 0.09)
	wav_unlock = _gen_arpeggio([392.00, 493.88, 587.33, 783.99, 987.77], 0.10)
	wav_heartbeat = _gen_heartbeat()
	wav_heal_tick = _gen_arpeggio([659.25, 880.0], 0.06)
	wav_click = _gen_click()
	wav_bgm = _gen_cozy_town_bgm()

# 1. Kapı Çanı (Sıcak Ding-Dong dükkan zili)
func _gen_doorbell() -> AudioStreamWAV:
	var dur: float = 0.95
	var total: int = int(MIX_RATE * dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(total)
	for i: int in range(total):
		var t: float = float(i) / float(MIX_RATE)
		var v: float = 0.0
		# İlk nota: E5 (659.25 Hz)
		var env1: float = exp(-t * 5.2)
		v += (sin(TAU * 659.25 * t) * 0.65 + sin(TAU * 1318.5 * t) * 0.22) * env1
		# İkinci nota: C5 (523.25 Hz) 0.28 sn sonra
		if t >= 0.28:
			var t2: float = t - 0.28
			var env2: float = exp(-t2 * 4.0)
			v += (sin(TAU * 523.25 * t2) * 0.70 + sin(TAU * 1046.5 * t2) * 0.20) * env2
		buf[i] = v * 0.55
	return _make_wav(buf)

# 2. Kedi Mırlaması + Tatlı Miyav
func _gen_purr() -> AudioStreamWAV:
	var dur: float = 1.25
	var total: int = int(MIX_RATE * dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(total)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	var lp: float = 0.0
	var phase: float = 0.0
	for i: int in range(total):
		var t: float = float(i) / float(MIX_RATE)
		# Yumuşak 25 Hz ritmik mırlama titreşimi
		var purr_mod: float = 0.5 + 0.5 * sin(TAU * 25.0 * t)
		var rumble: float = sin(TAU * 52.0 * t) * 0.45 + sin(TAU * 104.0 * t) * 0.25
		var noise: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.90 + noise * 0.10
		var fade: float = sin(PI * clampf(t / dur, 0.0, 1.0))
		var purr_sig: float = (rumble + lp * 0.6) * purr_mod * fade * 0.65

		# Başta küçük sevimli miyav (0.05..0.42 sn)
		var meow_sig: float = 0.0
		if t > 0.05 and t < 0.42:
			var mt: float = (t - 0.05) / 0.37
			var freq: float = 540.0 + sin(PI * mt) * 190.0 - mt * 90.0
			phase += TAU * freq / float(MIX_RATE)
			var m_env: float = sin(PI * mt)
			meow_sig = (sin(phase) * 0.7 + sin(phase * 2.0) * 0.25) * m_env * 0.28

		buf[i] = purr_sig + meow_sig
	return _make_wav(buf)

# 3. Süpürge / Temizlik Sesi (3 fırça darbesi + pırıltı)
func _gen_sweep() -> AudioStreamWAV:
	var dur: float = 0.95
	var total: int = int(MIX_RATE * dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(total)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 101
	var filt: float = 0.0
	for i: int in range(total):
		var t: float = float(i) / float(MIX_RATE)
		var raw: float = rng.randf_range(-1.0, 1.0)
		filt = filt * 0.76 + raw * 0.24
		var brush_env: float = 0.0
		for b: int in range(3):
			var start_t: float = float(b) * 0.24
			if t >= start_t and t < start_t + 0.19:
				var bt: float = (t - start_t) / 0.19
				brush_env = sin(PI * bt)
		var sparkle: float = 0.0
		if t >= 0.68:
			var st: float = t - 0.68
			sparkle = sin(TAU * 1174.66 * st) * exp(-st * 10.0) * 0.35
		buf[i] = filt * brush_env * 0.55 + sparkle
	return _make_wav(buf)

# 4. Arpej (Altın / Kilit Açma / Başarı)
func _gen_arpeggio(notes: Array, step_dur: float) -> AudioStreamWAV:
	var dur: float = float(notes.size()) * step_dur + 0.32
	var total: int = int(MIX_RATE * dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(total)
	for i: int in range(total):
		var t: float = float(i) / float(MIX_RATE)
		var v: float = 0.0
		for n_idx: int in range(notes.size()):
			var nt_start: float = float(n_idx) * step_dur
			if t >= nt_start:
				var nt: float = t - nt_start
				var freq: float = float(notes[n_idx])
				var env: float = exp(-nt * 7.5)
				v += (sin(TAU * freq * nt) * 0.7 + sin(TAU * freq * 2.0 * nt) * 0.2) * env
		buf[i] = v * 0.42
	return _make_wav(buf)

# 5. Stetoskop Kalp Atışı (Lub-Dub)
func _gen_heartbeat() -> AudioStreamWAV:
	var dur: float = 0.42
	var total: int = int(MIX_RATE * dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(total)
	for i: int in range(total):
		var t: float = float(i) / float(MIX_RATE)
		var v: float = 0.0
		if t < 0.14:
			var e1: float = sin(PI * (t / 0.14)) * exp(-t * 10.0)
			v += sin(TAU * 68.0 * t) * e1 * 0.9
		if t >= 0.16 and t < 0.32:
			var t2: float = t - 0.16
			var e2: float = sin(PI * (t2 / 0.16)) * exp(-t2 * 12.0)
			v += sin(TAU * 56.0 * t2) * e2 * 0.75
		buf[i] = v
	return _make_wav(buf)

# 6. Yumuşak Ahşap UI Tıkı
func _gen_click() -> AudioStreamWAV:
	var dur: float = 0.05
	var total: int = int(MIX_RATE * dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(total)
	for i: int in range(total):
		var t: float = float(i) / float(MIX_RATE)
		buf[i] = sin(TAU * 480.0 * t) * exp(-t * 75.0) * 0.5
	return _make_wav(buf)

# 7. Rahatlatıcı Sahil Kasabası Müziği (16 sn kesintisiz akustik/kalimba döngüsü)
func _gen_cozy_town_bgm() -> AudioStreamWAV:
	# Cmaj7 -> Am7 -> Fmaj7 -> G6 sıcak akor yürüyüşü (her biri 8 nota x 0.5 sn = 4 sn, toplam 16 sn)
	var melody_notes: Array[float] = [
		# Cmaj7 (C4, G4, B4, E5, G4, B4, C5, E5)
		261.63, 392.00, 493.88, 659.25, 392.00, 493.88, 523.25, 659.25,
		# Am7 (A3, E4, G4, C5, E4, G4, A4, C5)
		220.00, 329.63, 392.00, 523.25, 329.63, 392.00, 440.00, 523.25,
		# Fmaj7 (F3, C4, E4, A4, C4, E4, F4, A4)
		174.61, 261.63, 329.63, 440.00, 261.63, 329.63, 349.23, 440.00,
		# G6 (G3, D4, E4, B4, D4, G4, A4, B4)
		196.00, 293.66, 329.63, 493.88, 293.66, 392.00, 440.00, 493.88
	]
	var bass_notes: Array[float] = [130.81, 110.00, 174.61, 196.00]
	var step: float = 0.50
	var dur: float = float(melody_notes.size()) * step # 16.0 sn
	var total: int = int(MIX_RATE * dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(total)

	for i: int in range(total):
		var t: float = float(i) / float(MIX_RATE)
		var v: float = 0.0

		# Yumuşak bas pedalı (her 4 saniyede bir değişir)
		var bar_idx: int = clampi(int(t / 4.0), 0, 3)
		var bt: float = t - float(bar_idx) * 4.0
		var bass_freq: float = bass_notes[bar_idx]
		var bass_env: float = sin(PI * clampf(bt / 4.0, 0.0, 1.0))
		v += sin(TAU * bass_freq * t) * bass_env * 0.18

		# Aktif ve bir önceki arpej notasının sıcak tınısı (ring-out)
		var cur_step: int = int(t / step)
		for back: int in range(3):
			var idx: int = cur_step - back
			if idx >= 0 and idx < melody_notes.size():
				var nt: float = t - float(idx) * step
				var f: float = melody_notes[idx]
				var attack: float = clampf(nt / 0.018, 0.0, 1.0)
				var decay: float = exp(-nt * 2.4)
				var tone: float = sin(TAU * f * nt) * 0.75 + sin(TAU * f * 2.0 * nt) * 0.18
				v += tone * attack * decay * 0.26

		buf[i] = clampf(v, -0.95, 0.95)
	return _make_wav(buf, true)
