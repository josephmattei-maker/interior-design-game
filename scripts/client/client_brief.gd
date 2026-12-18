# One client: who they are, what they can spend, what they need and what they would love.
class_name ClientBrief
extends Resource

@export var id: StringName
## Lower numbers come first and unlock the ones after.
@export var order: int = 0
@export var display_name: String
@export var emoji_color := Color(0.4, 0.6, 0.9)
@export_multiline var story: String
@export var budget: int = 5000
## Biggest house allowed, in square meters. 0 means any size.
@export var max_floor_m2: int = 0
## All of these must be met to hand the house in.
@export var needs: Array[ClientWish] = []
## Each of these met is worth something in the rating.
@export var wishes: Array[ClientWish] = []
## What the client says, for three, four and five stars.
@export var reactions: PackedStringArray
## Items that only appear in client mode once this client is happy.
@export var unlocks: Array[StringName] = []
## About how many plots of land the house needs. Only shown, never required.
@export var min_plots: int = 0
## A made-up client: no item to win, nothing kept, no star record.
@export var random := false
## The pay is multiplied by this.
@export var pay_scale: float = 1.0
