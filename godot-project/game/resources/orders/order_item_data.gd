extends Resource

class_name OrderItemData

@export var product_info: Item
@export var required_quantity: int = 1
# quantity to restore if an item marked as unavailable is made available again
@export var original_quantity: int = 1
@export var scanned_quantity: int = 0
@export var is_unavailable: bool = false
