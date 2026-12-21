class_name Tune
extends RefCounted
## Sons simples gerados por código (sem arquivo de áudio): a moda do rádio-relógio e o tom de linha
## do telefone. São provisórios, como no protótipo do Codex; os sons definitivos entram depois.

const MIX_RATE := 22050

## Melodia em loop: `hz` por nota, `note_seconds` cada, onda triangular com decaimento.
static func melody(hz: Array, note_seconds: float, volume: float = 0.35) -> AudioStreamWAV:
	var data := PackedByteArray()
	for f in hz:
		var n := int(MIX_RATE * note_seconds)
		for i in n:
			var t := float(i) / MIX_RATE
			var phase := fmod(t * float(f), 1.0)
			var tri := 4.0 * absf(phase - 0.5) - 1.0
			var env := exp(-3.0 * t / note_seconds)
			_push(data, tri * env * volume)
	return _stream(data)

## Tom contínuo (linha do telefone).
static func tone(hz: float, seconds: float = 0.8, volume: float = 0.25) -> AudioStreamWAV:
	var data := PackedByteArray()
	for i in int(MIX_RATE * seconds):
		_push(data, sin(TAU * hz * float(i) / MIX_RATE) * volume)
	return _stream(data)

static func _push(data: PackedByteArray, sample: float) -> void:
	var v := clampi(int(sample * 32767.0), -32768, 32767)
	data.append(v & 255)
	data.append((v >> 8) & 255)

static func _stream(data: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = data.size() / 2
	return stream
