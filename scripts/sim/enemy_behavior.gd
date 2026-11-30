## EnemyBehavior: the base of a kind's extra behaviour (elites, ranged kinds, the
## miniboss, bosses). A kind whose EnemyData row names a script in "behaviour" gets
## one instance of it for the run (Spawner makes it). Sim calls step() once a tick
## after the swarm moves (the behaviour loops over its own kind's slots), on_spawn()
## when Spawner puts one of its kind down, and on_death() from Sim.damage_enemy()
## before the slot is freed. Damage still goes through Sim.damage_enemy() and
## Sim.damage_player(); movement can be changed through the swarm's arrays.
class_name EnemyBehavior
extends RefCounted

## Index of the kind this behaviour belongs to (EnemyData.KINDS).
var kind: int = 0


## Once a tick, after the swarm moved (override).
func step(_sim: Sim, _dt: float) -> void:
	pass


## Slot i was just spawned as this kind (override).
func on_spawn(_sim: Sim, _i: int) -> void:
	pass


## Slot i of this kind was just killed; it is freed right after (override).
func on_death(_sim: Sim, _i: int) -> void:
	pass
