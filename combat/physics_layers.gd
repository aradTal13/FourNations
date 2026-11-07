class_name PhysicsLayers
## Collision layer bit values. Names match [layer_names] in project.godot.

const WORLD: int = 1        # layer 1: walls
const BODIES: int = 2       # layer 2: player/enemy bodies
const HURTBOXES: int = 4    # layer 3: areas that can be hit
const PROJECTILES: int = 8  # layer 4: moving hitboxes Defense can block
