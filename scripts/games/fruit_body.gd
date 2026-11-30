class_name FruitBody
extends RigidBody2D

signal touched(a: FruitBody, b: FruitBody)
var level := 0
var merging := false
var age := 0.0
var overflow_time := 0.0

func _ready() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = FruitArt.RADII[level]
	shape.shape = circle
	add_child(shape)
	var material := PhysicsMaterial.new()
	material.bounce = 0.14
	material.friction = 0.65
	physics_material_override = material
	mass = 0.5 + level * 0.35
	linear_damp = 0.65
	angular_damp = 1.5
	contact_monitor = true
	max_contacts_reported = 8
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	age += delta

func _on_body_entered(other: Node) -> void:
	if other is FruitBody and not merging and not other.merging and level == other.level:
		touched.emit(self, other)

func _draw() -> void:
	FruitArt.paint(self, Vector2.ZERO, FruitArt.RADII[level], level)
