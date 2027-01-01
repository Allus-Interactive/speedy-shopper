extends CharacterBody3D

class_name Player

# Movement
const WALK_SPEED: float = 5.0
const CROUCH_SPEED: float = 2.0
const JUMP_VELOCITY: float = 4.5

# Crouching
var is_crouching: bool = false
var standing_neck_height: float = 1.8
var crouching_neck_height: float = 1.0
var crouch_lerp_speed: float = 10.0

# Vehicle variables
# where the player stands after getting out of the van
const VEHICLE_EXIT_OFFSET: Vector3 = Vector3(3, 0, 3)
var vehicle: Vehicle = null

var is_carrying_crate: bool = false
var delivery_crate: DeliveryCrate = null

var is_on_stool: bool = false
var is_carrying_stool: bool = false
var footstool: Footstool = null

var standing_point: Vector3 = Vector3.ZERO

var ray_cast_target_position = Vector3(0, 0, -2)

var is_speaking_to_npc: bool = false

# Product Inspect variables
var held_product: ProductObject = null
var held_product_original_parent: Node = null
var held_product_original_transform: Transform3D
var current_barcode: Dictionary
@export var controller_look_sensitivity: float = 3.0
@export var inspect_rotation_speed: float = 2.0
@export var default_inspect_distance: float = 0.3
@export var inspect_distance: float = 0.3
@export var inspect_min_distance: float = 0.1
@export var inspect_max_distance: float = 0.5
@export var inspect_zoom_speed: float = 0.02
@export var cursor_speed: float = 600.0
@onready var hold_point: Marker3D = $Neck/FirstPersonCamera/HoldPoint
@onready var crate_hold_point: Marker3D = $Neck/FirstPersonCamera/CrateHoldPoint

# Camera
@onready var neck: Node3D = $Neck
@onready var camera: Camera3D = $Neck/FirstPersonCamera
@onready var third_person_camera: Camera3D = $Neck/ThirdPersonCamera
@onready var ray_cast_3d: RayCast3D = $Neck/FirstPersonCamera/RayCast3D

# UI
@onready var crosshair: ColorRect = $CanvasLayer/Control/Crosshair
@onready var input_prompt: InputPrompt = $InputPrompt

# Tutorial UI
@onready var tutorial_panel: Panel = $TutorialPanel
@onready var tutorial_label: Label = $TutorialPanel/TutorialLabel

# Earnings UI
@onready var ui_panel: Panel = $UiPanel
@onready var earnings_label: Label = $UiPanel/EarningsLabel

# Scanner
@onready var scanner_ui: ScannerUI = $ScannerUI

# 3D Model
@onready var model: Node3D = $Model

# Collision Shape
@onready var collision_shape_3d: CollisionShape3D = $CollisionShape3D

# SFX
@onready var sfx_player: SfxPlayer = $SFXPlayer
@onready var barcode_beep: AudioStream = preload("res://assets/sfx/barcode_beep.mp3")
@onready var wrong_barcode_beep: AudioStream = preload("res://assets/sfx/wrong_barcode_beep.mp3")

# Fade To Black
@onready var fade: ColorRect = $FadeToBlack/Fade

# Autosave Spinner
@onready var auto_save_icon: CanvasLayer = $AutoSaveIcon

# BarcodeScanning UI
@onready var inspection_ui: InspectionUI = $InspectionUI

func _ready() -> void:
	# Initialize earnings label
	earnings_label.text = "Today's Earnings: £" + "%0.2f" % GameManager.daily_earnings
	
	# Hide Autosave spinner
	auto_save_icon.visible = false
	
	# Set flag for in vehicle to false
	GameManager.is_in_vehicle = false
	
	GameManager.tutorial_panel = tutorial_panel
	GameManager.tutorial_label = tutorial_label
	
	if TutorialManager.tutorial_enabled:
		ui_panel.visible = false
	else:
		tutorial_panel.visible = false
	
	# Generate next orders if no available orders or orders to be delivered
	if JobManager.available_orders.size() == 0 and JobManager.picked_orders.size() == 0:
		JobManager.generate_order()

