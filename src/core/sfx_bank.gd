class_name SfxBank
extends RefCounted
## Efeitos sonoros PROVISÓRIOS gerados por código, como no protótipo do Codex (art_source/bairro):
## latido, sininho do picolé, poste acendendo. Os sons definitivos entram depois, pelo mesmo id
## (EventBus.sfx_requested). Cada efeito é uma lista de notas [hz, duração, atraso, volume, onda].

const MIX_RATE := 22050
const EFFECTS := {
	&"sfx_latido": [[122, 0.15, 0.0, 0.5, &"tri"], [122, 0.15, 0.19, 0.5, &"tri"]],
	&"sfx_sininho_picole": [[830, 0.4, 0.0, 0.4, &"sin"], [660, 0.4, 0.2, 0.4, &"sin"], [830, 0.4, 0.4, 0.4, &"sin"]],
	&"sfx_poste_acende": [[3670, 0.07, 0.0, 0.12, &"sin"], [3670, 0.07, 0.09, 0.12, &"sin"], [3670, 0.07, 0.18, 0.12, &"sin"], [3670, 0.07, 0.27, 0.12, &"sin"]],
	&"sfx_passarinho": [[1310, 0.11, 0.0, 0.3, &"sin"], [1690, 0.11, 0.14, 0.3, &"sin"], [1480, 0.11, 0.28, 0.3, &"sin"], [1820, 0.11, 0.42, 0.3, &"sin"]],
	&"sfx_confirma": [[1200, 0.07, 0.0, 0.3, &"sin"], [1600, 0.14, 0.1, 0.3, &"sin"]],
	&"sfx_galinha": [[520, 0.08, 0.0, 0.4, &"tri"], [620, 0.08, 0.1, 0.4, &"tri"], [520, 0.08, 0.2, 0.4, &"tri"]],
	&"sfx_poca": [[300, 0.12, 0.0, 0.4, &"sin"], [200, 0.14, 0.1, 0.4, &"sin"]],
	&"sfx_manga": [[700, 0.1, 0.0, 0.3, &"sin"], [900, 0.1, 0.1, 0.3, &"sin"]],
	&"sfx_vem_pra_casa": [[440, 0.12, 0.0, 0.4, &"sin"], [550, 0.16, 0.14, 0.4, &"sin"]],
}
## Os efeitos de verdade do Codex (PR #70): o mesmo id troca o som provisório por um arquivo WAV.
const FOLDER := "res://assets/audio/bairro/"
const FILES: Array[StringName] = [&"sfx_latido", &"sfx_galinha", &"sfx_vassoura", &"sfx_tv_canal", &"sfx_poca", &"sfx_chuva",
		&"sfx_panela", &"sfx_armario", &"sfx_gol", &"sfx_bolha", &"sfx_figurinha", &"sfx_missao"]
static var _cache: Dictionary = {}

static func has(sfx_id: StringName) -> bool:
	return sfx_id in FILES or EFFECTS.has(sfx_id)

## O arquivo de som do id (WAV do Codex) ou null se esse efeito ainda é provisório.
static func file(sfx_id: StringName) -> AudioStreamWAV:
	if sfx_id not in FILES:
		return null
	var path := "%s%s.wav" % [FOLDER, sfx_id]
	return load(path) as AudioStreamWAV if ResourceLoader.exists(path) else null

static func stream(sfx_id: StringName) -> AudioStreamWAV:
	var recorded := file(sfx_id)
	if recorded != null:
		return recorded
	if not EFFECTS.has(sfx_id):
		return null
	if not _cache.has(sfx_id):
		_cache[sfx_id] = _build(EFFECTS[sfx_id])
	return _cache[sfx_id]

## Uma cópia que repete sem parar (músicas e chuva): o laço vai do começo ao fim do arquivo.
static func looped(stream_in: AudioStreamWAV) -> AudioStreamWAV:
	var s := stream_in.duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)       # em amostras (vale para WAV comprimido, QOA)
	return s

static func _build(notes: Array) -> AudioStreamWAV:
	var total := 0.0
	for n in notes:
		total = maxf(total, float(n[2]) + float(n[1]))
	var count := int(MIX_RATE * total)
	var mix := PackedFloat32Array()
	mix.resize(count)
	for n in notes:
		var start := int(MIX_RATE * float(n[2]))
		var length := int(MIX_RATE * float(n[1]))
		for i in length:
			if start + i >= count:
				break
			var t := float(i) / MIX_RATE
			var phase := fmod(t * float(n[0]), 1.0)
			var wave := sin(TAU * phase) if n[4] == &"sin" else 4.0 * absf(phase - 0.5) - 1.0
			mix[start + i] += wave * exp(-4.0 * float(i) / length) * float(n[3])
	var data := PackedByteArray()
	for s in mix:
		var v := clampi(int(clampf(s, -1.0, 1.0) * 32767.0), -32768, 32767)
		data.append(v & 255)
		data.append((v >> 8) & 255)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav
