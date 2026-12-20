class_name Interactable
extends Node3D

signal interacted(actor: Node)

@export var prompt_text: String = "[E] Interact"
@export var display_name: String = "Object"

var target_node: Node = null


func get_prompt() -> String:
	return prompt_text


func trigger(actor: Node) -> void:
	interacted.emit(actor)
	if target_node != null and target_node.has_method("on_interact"):
		target_node.on_interact(actor)


func on_interact(actor: Node) -> void:
	trigger(actor)
