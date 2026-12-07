extends RefCounted
## Audio mix: bus levels and per-track trims. Pure data so tests can check it.
## Loudness values come from tools/measure_loudness.sh (ffmpeg EBU R128 integrated LUFS).

## 0.1.1: music bus is 9 dB down from 0.1.0 (was 0 dB), jingles 3 dB down. Sound effects unchanged.
const MUSIC_BUS_DB := -9.0
const JINGLE_BUS_DB := -3.0
const SFX_BUS_DB := 0.0

## Every music track is trimmed down to the quietest one, so no track (boss, battle, town) stands out.
const MUSIC_TARGET_LUFS := -14.1
## Jingles are trimmed down to the quietest jingle.
const JINGLE_TARGET_LUFS := -10.8

const LOUDNESS := {
	"battle": -13.5, "boss": -14.1, "dungeon": -13.3, "ending": -11.8, "overworld": -12.0, "town": -11.8,
	"jingle_death": -10.8, "jingle_inn": -10.5, "jingle_item": -9.9, "jingle_levelup": -10.0,
	"jingle_save": -10.3, "jingle_victory": -10.3,
}


static func trim_db(track: String) -> float:
	if not LOUDNESS.has(track):
		return 0.0
	var target := JINGLE_TARGET_LUFS if track.begins_with("jingle_") else MUSIC_TARGET_LUFS
	return minf(0.0, target - float(LOUDNESS[track]))


## Effective loudness at full slider, after trim and bus.
static func played_lufs(track: String) -> float:
	var bus := JINGLE_BUS_DB if track.begins_with("jingle_") else MUSIC_BUS_DB
	return float(LOUDNESS[track]) + trim_db(track) + bus


## Slider 0..10 to dB (10 = 0 dB).
static func slider_db(v: int) -> float:
	return -80.0 if v <= 0 else linear_to_db(float(v) / 10.0)
