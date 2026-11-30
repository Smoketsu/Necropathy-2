## PlayerInput: one tick of player intent as plain data. The view fills it from the
## keyboard, mouse and gamepad; the bot fills it in the autotest. The simulation
## reads only this, never Input, so it runs headless and deterministically.
class_name PlayerInput
extends RefCounted

## Move intent in the camera frame: x = strafe right (+) / left (-), y = forward (+), length 0..1.
var move: Vector2 = Vector2.ZERO
## Camera yaw, rad (0 looks toward -z; turning left raises it). Movement is camera-relative.
var yaw: float = 0.0
## Jump is held this tick (holding re-jumps on landing: the bunny-hop).
var jump_held: bool = false
## Jump went down this tick (buffered for MovementData.HOP_WINDOW).
var jump_pressed: bool = false
## Slide is held this tick.
var slide_held: bool = false
## Grave Step went down this tick.
var step_pressed: bool = false
## Interact went down this tick (uses the nearest map object in range).
var interact_pressed: bool = false
