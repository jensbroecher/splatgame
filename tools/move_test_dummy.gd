extends StaticBody3D
func take_hit(dmg: int, dir: Vector3) -> void:
	print("  dummy took ", dmg, " from ", dir.snapped(Vector3.ONE * 0.1))
