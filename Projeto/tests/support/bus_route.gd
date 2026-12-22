extends RefCounted
## Where a bus's sound goes in the bus layout: the chain of sends from a bus up to Master.


## Whether bus is target or sends to it, directly or through other buses.
static func reaches(bus: StringName, target: StringName) -> bool:
	return target in route(bus)


## The buses a sound on bus goes through, bus first and Master last.
static func route(bus: StringName) -> Array[StringName]:
	var chain: Array[StringName] = []
	var index: int = AudioServer.get_bus_index(bus)
	while index != -1 and bus not in chain:
		chain.append(bus)
		if index == 0:
			break
		bus = AudioServer.get_bus_send(index)
		index = AudioServer.get_bus_index(bus)
	return chain