func _unhandled_input(event: InputEvent) -> void:
	# Capture mouse input when not inspecting a product
	if not GameManager.is_inspecting_product:
		if event is InputEventMouseButton:
			# Confine Mouse to screen
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		elif event.is_action_pressed("ui_cancel"):
			# Make the mouse visible again
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	# Listen to mouse motion if not inspecting product
	if not GameManager.is_inspecting_product:
		handle_player_look_input(event)
	
	if GameManager.is_inspecting_product:
		if event is InputEventMouseMotion:
			inspection_ui.cursor.position = event.position
		if event.is_action_pressed("cursor_interact"):
			if current_barcode:
				scan_barcode(current_barcode)

func handle_player_look_input(event: InputEvent) -> void:
	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseMotion:
			neck.rotate_y(-event.relative.x * 0.01)
			model.rotate_y(-event.relative.x * 0.01)
			camera.rotate_x(-event.relative.y * 0.01)
			# clamp rotation
			camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-45), deg_to_rad(45))
			
			third_person_camera.rotate_x(-event.relative.y * 0.01)
			# clamp rotation
			third_person_camera.rotation.x = clamp(third_person_camera.rotation.x, deg_to_rad(-45), deg_to_rad(45))

func handle_controller_look(delta: float) -> void:
	var look_x := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var look_y := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)

	# Deadzone
	if abs(look_x) < 0.15:
		look_x = 0.0

	if abs(look_y) < 0.15:
		look_y = 0.0

	neck.rotate_y(-look_x * controller_look_sensitivity * delta)
	model.rotate_y(-look_x * controller_look_sensitivity * delta)

	camera.rotate_x(-look_y * controller_look_sensitivity * delta)
	camera.rotation.x = clamp(
		camera.rotation.x,
		deg_to_rad(-45),
		deg_to_rad(45)
	)

	third_person_camera.rotate_x(-look_y * controller_look_sensitivity * delta)
	third_person_camera.rotation.x = clamp(
		third_person_camera.rotation.x,
		deg_to_rad(-45),
		deg_to_rad(45)
	)

func handle_product_inspection_input(delta: float) -> void:
	if held_product == null:
		return
	
	var yaw: float = 0.0
	var pitch: float = 0.0
	var roll: float = 0.0
	
	if Input.is_action_pressed("product_rotate_left"):
		yaw += 1.0
	if Input.is_action_pressed("product_rotate_right"):
		yaw -= 1.0
	if Input.is_action_pressed("product_rotate_up"):
		pitch += 1.0
	if Input.is_action_pressed("product_rotate_down"):
		pitch -= 1.0
	if Input.is_action_pressed("product_roll_left"):
		roll += 1.0
	if Input.is_action_pressed("product_roll_right"):
		roll -= 1.0
	
	held_product.rotate_y(yaw * inspect_rotation_speed * delta)
	held_product.rotate_x(pitch * inspect_rotation_speed * delta)
	held_product.rotate_z(roll * inspect_rotation_speed * delta)

func handle_cursor_movement(delta: float) -> void:
	if held_product == null:
		return
	
	var input = Input.get_vector(
		"cursor_left", 
		"cursor_right", 
		"cursor_up", 
		"cursor_down"
	)
	
	inspection_ui.cursor.position += input * cursor_speed * delta
	var viewport_size := get_viewport().get_visible_rect().size

	inspection_ui.cursor.position.x = clamp(
		inspection_ui.cursor.position.x,
		0.0,
		viewport_size.x
	)

	inspection_ui.cursor.position.y = clamp(
		inspection_ui.cursor.position.y,
		0.0,
		viewport_size.y
	)
	
	var from = camera.project_ray_origin(inspection_ui.cursor.position)
	var direction = camera.project_ray_normal(inspection_ui.cursor.position)

	var to = from + direction * 10.0
	
	var query := PhysicsRayQueryParameters3D.create(
		from,
		to
	)

	var result := get_world_3d().direct_space_state.intersect_ray(query)
	
	# clear the stored barcode in case the cursor has moved away
	current_barcode = {}
	
	if result:
		var object = result.collider
		if object.is_in_group("barcode"):
			current_barcode = result

