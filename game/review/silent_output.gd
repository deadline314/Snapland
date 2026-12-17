extends RefCounted
## Opt in before adding Main. The native driver clocks the Master bus, whose
## output is muted after recording effects. No OS audio settings are changed.
static func prepare() -> bool:
	if "--silent-device-review" not in OS.get_cmdline_user_args(): return true
	var index := AudioServer.get_bus_index("Master")
	if index < 0:
		push_error("No Master bus for an isolated sound review")
		return false
	AudioServer.set_bus_mute(index, true)
	var driver := AudioServer.get_driver_name()
	if driver.to_lower() == "dummy" or not AudioServer.is_bus_mute(index):
		push_error("A native driver with muted game output is required")
		return false
	print("Review device ", driver, " at ", roundi(AudioServer.get_mix_rate()), " Hz, output bus muted")
	return true
