class_name SoundManager
extends Node
## Synthesizes crisp retro PCM sound effects in memory (zero external audio files needed).

const SAMPLE_RATE := 22050
const POOL_SIZE := 8

var streams: Dictionary = {}
var players: Array[AudioStreamPlayer] = []
var next_player_idx: int = 0
var muted: bool = false


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		players.append(p)

	streams["click"] = _gen_tone(520.0, 740.0, 0.06, 0.28, false)
	streams["card_drop"] = _gen_tone(320.0, 620.0, 0.11, 0.35, false)
	streams["sword"] = _gen_tone(240.0, 110.0, 0.09, 0.30, true)
	streams["arrow"] = _gen_tone(780.0, 420.0, 0.08, 0.22, true)
	streams["explosion"] = _gen_tone(140.0, 42.0, 0.34, 0.55, true)
	streams["spell"] = _gen_tone(420.0, 880.0, 0.24, 0.32, false)
	streams["crown"] = _gen_chord([523.25, 659.25, 783.99], 0.35, 0.35)
	streams["victory"] = _gen_chord([523.25, 659.25, 783.99, 1046.5], 0.55, 0.40)
	streams["defeat"] = _gen_tone(280.0, 130.0, 0.45, 0.38, false)
	streams["chest"] = _gen_chord([587.33, 739.99, 880.0, 1174.66], 0.42, 0.38)


func play(sfx_name: String, vol_offset_db: float = 0.0) -> void:
	if muted or DisplayServer.get_name() == "headless":
		return
	var stream: AudioStreamWAV = streams.get(sfx_name)
	if stream == null or players.is_empty():
		return
	var p := players[next_player_idx]
	next_player_idx = (next_player_idx + 1) % players.size()
	p.stream = stream
	p.volume_db = -8.0 + vol_offset_db
	p.play()


func _gen_tone(freq_start: float, freq_end: float, dur: float, amp: float, add_noise: bool) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(maxi(1, count))
		var freq := lerpf(freq_start, freq_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := (1.0 - t) * (1.0 - t)
		var sample := sin(phase)
		if add_noise:
			sample = sample * 0.45 + randf_range(-1.0, 1.0) * 0.55
		var s16 := clampi(int(sample * env * amp * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, s16)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav


func _gen_chord(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(maxi(1, count))
		var env := sin(minf(t * 8.0, 1.0) * PI * 0.5) * (1.0 - t)
		var sum := 0.0
		for f in freqs:
			sum += sin(TAU * float(f) * (float(i) / float(SAMPLE_RATE)))
		sum /= float(maxi(1, freqs.size()))
		var s16 := clampi(int(sum * env * amp * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, s16)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav
