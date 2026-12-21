class_name Demo
## The demo build (export preset "Windows Demo", feature tag "demo"; HTD_DEMO=1 tries it from source): the full
## game up to the evening of LAST_DAY. Its save carries over to the full game, same folder and format.

const LAST_DAY := 3


static func active() -> bool:
	return OS.has_feature("demo") or OS.get_environment("HTD_DEMO") == "1"


## True once today's report closes the demo.
static func over(day: int) -> bool:
	return active() and day >= LAST_DAY