func _physics_process(delta: float) -> void:
	if GameManager.is_inspecting_product:
		return
	
	# Update the interaction tooltip, even when on the stool
	update_tooltip()
	
	if GameManager.is_in_vehicle:
		return
	
	if is_on_stool:
		return
	
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	if Input.is_action_just_pressed("crouch"):
		is_crouching = !is_crouching
	
	update_crouch(delta)
	
	var movement_speed = CROUCH_SPEED if is_crouching else WALK_SPEED
	
	var input_dir := Input.get_vector("left", "right", "forwards", "backwards")
	var direction = (neck.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * movement_speed
		velocity.z = direction.z * movement_speed
	else:
		velocity.x = move_toward(velocity.x, 0, movement_speed)
		velocity.z = move_toward(velocity.z, 0, movement_speed)
	
	# Move the player
	move_and_slide()
	
	if TutorialManager.current_step == TutorialManager.Step.MOVE:
		if Input.is_action_just_pressed("forwards"):
			TutorialManager.next_step()

func _process(delta: float) -> void:
	# TODO: do we want/need this disabled when driving?
	if GameManager.is_in_vehicle:
		ui_panel.visible = false
	else:
		ui_panel.visible = true
	
	earnings_label.text = "Today's Earnings: £" + "%0.2f" % GameManager.daily_earnings
	
	if not GameManager.is_inspecting_product:
		handle_controller_look(delta)
	
	if GameManager.is_inspecting_product:
		handle_product_inspection_input(delta)
		handle_cursor_movement(delta)
	
	# If holding product, replace on shelf
	if GameManager.is_inspecting_product and Input.is_action_pressed("replace"):
		return_held_product()
	
	if not GameManager.is_inspecting_product and not GameManager.is_in_vehicle and Input.is_action_just_pressed("toggle_scanner"):
		scanner_ui.toggle_scanner()
		if TutorialManager.current_step == TutorialManager.Step.OPEN_SCANNER:
			TutorialManager.next_step()
	
	# Scroll the items list with the mouse wheel
	if GameManager.is_scanner_open and OrderManager.active_order != null:
		if Input.is_action_just_pressed("scroll_up"):
			GameManager.scroll_container.scroll_vertical -= 40
		
		if Input.is_action_just_pressed("scroll_down"):
			GameManager.scroll_container.scroll_vertical += 40
	
	# Check raycast for interactable object
	if not GameManager.is_inspecting_product:
		if Input.is_action_just_released("interact"):
			if ray_cast_3d.is_colliding():
				var obj = ray_cast_3d.get_collider()
				print("Player interacts with: ", obj)
				if obj.has_method("interact"):
					obj.interact(self)
			else:
				if is_on_stool:
					get_off_footstool()

func pick_up_product(product: ProductObject) -> void:
	if GameManager.is_inspecting_product:
		return
	
	# reset inspect distance
	reset_inspect_distance()
	
	# Leave scanner open when picking up items?
	# if scanner is open, close it
	# if GameManager.is_scanner_open:
		# scanner_ui.toggle_scanner()
	
	# display scanning ui and hide mouse
	inspection_ui.show_cursor()
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	
	product.barcode_hitbox.add_to_group("barcode")
	
	held_product = product
	held_product_original_parent = product.get_parent()
	held_product_original_transform = product.global_transform
	GameManager.is_inspecting_product = true
	
	# disable collision shape to avoid interference with raycasts or clipping
	if product.has_node("CollisionShape3D"):
		product.get_node("CollisionShape3D").disabled = true
	
	# Reparent to hold point
	held_product.reparent(hold_point)
	
	# Reset local transform so it sits on the hold point
	held_product.transform = Transform3D.IDENTITY
	
	# Set hold points position for zoom
	held_product.position.z = -inspect_distance
	
	# Hide the crosshair and previous prompt
	crosshair.hide()
	input_prompt.hide_prompt()
	
	input_prompt.display_prompt("drop", "Put %s Back" % product.product_data.product_info.product_name)
	
	product.disable_barcode_hitbox(false)

func pick_up_delivery_crate(crate: DeliveryCrate) -> void:
	# if scanner is open, close it
	if GameManager.is_scanner_open:
		scanner_ui.toggle_scanner()
	
	delivery_crate = crate
	is_carrying_crate = true
	
	# disable collision shape to avoid interference with raycasts or clipping
	if crate.has_node("CollisionShape3D"):
		crate.get_node("CollisionShape3D").disabled = true
	
	# Reparent to crate hold point and reset position and rotation
	crate.reparent(crate_hold_point)
	crate.position = Vector3.ZERO
	crate.rotation = Vector3.ZERO

func put_down_delivery_crate(kiosk: DeliveryKiosk, is_pickup: bool) -> void:
	is_carrying_crate = false
	
	# Reparent to crate hold point and reset position and rotation
	delivery_crate.reparent(kiosk.crate_hold_point)
	delivery_crate.position = Vector3.ZERO
	delivery_crate.rotation = Vector3.ZERO
	
	if is_pickup:
		complete_order()
	else:
		load_order_into_van()

func pick_up_footstool(stool: Footstool) -> void:
	# if scanner is open, close it
	if GameManager.is_scanner_open:
		scanner_ui.toggle_scanner()
	
	footstool = stool
	is_carrying_stool = true
	
	# Increase ray cast to put down stool
	ray_cast_3d.target_position = Vector3(0, 0, -3)
	
	# disable collision shape to avoid interference with raycasts or clipping
	if stool.has_node("CollisionShape3D"):
		stool.get_node("CollisionShape3D").disabled = true
	
	# Reparent to crate hold point and reset position and rotation
	stool.reparent(crate_hold_point)
	stool.position = Vector3.ZERO
	stool.rotation = Vector3.ZERO

func put_down_footstool(floor_obj: Floor, place_point: Vector3) -> void:
	is_carrying_stool = false
	
	# Reset raycast after putting doen the stool
	ray_cast_3d.target_position = ray_cast_target_position
	
	# re-enable collision shape
	if footstool.has_node("CollisionShape3D"):
		footstool.get_node("CollisionShape3D").disabled = false
	
	footstool.reparent(floor_obj.get_parent())
	footstool.position = place_point
	footstool.rotation = Vector3.ZERO
	
	footstool = null

func stand_on_footstool(stool: Footstool, stand_point: Node3D) -> void:
	is_on_stool = true
	footstool = stool
	
	# disable collision shape to avoid interference with raycasts or clipping
	if stool.has_node("CollisionShape3D"):
		stool.get_node("CollisionShape3D").disabled = true
	
	self.reparent(stand_point)
	
	standing_point = self.global_position
	self.position = Vector3.ZERO
	
	self.reparent(footstool.get_parent())

func get_off_footstool() -> void:
	is_on_stool = false
	
	# re-enable collision shape
	if footstool.has_node("CollisionShape3D"):
		footstool.get_node("CollisionShape3D").disabled = false
	
	self.position = standing_point
	standing_point = Vector3.ZERO
	
	footstool = null

func complete_order() -> void:
	### START OF TEMP LOGIC
	# TODO: spawn new crate to continue next order
	# TODO: Implement customer pickup and allow multiple orders on the delivery kiosk
	
	# Wait for a lil bit to reset crate, simulate customer pickup
	await get_tree().create_timer(3.0).timeout
	### END OF TEMP LOGIC
	
	# Pay the player
	GameManager.daily_earnings += calculate_player_tip()
	earnings_label.text = "Today's Earnings: £" + "%0.2f" % GameManager.daily_earnings
	
	# Reset crate for next order
	# TODO: animations for crate, load into van etc.
	reset_crate()
	
	# Mark order as complete
	OrderManager.active_order.is_completed = true
	# store order in completed_orders array before clearing active order
	JobManager.complete_order_by_id(OrderManager.active_order.order_id)
	# clear active order
	OrderManager.active_order = null
	
	# Generate next orders if no available orders or orders to be delivered
	if JobManager.available_orders.size() == 0 and JobManager.picked_orders.size() == 0:
		# restock products before generating new orders
		# TODO: move restock logic to when player returns to shop after deliveries
		ProductManager.restock_products()
		JobManager.generate_order()

func complete_delivery() -> void:
	# Display Saving Spinner
	auto_save_icon.visible = true
	# TODO: Animate delivery
	
	# store player position
	store_position()
	
	# Pay the player
	GameManager.daily_earnings += calculate_player_tip()
	earnings_label.text = "Today's Earnings: £" + "%0.2f" % GameManager.daily_earnings
	
	# Mark order as complete
	OrderManager.active_delivery.is_completed = true
	# store order in completed_orders array before clearing active delivery
	JobManager.complete_delivery_by_id(OrderManager.active_delivery.order_id)
	# clear active delivery
	OrderManager.active_delivery = null
	
	# Increment player stats
	GameManager.orders_delivered += 1
	
	# Save Data
	SaveLoadManager.save_game_data()
	
	# Generate next orders if no available orders or orders to be delivered
	if JobManager.available_orders.size() == 0 and JobManager.picked_orders.size() == 0:
		# restock products before generating new orders
		# TODO: move restock logic to when player returns to shop after deliveries
		# ProductManager.restock_products()
		JobManager.generate_order()
	
	await get_tree().create_timer(2.0).timeout
	
	auto_save_icon.visible = false

func load_order_into_van() -> void:
	### START OF TEMP LOGIC
	# TODO: spawn new crate to continue next order
	# TODO: Implement customer pickup and allow multiple orders on the delivery kiosk
	
	# Wait for a lil bit to reset crate, simulate customer pickup
	await get_tree().create_timer(3.0).timeout
	### END OF TEMP LOGIC
	
	# Reset crate for next order
	# TODO: animations for crate, load into van etc.
	reset_crate()
	
	if TutorialManager.current_step == TutorialManager.Step.LOADING_TRAY:
		TutorialManager.next_step()
	
	# Mark order as complete
	OrderManager.active_order.is_picked = true
	# store order in completed_orders array before clearing active order
	JobManager.pick_order_by_id(OrderManager.active_order.order_id)
	# clear active order
	OrderManager.active_order = null

func reset_crate() -> void:
	# Reset the delivery crate (once order has been collected)
	GameManager.delivery_crate.reparent(GameManager.crate_hold_point)
	GameManager.delivery_crate.position = Vector3.ZERO
	GameManager.delivery_crate.rotation = Vector3.ZERO
	
	# re-enable collision shape
	if GameManager.delivery_crate.has_node("CollisionShape3D"):
		GameManager.delivery_crate.get_node("CollisionShape3D").disabled = false

func calculate_player_tip() -> float:
	var order_price: float = 0
	if OrderManager.active_order:
		order_price = OrderManager.active_order.price
	elif OrderManager.active_delivery:
		order_price = OrderManager.active_delivery.price
	var tip_percentage: int = 15
	var player_tip: float = (order_price / 100) * tip_percentage
	
	return player_tip

func return_held_product() -> void:
	if held_product == null:
		return
	
	# hide scanning UI
	inspection_ui.hide_cursor()
	
	held_product.barcode_hitbox.remove_from_group("barcode")
	
	held_product.reparent(held_product_original_parent)
	held_product.global_transform = held_product_original_transform
	held_product.disable_barcode_hitbox(true)
	
	# enable collision shape
	if held_product.has_node("CollisionShape3D"):
		held_product.get_node("CollisionShape3D").disabled = false
	
	# Confine Mouse to screen
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	
	# Show the crosshair
	crosshair.show()
	
	held_product = null
	held_product_original_parent = null
	GameManager.is_inspecting_product = false
	
	current_barcode = {}

func collect_held_product() -> void:
	if held_product == null:
		return
	
	var product_to_remove = held_product
	
	# Return product to shelf and hide node/disablecollider until restocked
	return_held_product()
	
	product_to_remove.visible = false
	product_to_remove.collision_shape.disabled = true
	ProductManager.items_to_restock.append(product_to_remove)
	current_barcode = {}

func scan_barcode(result: Dictionary) -> void:
	if held_product == null:
		return
	
	#var mouse_pos := get_viewport().get_mouse_position()
	#
	#var from = camera.project_ray_origin(mouse_pos)
	#var to = from + camera.project_ray_normal(mouse_pos) * 10.0
	#
	#var query := PhysicsRayQueryParameters3D.create(from, to)
	#query.collide_with_areas = true
	#query.collide_with_bodies = true
	#
	#var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return
	
	var collider = result["collider"]
	
	if collider != null and collider.has_meta("is_barcode") and collider.get_meta("is_barcode") == true:
		var owner_product = collider.get_meta("owner_product")
		if owner_product == held_product:
			if held_product.on_barcode_clicked():
				collect_held_product()
				sfx_player.play_sfx(barcode_beep)
			else:
				sfx_player.play_sfx(wrong_barcode_beep)

# Update tooltip text and crosshair colour
func update_tooltip() -> void:
	# If on the stool and there is no object
	if is_on_stool and not ray_cast_3d.is_colliding():
		input_prompt.display_prompt("interact", "Get off Stool")
		return
	
	# If there is no object
	if not ray_cast_3d.is_colliding():
		input_prompt.hide_prompt()
		crosshair.modulate = Color.WHITE
		return
	
	var obj = ray_cast_3d.get_collider()
	
	# if the object is null
	if obj == null:
		input_prompt.hide_prompt()
		crosshair.modulate = Color.WHITE
		return
	
	# If the object has the 'show_input_prompt' function
	if obj.has_method("show_input_prompt"):
		obj.show_input_prompt(input_prompt)
		crosshair.modulate = Color.DARK_GREEN
		return
	
	# if the object has the 'interact' function
	if obj.has_method("interact"):
		crosshair.modulate = Color.DARK_GREEN
		return

func update_crouch(delta: float) -> void:
	var target_neck_y = crouching_neck_height if is_crouching else standing_neck_height
	neck.position.y = lerp(neck.position.y, target_neck_y, crouch_lerp_speed * delta)

# Record where the player is in the town, ready to be saved
# Don't call this in the shop, as the game always loads into the town
func store_position() -> void:
	if GameManager.is_in_vehicle:
		# the player node doesn't move with the van, so use the space beside it
		GameManager.van_position = vehicle.global_position
		GameManager.van_rotation = vehicle.global_rotation
		GameManager.player_position = vehicle.global_position + VEHICLE_EXIT_OFFSET
	else:
		GameManager.player_position = global_position
	
	# looking around turns the neck, not the player
	GameManager.player_rotation = Vector3(0, neck.rotation.y, 0)

func restore_position() -> void:
	global_position = GameManager.player_position
	
	# turn the neck and model together, the same as looking around
	var turn_amount: float = GameManager.player_rotation.y - neck.rotation.y
	neck.rotate_y(turn_amount)
	model.rotate_y(turn_amount)

func enter_vehicle(v: Vehicle) -> void:
	GameManager.is_in_vehicle = true
	
	vehicle = v
	v.is_player_inside = true
	
	# hide player
	visible = false
	collision_shape_3d.disabled = true
	
	# move player to vehicle
	var seat_position = v.get_node("SeatPosition").global_position
	if seat_position:
		global_position = seat_position
	else:
		global_position = v.global_position
	
	# switch camera
	var look = v.get_node("look")
	
	if GameManager.default_first_person_driving:
		var van_camera = look.get_node("FirstPersonCam")
		if look.get_node("FirstPersonCam"):
			camera.current = false
			van_camera.current = true
		else:
			push_error("No Van Camera found")
	else:
		var van_camera = look.get_node("ThirdPersonCam")
		if look.get_node("ThirdPersonCam"):
			camera.current = false
			van_camera.current = true
		else:
			push_error("No Van Camera found")
	
	

func exit_vehicle(v: Vehicle) -> void:
	GameManager.is_in_vehicle = false
	v.is_player_inside = false
	visible = true
	collision_shape_3d.disabled = false
	
	# move player beside veihcle
	global_position = v.global_position + VEHICLE_EXIT_OFFSET
	
	# store vehicle location
	GameManager.van_position = v.global_position
	GameManager.van_rotation = v.global_rotation
	
	# restore player camera
	var look = v.get_node("look")
	var van_camera = look.get_node("ThirdPersonCam")
	if look.get_node("ThirdPersonCam"):
		van_camera.current = false
		camera.current = true
	else:
		push_error("No Van Camera found")

# TEMPORARY SCREENSHOT LOGIC
func _input(event: InputEvent) -> void:
	if GameManager.is_inspecting_product:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				if current_barcode:
					scan_barcode(current_barcode)
			elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
				_zoom_product(-1)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_zoom_product(1)
	#if event.is_action_pressed("screenshot"):
		#take_screenshot()
#
#func take_screenshot():
	#await RenderingServer.frame_post_draw
	#
	#var desktop = OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP)
	#var image = get_viewport().get_texture().get_image()
	#var time = Time.get_datetime_string_from_system().replace(":", "-")
	#
	#var filename = "Screenshot_%s.png" % time
	#image.save_png(desktop.path_join(filename))
	#print(filename)

func _zoom_product(direction: int) -> void:
	inspect_distance += direction * inspect_zoom_speed
	
	inspect_distance = clamp(
		inspect_distance,
		inspect_min_distance,
		inspect_max_distance
	)
	
	hold_point.position.z = -inspect_distance

func reset_inspect_distance() -> void:
	inspect_distance = default_inspect_distance
	hold_point.position.z = -inspect_distance

func fade_out(duration := 1.0):
	var tween = create_tween()
	tween.tween_property(fade, "color:a", 1.0, duration)
	await tween.finished

func fade_in(duration := 1.0):
	var tween = create_tween()
	tween.tween_property(fade, "color:a", 0.0, duration)
	await tween.finished
