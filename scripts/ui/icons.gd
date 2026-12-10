class_name Icons
## Single place that loads UI art (GPT packs extracted to assets/ui): cached, tolerant of missing files.

static var _cache := {}


static func tex(path: String) -> Texture2D:
	if path == "":
		return null
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]
