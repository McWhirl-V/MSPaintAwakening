extends Node
class_name SoundEngine

## 100% Procedural retro audio synthesizer (zero external WAV/OGG dependencies).
## Generates Win98 mouse clicks, brush/spray textures, flood-fill pops,
## classic error chords, expressive character chirps, and Act IV chiptune music.

const MIX_RATE: float = 22050.0

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _voices: Array[Dictionary] = []
var _music_active: bool = false
var _music_timer: float = 0.0
var _music_step: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Pentatonic joyful cosmic melody for Act IV (MIDI notes)
const MELODY_NOTES: Array[int] = [
	72, 76, 79, 84, 79, 76, 74, 79,
	72, 74, 76, 79, 84, 86, 84, 79,
	69, 72, 76, 81, 79, 76, 74, 72,
	74, 76, 79, 84, 88, 86, 84, 79
]
const BASS_NOTES: Array[int] = [
	48, 48, 55, 55, 53, 53, 55, 55,
	45, 45, 52, 52, 50, 50, 55, 55
]

func _ready() -> void:
	_rng.randomize()
	_player = AudioStreamPlayer.new()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = MIX_RATE
	stream.buffer_length = 0.18
	_player.stream = stream
	_player.volume_db = -6.0
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback

func _process(delta: float) -> void:
	if _playback == null:
		return

	if _music_active:
		_music_timer -= delta
		if _music_timer <= 0.0:
			_music_timer += 0.19
			_trigger_music_step()

	var frames_available: int = _playback.get_frames_available()
	if frames_available <= 0:
		return

	var batch_size: int = mini(frames_available, 1024)
	var buffer := PackedVector2Array()
	buffer.resize(batch_size)

	for i in range(batch_size):
		var sample: float = 0.0
		var idx: int = _voices.size() - 1
		while idx >= 0:
			var v: Dictionary = _voices[idx]
			var t: float = v["t"]
			var dur: float = v["dur"]
			if t >= dur:
				_voices.remove_at(idx)
				idx -= 1
				continue

			var progress: float = t / dur
			var freq: float = lerpf(v["f0"], v["f1"], progress)
			var phase: float = v["phase"]
			phase += TAU * freq / MIX_RATE
			if phase > TAU:
				phase -= TAU
			v["phase"] = phase
			v["t"] = t + 1.0 / MIX_RATE

			var env: float = (1.0 - progress) * (1.0 - progress)
			if progress < 0.05:
				env *= progress / 0.05

			var wave_type: String = v["wave"]
			var s: float = 0.0
			match wave_type:
				"sine":
					s = sin(phase)
				"square":
					s = 1.0 if sin(phase) >= 0.0 else -1.0
				"triangle":
					s = (2.0 / PI) * asin(sin(phase))
				"noise":
					s = _rng.randf_range(-1.0, 1.0)
				_:
					s = sin(phase)

			sample += s * env * float(v["vol"])
			idx -= 1

		sample = clampf(sample, -0.85, 0.85)
		buffer[i] = Vector2(sample, sample)

	_playback.push_buffer(buffer)

func _add_voice(f0: float, f1: float, dur: float, vol: float, wave: String = "sine") -> void:
	if _voices.size() > 28:
		_voices.remove_at(0)
	_voices.append({
		"f0": f0,
		"f1": f1,
		"dur": dur,
		"vol": vol,
		"wave": wave,
		"t": 0.0,
		"phase": 0.0
	})

func _midi_to_hz(midi: int) -> float:
	return 440.0 * pow(2.0, (float(midi) - 69.0) / 12.0)

func play_click() -> void:
	_add_voice(1600.0, 420.0, 0.028, 0.22, "noise")
	_add_voice(920.0, 300.0, 0.022, 0.18, "triangle")

func play_stroke_tick(pitch_jitter: float = 0.0) -> void:
	var base: float = 650.0 + pitch_jitter * 180.0
	_add_voice(base, base * 0.85, 0.03, 0.06, "noise")

func play_spray_tick() -> void:
	_add_voice(2400.0, 1800.0, 0.045, 0.055, "noise")

func play_fill_pop() -> void:
	_add_voice(260.0, 740.0, 0.11, 0.24, "sine")
	_add_voice(520.0, 980.0, 0.08, 0.14, "triangle")

func play_undo() -> void:
	_add_voice(620.0, 310.0, 0.12, 0.20, "triangle")

func play_win98_ding() -> void:
	# Iconic nostalgic two-tone bell/error chord
	_add_voice(523.25, 523.25, 0.42, 0.22, "triangle")
	_add_voice(659.25, 659.25, 0.38, 0.18, "sine")
	_add_voice(1046.5, 1040.0, 0.30, 0.10, "sine")

func play_win98_error() -> void:
	_add_voice(195.0, 185.0, 0.32, 0.24, "square")
	_add_voice(260.0, 245.0, 0.28, 0.20, "triangle")

func play_chirp_curious() -> void:
	_add_voice(540.0, 920.0, 0.12, 0.20, "sine")

func play_chirp_startled() -> void:
	_add_voice(420.0, 1180.0, 0.15, 0.22, "triangle")
	_add_voice(840.0, 1320.0, 0.10, 0.12, "sine")

func play_chirp_laugh() -> void:
	_add_voice(700.0, 980.0, 0.09, 0.18, "sine")
	_add_voice(980.0, 1240.0, 0.12, 0.16, "triangle")

func play_snap() -> void:
	_add_voice(1400.0, 180.0, 0.08, 0.28, "noise")
	_add_voice(580.0, 220.0, 0.09, 0.20, "square")

func play_splash() -> void:
	_add_voice(900.0, 220.0, 0.22, 0.20, "noise")
	_add_voice(340.0, 880.0, 0.18, 0.20, "sine")
	_add_voice(510.0, 1120.0, 0.16, 0.15, "triangle")

func play_sparkle(pitch_offset: float = 0.0) -> void:
	var f: float = 1100.0 + pitch_offset * 380.0
	_add_voice(f, f * 1.45, 0.14, 0.14, "sine")

func play_finale_chord() -> void:
	for midi in [60, 64, 67, 72, 76, 79]:
		var hz: float = _midi_to_hz(midi)
		_add_voice(hz, hz, 1.2, 0.11, "triangle")

func set_music_active(active: bool) -> void:
	_music_active = active
	if active:
		_music_step = 0
		_music_timer = 0.0

func _trigger_music_step() -> void:
	var m_idx: int = _music_step % MELODY_NOTES.size()
	var m_hz: float = _midi_to_hz(MELODY_NOTES[m_idx])
	_add_voice(m_hz, m_hz, 0.16, 0.12, "triangle")

	if _music_step % 2 == 0:
		var b_idx: int = (_music_step / 2) % BASS_NOTES.size()
		var b_hz: float = _midi_to_hz(BASS_NOTES[b_idx])
		_add_voice(b_hz, b_hz, 0.30, 0.12, "sine")

	if _music_step % 4 == 0:
		_add_voice(180.0, 65.0, 0.07, 0.14, "sine")
	elif _music_step % 4 == 2:
		_add_voice(2600.0, 1200.0, 0.035, 0.05, "noise")

	_music_step += 1
