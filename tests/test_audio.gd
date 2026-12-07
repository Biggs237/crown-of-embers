extends RefCounted
const Mix = preload("res://scripts/logic/audio_mix.gd")

func run(t) -> void:
	t.check(Mix.MUSIC_BUS_DB <= -8.0 and Mix.MUSIC_BUS_DB >= -10.0, "music bus 8 to 10 dB down")
	t.check(Mix.JINGLE_BUS_DB < 0.0 and Mix.JINGLE_BUS_DB > Mix.MUSIC_BUS_DB, "jingles a bit under the old level")
	t.eq(Mix.SFX_BUS_DB, 0.0, "sound effects unchanged")
	var music := []
	for f in DirAccess.get_files_at("res://assets/audio/music/"):
		if f.ends_with(".ogg"):
			music.append(f.get_basename())
	t.check(music.size() >= 12, "found music files")
	var loudest := -100.0
	var quietest := 100.0
	for m in music:
		t.check(Mix.LOUDNESS.has(m), "loudness measured for " + m)
		if not Mix.LOUDNESS.has(m):
			continue
		t.check(Mix.trim_db(m) <= 0.0, "trim never boosts " + m)
		if not m.begins_with("jingle_"):
			loudest = maxf(loudest, Mix.played_lufs(m))
			quietest = minf(quietest, Mix.played_lufs(m))
			t.check(Mix.played_lufs(m) <= Mix.played_lufs("town") + 0.05, m + " not louder than the rest")
	t.check(loudest - quietest <= 0.1, "music tracks level-matched (%.2f dB spread)" % (loudest - quietest))
	t.check(Mix.played_lufs("boss") <= Mix.MUSIC_TARGET_LUFS + Mix.MUSIC_BUS_DB + 0.05, "boss not louder")
	t.check(Mix.played_lufs("battle") <= Mix.MUSIC_TARGET_LUFS + Mix.MUSIC_BUS_DB + 0.05, "battle not louder")
	# default music is quieter than 0.1.0 (old: slider 7 on a 0 dB bus, untrimmed)
	for m in ["town", "overworld", "battle", "boss", "dungeon", "ending"]:
		var old := float(Mix.LOUDNESS[m]) + Mix.slider_db(7)
		var now := Mix.played_lufs(m) + Mix.slider_db(7)
		t.check(now <= old - 8.0, "%s at least 8 dB quieter by default (%.1f dB)" % [m, now - old])
	for j in ["jingle_victory", "jingle_levelup", "jingle_item"]:
		var d := Mix.played_lufs(j) - float(Mix.LOUDNESS[j])
		t.check(d < 0.0 and d > -8.0, "%s a bit quieter (%.1f dB)" % [j, d])
	t.eq(Mix.slider_db(10), 0.0, "slider 10 is 0 dB")
	t.eq(Mix.slider_db(0), -80.0, "slider 0 is silent")
