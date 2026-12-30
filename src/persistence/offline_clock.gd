class_name OfflineClock
extends RefCounted

const MILLISECONDS_PER_SECOND := 1000


static func compute(
	saved_at_unix: int, now_unix: int, limit_seconds: int, last_trusted_unix: int = 0
) -> OfflineWindow:
	var window := OfflineWindow.new()
	var counted_from := maxi(saved_at_unix, last_trusted_unix)
	var seconds := now_unix - counted_from
	var limit := maxi(limit_seconds, 0)
	window.clock_went_backwards = seconds < 0
	window.was_clamped = seconds > limit
	window.elapsed_ms = clampi(seconds, 0, limit) * MILLISECONDS_PER_SECOND
	return window
