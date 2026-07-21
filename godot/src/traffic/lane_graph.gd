class_name LaneGraph
extends RefCounted

class LaneNode extends RefCounted:
	var id: StringName
	var position: Vector3
	var edges: Array[StringName] = []

	func _init(node_id: StringName, node_position: Vector3) -> void:
		id = node_id
		position = node_position


var nodes: Dictionary = {}
var spawn_nodes: Array[StringName] = []
var exit_nodes: Array[StringName] = []


func clear() -> void:
	nodes.clear()
	spawn_nodes.clear()
	exit_nodes.clear()


func add_node(id: StringName, position: Vector3, is_spawn := false, is_exit := false) -> void:
	if id.is_empty():
		return
	nodes[id] = LaneNode.new(id, position)
	if is_spawn and not spawn_nodes.has(id):
		spawn_nodes.append(id)
	if is_exit and not exit_nodes.has(id):
		exit_nodes.append(id)


func add_edge(from_id: StringName, to_id: StringName) -> void:
	var from_node := get_node(from_id)
	if from_node and nodes.has(to_id) and not from_node.edges.has(to_id):
		from_node.edges.append(to_id)


func get_node(id: StringName) -> LaneNode:
	return nodes.get(id) as LaneNode


func position_of(id: StringName) -> Vector3:
	var node := get_node(id)
	return node.position if node else Vector3.ZERO


func shortest_path(start_id: StringName, destination_id: StringName) -> PackedStringArray:
	if not nodes.has(start_id) or not nodes.has(destination_id):
		return PackedStringArray()
	var frontier: Array[StringName] = [start_id]
	var previous: Dictionary = {start_id: StringName()}
	var frontier_index := 0
	while frontier_index < frontier.size():
		var current: StringName = frontier[frontier_index]
		frontier_index += 1
		if current == destination_id:
			break
		var current_node := get_node(current)
		if not current_node:
			continue
		for neighbor in current_node.edges:
			if previous.has(neighbor):
				continue
			previous[neighbor] = current
			frontier.append(neighbor)
	if not previous.has(destination_id):
		return PackedStringArray()
	var reverse_path: Array[StringName] = []
	var cursor := destination_id
	while not cursor.is_empty():
		reverse_path.append(cursor)
		cursor = previous[cursor] as StringName
	reverse_path.reverse()
	return PackedStringArray(reverse_path)


func is_valid_path(path: PackedStringArray) -> bool:
	if path.is_empty():
		return false
	for index in range(path.size()):
		var node := get_node(path[index])
		if not node:
			return false
		if index < path.size() - 1 and not node.edges.has(path[index + 1]):
			return false
	return true
