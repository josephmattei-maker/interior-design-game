# Turns the example MP3s into WAV files that assets/audio/make_audio.py can read, using Godot's own
# decoder. Run: godot --headless --path . --script tools/decode_mp3.gd
extends SceneTree

const FROM := "res://docs/references/audio"
const TO := "res://docs/references/audio/wav"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(TO)
	for file in DirAccess.get_files_at(FROM):
		if file.ends_with(".mp3"):
			_decode(file)
	quit()


func _decode(file: String) -> void:
	var source := AudioStreamMP3.load_from_file(FROM.path_join(file))
	var rate := int(AudioServer.get_mix_rate())
	var playback := source.instantiate_playback()
	playback.start(0.0)
	var want := int(source.get_length() * rate)
	var bytes := PackedByteArray()
	while bytes.size() / 4 < want:
		var frames := playback.mix_audio(1.0, mini(4096, want - bytes.size() / 4))
		if frames.is_empty():
			break
		var at := bytes.size()
		bytes.resize(at + frames.size() * 4)
		for i in frames.size():
			bytes.encode_s16(at + i * 4, int(clampf(frames[i].x, -1.0, 1.0) * 32767.0))
			bytes.encode_s16(at + i * 4 + 2, int(clampf(frames[i].y, -1.0, 1.0) * 32767.0))
	var out := AudioStreamWAV.new()
	out.format = AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate = rate
	out.stereo = true
	out.data = bytes
	out.save_to_wav(TO.path_join(file.get_basename() + ".wav"))
	print(file)
