@tool
extends GridMap

## Complete 3D Diorama Ground Placement System (v5).
## - 15 auto-blending ground biomes, recessed animated water/streams/lily ponds,
##   seamless radius-1.0 path accents, multi-biome & auto-matching slopes,
##   +0.5m half-terraces, stone & wood stairs, elevated/water bridges, docks,
##   stone walls, wooden fences, and sculpted cliffs & waterfalls.
## - External MeshLibrary caching (res://tiles/ground_mesh_library.res) so scenes stay small.
## - Native two-way sync with GridMapEditor floor (Q/E), Undo/Redo safe, plus
##   Auto-Smooth & Align pass and API hooks for the Ground Tools editor plugin.

const LIBRARY_VERSION := 8
const LIBRARY_CACHE_PATH := "res://tiles/ground_mesh_library.res"

# Group 1: Ground Biomes (0..14)
const TERRAIN_GRASS := 0
const TERRAIN_MEADOW := 1
const TERRAIN_FOREST := 2
const TERRAIN_DIRT := 3
const TERRAIN_COBBLE := 4
const TERRAIN_FLAGSTONE := 5
const TERRAIN_BRICK := 6
const TERRAIN_SAND := 7
const TERRAIN_GRAVEL := 8
const TERRAIN_MUD := 9
const TERRAIN_DARK_MOSS := 10
const TERRAIN_FARMLAND := 11
const TERRAIN_AUTUMN := 12
const TERRAIN_RED_CLAY := 13
const TERRAIN_SNOW := 14

# Group 2: Water & Waterways (15..18)
const TERRAIN_SHALLOW_WATER := 15
const TERRAIN_DEEP_WATER := 16
const TERRAIN_LILY_POND := 17
const TILE_STREAM_CHANNEL := 18

# Group 3: Seamless 45° & Radius-1.0 Corner Path Accents (19..24)
const TILE_COBBLE_DIAG := 19
const TILE_COBBLE_CORNER := 20
const TILE_DIRT_DIAG := 21
const TILE_DIRT_CORNER := 22
const TILE_SAND_DIAG := 23
const TILE_SAND_CORNER := 24

# Group 4: Walkable Slopes & Half-Terraces (25..35)
const TILE_GRASS_SLOPE := 25
const TILE_FOREST_SLOPE := 26
const TILE_DIRT_SLOPE := 27
const TILE_COBBLE_SLOPE := 28
const TILE_SAND_SLOPE := 29
const TILE_SNOW_SLOPE := 30
const TILE_ROCKY_RAMP := 31
const TILE_SLOPE_OUTER := 32
const TILE_SLOPE_INNER := 33
const TILE_HALF_TERRACE := 34
const TILE_HALF_SLOPE := 35

# Group 5: Stairs, Bridges, Docks & Walls (36..43)
const TILE_STONE_STAIRS := 36
const TILE_WOOD_STAIRS := 37
const TILE_WOOD_BRIDGE := 38
const TILE_STONE_BRIDGE := 39
const TILE_WOOD_DOCK := 40
const TILE_STONE_WALL := 41
const TILE_STONE_WALL_CORNER := 42
const TILE_WOOD_FENCE := 43

# Group 6: Sculpted 3D Cliffs & Waterfalls (44..47)
const TILE_CLIFF_STRAIGHT := 44
const TILE_CLIFF_CURVED_OUTER := 45
const TILE_CLIFF_CURVED_INNER := 46
const TILE_CLIFF_WATERFALL := 47

# Group 7: House & Cottage Building Tiles (48..63)
const TILE_HOUSE_FLOOR := 48
const TILE_HOUSE_WALL := 49
const TILE_HOUSE_WALL_CORNER := 50
const TILE_HOUSE_STONE_WALL := 51
const TILE_HOUSE_WINDOW := 52
const TILE_HOUSE_DOOR_OPEN := 53
const TILE_HOUSE_DOOR_CLOSED := 54
const TILE_HOUSE_PILLAR := 55
const TILE_HOUSE_ROOF_SLOPE := 56
const TILE_HOUSE_ROOF_OUTER := 57
const TILE_HOUSE_ROOF_INNER := 58
const TILE_HOUSE_ROOF_RIDGE := 59
const TILE_HOUSE_GABLE := 60
const TILE_HOUSE_ROOF_SLATE := 61
const TILE_HOUSE_ROOF_SLATE_OUTER := 62
const TILE_HOUSE_CHIMNEY := 63

const NAMES := [
	# Group 1: Ground Biomes (0..14)
	"Grass",
	"Flower Meadow",
	"Forest Floor",
	"Dirt Path",
	"Cobblestone",
	"Flagstone Plaza",
	"Brick / Tile Floor",
	"Sand / Beach",
	"Gravel / Rock",
	"Mud / Swamp",
	"Dark Moss / Bog",
	"Tilled Farmland",
	"Autumn Leaves",
	"Red Clay / Canyon",
	"Snow / Ice",
	# Group 2: Water & Waterways (15..18)
	"Shallow Water",
	"Deep Water",
	"Water Lily Pond",
	"River / Stream Channel",
	# Group 3: Seamless Path Accents (19..24)
	"Cobble / Grass Diagonal",
	"Cobble / Grass Corner",
	"Dirt / Grass Diagonal",
	"Dirt / Grass Corner",
	"Sand / Grass Diagonal",
	"Sand / Grass Corner",
	# Group 4: Walkable Slopes & Half-Terraces (25..35)
	"Grass Slope (+1m)",
	"Forest Slope (+1m)",
	"Dirt Slope (+1m)",
	"Cobble Slope (+1m)",
	"Sand Slope (+1m)",
	"Snow Slope (+1m)",
	"Steep Rocky Ramp (+1m)",
	"Slope Outer Corner (Auto)",
	"Slope Inner Corner (Auto)",
	"Half-Step Terrace (+0.5m)",
	"Half-Step Slope (+0.5m)",
	# Group 5: Stairs, Bridges, Docks & Walls (36..43)
	"Stone Stairs (+1m)",
	"Wooden Stairs (+1m)",
	"Wooden Bridge",
	"Stone Bridge",
	"Wooden Dock / Pier",
	"Stone Wall / Curb",
	"Stone Wall Corner",
	"Wooden Fence / Palisade",
	# Group 6: Sculpted Cliffs & Waterfalls (44..47)
	"Cliff Wall (+1m)",
	"Cliff Curved Outer (+1m)",
	"Cliff Curved Inner (+1m)",
	"Waterfall Cliff (+1m)",
	# Group 7: House & Cottage Building Tiles (48..63)
	"House Wood Floor",
	"House Wall (Plaster)",
	"House Wall Corner",
	"House Wall (Stone)",
	"House Window",
	"House Doorway (Open)",
	"House Door (Closed)",
	"House Pillar / Porch",
	"House Roof Slope (Red)",
	"House Roof Corner Outer (Red)",
	"House Roof Corner Inner (Red)",
	"House Roof Peak / Ridge (Red)",
	"House Roof Gable Wall",
	"House Roof Slope (Slate)",
	"House Roof Corner Outer (Slate)",
	"House Chimney",
]

const TEX_PATHS := [
	"res://tiles/textures/grass.jpg",
	"res://tiles/textures/forest.jpg",
	"res://tiles/textures/cobble.jpg",
]
const SHADER_PATH := "res://tiles/ground_blend.gdshader"
const CLIFF_SHADER_PATH := "res://tiles/cliff_rock.gdshader"
const ROCK_TEX_PATH := "res://tiles/textures/rock_cliff.jpg"
const ROCK_NORM_PATH := "res://tiles/textures/rock_cliff_normal.png"
const ROCK_ROUGH_PATH := "res://tiles/textures/rock_cliff_roughness.png"
const LEAF_TEX_PATH := "res://tiles/textures/leaf_atlas.png"

const CELL := 2.0
const WATER_SURFACE_Y := -0.18
const EMPTY_ID := 255

# Non-uniform stops for flat ground tiles: dense across [0..0.11] bevel arc with exact 0.11/0.89 tangent ring (14x14 quads)
const FLAT_STOPS := [0.0, 0.02, 0.045, 0.075, 0.11, 0.15, 0.24, 0.50, 0.76, 0.85, 0.89, 0.925, 0.955, 0.98, 1.0]

@export var texture_world_size: float = 12.0:
	set(value):
		texture_world_size = maxf(value, 0.5)
		_apply_material_params()

@export_range(0.02, 0.45, 0.01) var blend_width: float = 0.14:
	set(value):
		blend_width = value
		_apply_material_params()

@export_range(0.05, 0.45, 0.01) var bevel_radius: float = 0.22:
	set(value):
		bevel_radius = value
		_apply_material_params()
		if is_inside_tree() and not get_used_cells().is_empty():
			_rebuild_id_map()

@export var cliff_uv_scale: float = 0.5:
	set(value):
		cliff_uv_scale = value
		_apply_material_params()

@export var collision_base: float = -2.0:
	set(value):
		collision_base = value
		if is_inside_tree() and not get_used_cells().is_empty():
			_rebuild_id_map()

@export var single_surface_column: bool = true

@export_range(-8, 8, 1, "suffix:m") var paint_floor: int = 0:
	set(value):
		var clamped := clampi(value, -8, 8)
		if paint_floor == clamped:
			return
		paint_floor = clamped
		_sync_editor_floor_spinbox()
		paint_floor_changed.emit(paint_floor)

@export var fill_default_layout: bool = false:
	set(value):
		if value:
			_paint_default_layout()

@export_tool_button("Raise Floor (+1 m)") var raise_floor_action = _raise_floor
@export_tool_button("Lower Floor (-1 m)") var lower_floor_action = _lower_floor
@export_tool_button("Reset to Ground (0 m)") var reset_floor_action = _reset_floor
@export_tool_button("Auto-Smooth & Align Edges") var auto_smooth_action = auto_smooth_edges
@export_tool_button("Rebuild Tile Library") var rebuild_lib_action = force_rebuild_library

signal paint_floor_changed(new_floor: int)

var _material: ShaderMaterial
var _leaf_tex: Texture2D
var _id_tex: ImageTexture
var _last_hash := 0
var _cliff_material: ShaderMaterial
var _known_cells: Dictionary = {}
var _poll_accum := 0.0
var _cached_floor_spinbox: SpinBox = null

func _enter_tree() -> void:
	cell_size = Vector3(CELL, 1.0, CELL)
	cell_center_x = true
	cell_center_y = false
	cell_center_z = true
	collision_layer = 0
	collision_mask = 0

	_check_and_migrate_if_needed()
	_ensure_library()
	_normalize_orientations()
	_snapshot_cells()
	_rebuild_id_map()

	if Engine.is_editor_hint():
		set_process(true)
		_sync_editor_floor_spinbox()
	if get_used_cells().is_empty():
		_paint_default_layout()

func _ready() -> void:
	_ensure_library()
	_rebuild_id_map()

func _raise_floor() -> void:
	paint_floor += 1

func _lower_floor() -> void:
	paint_floor -= 1

func _reset_floor() -> void:
	paint_floor = 0

func force_rebuild_library() -> void:
	_material = _make_material()
	var lib := _build_fresh_library()
	_save_library_cache(lib)
	mesh_library = lib
	_rebuild_id_map()

func _process(delta: float) -> void:
	if not Engine.is_editor_hint():
		return
	_poll_accum += delta
	if _poll_accum < 0.08:
		return
	_poll_accum = 0.0

	_check_and_migrate_if_needed()
	if (
		mesh_library == null
		or _material == null
		or mesh_library.get_item_list().size() != NAMES.size()
		or int(mesh_library.get_meta("lib_version", 0)) != LIBRARY_VERSION
	):
		_ensure_library()
		_rebuild_id_map()
		_snapshot_cells()

	_poll_editor_floor_spinbox()

	var h := _cells_hash()
	if h != _last_hash:
		_normalize_orientations()
		if single_surface_column:
			_cleanup_newly_stacked_columns()
		_snapshot_cells()
		_rebuild_id_map()

# --- Classification Helpers ---

static func is_water_tile(id: int) -> bool:
	return id == TERRAIN_SHALLOW_WATER or id == TERRAIN_DEEP_WATER or id == TERRAIN_LILY_POND

static func is_bridge_or_dock(id: int) -> bool:
	return id == TILE_WOOD_BRIDGE or id == TILE_STONE_BRIDGE or id == TILE_WOOD_DOCK

static func is_building_tile(id: int) -> bool:
	return id >= TILE_HOUSE_FLOOR and id <= TILE_HOUSE_CHIMNEY

static func is_roof_or_upper_tile(id: int) -> bool:
	return id >= TILE_HOUSE_ROOF_SLOPE and id <= TILE_HOUSE_CHIMNEY

static func is_flat_bevelable(id: int) -> bool:
	return (
		(id >= 0 and id <= 14)
		or (id >= 19 and id <= 24)
		or (id >= TILE_STONE_WALL and id <= TILE_WOOD_FENCE)
	)

static func is_heightfield_slope_or_cliff(id: int) -> bool:
	return (
		(id >= TILE_GRASS_SLOPE and id <= TILE_WOOD_STAIRS)
		or (id >= TILE_CLIFF_STRAIGHT and id <= TILE_CLIFF_WATERFALL)
	)

static func is_straight_directional_slope(id: int) -> bool:
	return (
		(id >= TILE_GRASS_SLOPE and id <= TILE_ROCKY_RAMP)
		or id == TILE_HALF_SLOPE
		or id == TILE_STONE_STAIRS
		or id == TILE_WOOD_STAIRS
		or id == TILE_CLIFF_STRAIGHT
		or id == TILE_CLIFF_WATERFALL
	)

# --- Orientation & Rotation Helpers (0, 90, 180, 270 deg around Y) ---

func _basis_for_rot(rot: int) -> Basis:
	match rot & 3:
		1:
			return Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))
		2:
			return Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))
		3:
			return Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
		_:
			return Basis.IDENTITY

func _ortho_for_rot(rot: int) -> int:
	return get_orthogonal_index_from_basis(_basis_for_rot(rot))

func _rot_from_basis(b: Basis) -> int:
	var v := Vector2(b.x.x, b.x.z)
	if v.length_squared() < 0.25:
		v = Vector2(b.z.x, b.z.z)
	if absf(v.x) >= absf(v.y):
		return 0 if v.x >= 0.0 else 2
	else:
		return 1 if v.y >= 0.0 else 3

func _get_cell_rot(cell: Vector3i) -> int:
	var ori := get_cell_item_orientation(cell)
	if ori <= 0:
		return 0
	return _rot_from_basis(get_basis_with_orthogonal_index(ori))

func _unrotate_uv(local: Vector2, rot: int) -> Vector2:
	match rot & 3:
		1:
			return Vector2(local.y, 1.0 - local.x)
		2:
			return Vector2(1.0 - local.x, 1.0 - local.y)
		3:
			return Vector2(1.0 - local.y, local.x)
		_:
			return local

func _normalize_orientations() -> void:
	for cell in get_used_cells():
		var ori := get_cell_item_orientation(cell)
		if ori == 0:
			continue
		var b := get_basis_with_orthogonal_index(ori)
		var rot := _rot_from_basis(b)
		var target_ori := _ortho_for_rot(rot)
		if ori != target_ori:
			set_cell_item(cell, get_cell_item(cell), target_ori)

# --- Automatic Migration from Older Library Versions ---

func _check_and_migrate_if_needed() -> void:
	if mesh_library == null:
		return
	var ver := int(mesh_library.get_meta("lib_version", 0))
	var count := mesh_library.get_item_list().size()
	if ver == LIBRARY_VERSION and count == NAMES.size():
		return
	if count == 17 and ver < 4:
		_migrate_v1_to_v5()
	elif ver == 4 or count == 40:
		_migrate_v4_to_v5()

func _migrate_v4_to_v5() -> void:
	const MAP := {
		0: TERRAIN_GRASS,
		1: TERRAIN_FOREST,
		2: TERRAIN_COBBLE,
		3: TERRAIN_DIRT,
		4: TERRAIN_MEADOW,
		5: TERRAIN_SAND,
		6: TERRAIN_GRAVEL,
		7: TERRAIN_MUD,
		8: TERRAIN_SHALLOW_WATER,
		9: TERRAIN_DEEP_WATER,
		10: TILE_COBBLE_DIAG,
		11: TILE_COBBLE_CORNER,
		12: TERRAIN_COBBLE,
		13: TILE_DIRT_DIAG,
		14: TILE_DIRT_CORNER,
		15: TERRAIN_DIRT,
		16: TERRAIN_FOREST,
		17: TERRAIN_FOREST,
		18: TERRAIN_FOREST,
		19: TILE_SAND_DIAG,
		20: TILE_SAND_CORNER,
		21: TERRAIN_SHALLOW_WATER,
		22: TERRAIN_SHALLOW_WATER,
		23: TERRAIN_SHALLOW_WATER,
		24: TERRAIN_SHALLOW_WATER,
		25: TERRAIN_SHALLOW_WATER,
		26: TILE_WOOD_BRIDGE,
		27: TILE_GRASS_SLOPE,
		28: TILE_DIRT_SLOPE,
		29: TILE_COBBLE_SLOPE,
		30: TILE_STONE_STAIRS,
		31: TILE_SLOPE_OUTER,
		32: TILE_SLOPE_INNER,
		33: TILE_ROCKY_RAMP,
		34: TILE_CLIFF_STRAIGHT,
		35: TILE_CLIFF_CURVED_OUTER,
		36: TILE_CLIFF_CURVED_INNER,
		37: TILE_CLIFF_STRAIGHT,
		38: TILE_CLIFF_STRAIGHT,
		39: TILE_CLIFF_WATERFALL,
	}
	for cell in get_used_cells():
		var old_id := get_cell_item(cell)
		var ori := get_cell_item_orientation(cell)
		var new_id: int = MAP.get(old_id, TERRAIN_GRASS)
		if new_id != old_id:
			set_cell_item(cell, new_id, ori)

func _migrate_v1_to_v5() -> void:
	for cell in get_used_cells():
		var old_id := get_cell_item(cell)
		var new_id := TERRAIN_GRASS
		var rot := _get_cell_rot(cell)
		match old_id:
			0: new_id = TERRAIN_GRASS
			1: new_id = TERRAIN_FOREST
			2: new_id = TERRAIN_COBBLE
			3, 7:
				new_id = TILE_COBBLE_DIAG
				rot = 0
			4, 8:
				new_id = TILE_COBBLE_DIAG
				rot = 1
			5, 6, 13, 14, 15, 16:
				new_id = TERRAIN_FOREST
			9:
				new_id = TILE_COBBLE_CORNER
				rot = 0
			10:
				new_id = TILE_COBBLE_CORNER
				rot = 1
			11:
				new_id = TILE_COBBLE_CORNER
				rot = 2
			12:
				new_id = TILE_COBBLE_CORNER
				rot = 3
		set_cell_item(cell, new_id, _ortho_for_rot(rot))

# --- Native Two-Way GridMap Floor Sync & Column Management ---

func _find_editor_floor_spinbox() -> SpinBox:
	if _cached_floor_spinbox != null and is_instance_valid(_cached_floor_spinbox):
		return _cached_floor_spinbox
	if not Engine.is_editor_hint() or not Engine.has_singleton("EditorInterface"):
		return null
	var editor := Engine.get_singleton("EditorInterface")
	if editor == null or not editor.has_method("get_base_control"):
		return null
	var base: Node = editor.call("get_base_control")
	if base == null:
		return null
	var gm_editors := base.find_children("*", "GridMapEditor", true, false)
	for gme in gm_editors:
		var spinboxes := gme.find_children("*", "SpinBox", true, false)
		for sb in spinboxes:
			if sb is SpinBox:
				var s := sb as SpinBox
				if s.min_value <= -8 and s.max_value >= 8 and s.step == 1.0:
					_cached_floor_spinbox = s
					return s
	return null

func _sync_editor_floor_spinbox() -> void:
	set_meta("_editor_floor_", Vector3(0, paint_floor, 0))
	var s := _find_editor_floor_spinbox()
	if s != null and int(round(s.value)) != paint_floor:
		s.value = paint_floor

func _poll_editor_floor_spinbox() -> void:
	var s := _find_editor_floor_spinbox()
	if s == null:
		return
	var sb_val := clampi(int(round(s.value)), -8, 8)
	if sb_val != paint_floor:
		paint_floor = sb_val

func _snapshot_cells() -> void:
	_known_cells.clear()
	for cell in get_used_cells():
		_known_cells[cell] = Vector2i(get_cell_item(cell), get_cell_item_orientation(cell))

func _cleanup_newly_stacked_columns() -> void:
	# Build per-(x,z) column map in O(N) instead of O(N^2).
	var cols: Dictionary = {}
	var newly_added: Array[Vector3i] = []
	for cell in get_used_cells():
		var val := Vector2i(get_cell_item(cell), get_cell_item_orientation(cell))
		var key := Vector2i(cell.x, cell.z)
		if not cols.has(key):
			cols[key] = []
		(cols[key] as Array).append(cell)
		if not _known_cells.has(cell) or _known_cells[cell] != val:
			newly_added.append(cell)

	for cell in newly_added:
		var key := Vector2i(cell.x, cell.z)
		var col_cells: Array = cols.get(key, [])
		if col_cells.size() <= 1:
			continue
		var new_id := get_cell_item(cell)
		for other in col_cells:
			if other == cell:
				continue
			var other_id := get_cell_item(other)
			# Allow Bridge, Dock, or Building tiles to stack cleanly in the same column!
			if is_building_tile(new_id) or is_building_tile(other_id):
				continue
			if is_bridge_or_dock(new_id) and cell.y > other.y:
				continue
			if is_bridge_or_dock(other_id) and other.y > cell.y:
				continue
			set_cell_item(other, INVALID_CELL_ITEM)

# --- Smart Auto-Smooth & Align Pass + Public Plugin API ---

func auto_smooth_edges() -> int:
	## Aligns directional slopes, stairs, slope corners, and sculpted cliffs to
	## match neighboring elevations, fixes tilted orientations, and cleans stale stacks.
	_normalize_orientations()
	var cells := get_used_cells()
	var top := _surface_cells(cells)
	var changes := 0

	# Clean any invalid stacked cells (preserving bridges/docks above water/ground)
	if single_surface_column:
		var cols: Dictionary = {}
		for c in cells:
			var k := Vector2i(c.x, c.z)
			if not cols.has(k):
				cols[k] = []
			(cols[k] as Array).append(c)
		for k in cols.keys():
			var arr: Array = cols[k]
			if arr.size() <= 1:
				continue
			arr.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.y > b.y)
			var highest: Vector3i = arr[0]
			var hi_id := get_cell_item(highest)
			for idx in range(1, arr.size()):
				var low: Vector3i = arr[idx]
				var low_id := get_cell_item(low)
				if is_building_tile(hi_id) or is_building_tile(low_id):
					continue
				if is_bridge_or_dock(hi_id) and idx == 1:
					continue
				set_cell_item(low, INVALID_CELL_ITEM)
				changes += 1

	top = _surface_cells(get_used_cells())
	for key in top.keys():
		var xz: Vector2i = key
		var cell: Vector3i = top[xz]
		var id := get_cell_item(cell)
		var cur_rot := _get_cell_rot(cell)

		var h_n := _neighbor_effective_top(top, xz + Vector2i(0, -1), cell.y)
		var h_e := _neighbor_effective_top(top, xz + Vector2i(1, 0), cell.y)
		var h_s := _neighbor_effective_top(top, xz + Vector2i(0, 1), cell.y)
		var h_w := _neighbor_effective_top(top, xz + Vector2i(-1, 0), cell.y)
		var threshold := 0.35 if id == TILE_HALF_SLOPE else 0.65

		if is_straight_directional_slope(id):
			var high_dirs: Array[int] = []
			if h_n - float(cell.y) >= threshold: high_dirs.append(0)
			if h_e - float(cell.y) >= threshold: high_dirs.append(1)
			if h_s - float(cell.y) >= threshold: high_dirs.append(2)
			if h_w - float(cell.y) >= threshold: high_dirs.append(3)
			if high_dirs.size() == 1 and high_dirs[0] != cur_rot:
				set_cell_item(cell, id, _ortho_for_rot(high_dirs[0]))
				changes += 1
		elif id == TILE_SLOPE_INNER or id == TILE_CLIFF_CURVED_INNER:
			# Inner corner: high on TWO adjacent edges (N+W=0, N+E=1, S+E=2, S+W=3)
			var hn := (h_n - float(cell.y) >= 0.65)
			var he := (h_e - float(cell.y) >= 0.65)
			var hs := (h_s - float(cell.y) >= 0.65)
			var hw := (h_w - float(cell.y) >= 0.65)
			var want := -1
			if hn and hw and not hs and not he: want = 0
			elif hn and he and not hs and not hw: want = 1
			elif hs and he and not hn and not hw: want = 2
			elif hs and hw and not hn and not he: want = 3
			if want >= 0 and want != cur_rot:
				set_cell_item(cell, id, _ortho_for_rot(want))
				changes += 1
		elif id == TILE_SLOPE_OUTER or id == TILE_CLIFF_CURVED_OUTER:
			# Outer corner: high diagonal corner (NW=0, NE=1, SE=2, SW=3)
			var h_nw := _neighbor_effective_top(top, xz + Vector2i(-1, -1), cell.y)
			var h_ne := _neighbor_effective_top(top, xz + Vector2i(1, -1), cell.y)
			var h_se := _neighbor_effective_top(top, xz + Vector2i(1, 1), cell.y)
			var h_sw := _neighbor_effective_top(top, xz + Vector2i(-1, 1), cell.y)
			var diags: Array[int] = []
			if h_nw - float(cell.y) >= 0.65: diags.append(0)
			if h_ne - float(cell.y) >= 0.65: diags.append(1)
			if h_se - float(cell.y) >= 0.65: diags.append(2)
			if h_sw - float(cell.y) >= 0.65: diags.append(3)
			if diags.size() == 1 and diags[0] != cur_rot:
				set_cell_item(cell, id, _ortho_for_rot(diags[0]))
				changes += 1

	_snapshot_cells()
	_rebuild_id_map()
	return changes

func _neighbor_effective_top(top: Dictionary, xz: Vector2i, fallback_y: int) -> float:
	if not top.has(xz):
		return float(fallback_y) - 2.0
	var c: Vector3i = top[xz]
	var id := get_cell_item(c)
	var base_y := float(c.y)
	if id == TILE_HALF_TERRACE:
		return base_y + 0.5
	return base_y

func get_surface_cell_at_xz(xz: Vector2i) -> Vector3i:
	var best := Vector3i(xz.x, -999, xz.y)
	for cell in get_used_cells():
		if cell.x == xz.x and cell.z == xz.y and cell.y > best.y:
			best = cell
	return best

func world_to_surface_cell(world_pos: Vector3) -> Dictionary:
	var local_pos := to_local(world_pos)
	var cell_guess := local_to_map(local_pos)
	var top_cell := get_surface_cell_at_xz(Vector2i(cell_guess.x, cell_guess.z))
	if top_cell.y == -999:
		return {"found": false, "cell": Vector3i(cell_guess.x, paint_floor, cell_guess.z), "item": INVALID_CELL_ITEM, "ori": 0}
	return {
		"found": true,
		"cell": top_cell,
		"item": get_cell_item(top_cell),
		"ori": get_cell_item_orientation(top_cell),
	}

func force_refresh() -> void:
	_snapshot_cells()
	_rebuild_id_map()

# --- Mathematical Height & Surface Profiles ---

func _slope_s(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	var sm := c * c * (3.0 - 2.0 * c)
	return lerpf(c, sm, 0.62)

func _cliff_profile(t: float) -> float:
	var c := clampf((t - 0.24) / 0.48, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)

func _stream_channel_offset(u: float) -> float:
	# Smooth carved riverbed centered at u=0.5: -0.18m inside [0.24..0.76], 0.0m outside [0.08..0.92]
	var dist := absf(u - 0.5)
	var bank := smoothstep(0.24, 0.42, dist)
	return lerpf(WATER_SURFACE_Y, 0.0, bank)

func _mesh_height_uv(id: int, u: float, v: float) -> float:
	# u in [0, 1] (West -> East), v in [0, 1] (North -> South)
	# Default rot=0 has high side (+1m) at North (v=0) and low side (0m) at South (v=1).
	match id:
		TERRAIN_SHALLOW_WATER, TERRAIN_DEEP_WATER, TERRAIN_LILY_POND:
			return WATER_SURFACE_Y
		TILE_STREAM_CHANNEL:
			return _stream_channel_offset(u)
		TILE_GRASS_SLOPE, TILE_FOREST_SLOPE, TILE_DIRT_SLOPE, TILE_COBBLE_SLOPE, TILE_SAND_SLOPE, TILE_SNOW_SLOPE:
			return _slope_s(1.0 - v)
		TILE_ROCKY_RAMP:
			var t := clampf(1.0 - v, 0.0, 1.0)
			# Natural mountain trail incline with subtle stepped stone ledges
			var base := _slope_s(t)
			var ledge := sin(t * PI * 8.0) * 0.018 * sin(t * PI)
			return clampf(base + ledge, 0.0, 1.0)
		TILE_SLOPE_OUTER:
			return _slope_s(1.0 - u) * _slope_s(1.0 - v)
		TILE_SLOPE_INNER:
			return 1.0 - (1.0 - _slope_s(1.0 - u)) * (1.0 - _slope_s(1.0 - v))
		TILE_HALF_TERRACE:
			return 0.5
		TILE_HALF_SLOPE:
			return _slope_s(1.0 - v) * 0.5
		TILE_STONE_STAIRS, TILE_WOOD_STAIRS:
			return clampf(1.0 - v, 0.0, 1.0)
		TILE_WOOD_BRIDGE:
			return 0.02 + sin(clampf(v, 0.0, 1.0) * PI) * 0.18
		TILE_STONE_BRIDGE:
			return 0.02 + sin(clampf(v, 0.0, 1.0) * PI) * 0.22
		TILE_WOOD_DOCK:
			return 0.06
		TILE_CLIFF_STRAIGHT:
			var base_c := _cliff_profile(1.0 - v)
			var edge_fade := sin(u * PI)
			var crag := sin(u * PI * 3.0 + v * 5.0) * 0.035 * edge_fade * (1.0 - absf(base_c * 2.0 - 1.0))
			return clampf(base_c + crag, 0.0, 1.0)
		TILE_CLIFF_CURVED_OUTER:
			var d := sqrt(u * u + v * v)
			return _cliff_profile(1.0 - d)
		TILE_CLIFF_CURVED_INNER:
			var d := sqrt((1.0 - u) * (1.0 - u) + (1.0 - v) * (1.0 - v))
			return _cliff_profile(d)
		TILE_CLIFF_WATERFALL:
			var base_c := _cliff_profile(1.0 - v)
			# Carve recessed stream channel at top, face, and bottom to connect seamlessly with Stream Channel & Water!
			var ch := _stream_channel_offset(u)
			# Full -0.18m water recession on flat top/bottom; slightly softer carve on vertical face
			var flat_factor := 1.0 - 4.0 * base_c * (1.0 - base_c)
			var carve := lerpf(ch * 0.35, ch, clampf(flat_factor, 0.0, 1.0))
			return base_c + carve
		_:
			return 0.0

func _cell_world_height_at(cell: Vector3i, offset_xz: Vector2) -> float:
	var id := get_cell_item(cell)
	if id < 0:
		return collision_base
	var rot := _get_cell_rot(cell)
	var local := Vector2(
		clampf(offset_xz.x / CELL + 0.5, 0.0, 1.0),
		clampf(offset_xz.y / CELL + 0.5, 0.0, 1.0)
	)
	var uv := _unrotate_uv(local, rot)
	return map_to_local(cell).y + _mesh_height_uv(id, uv.x, uv.y)

# --- MeshLibrary Caching & Procedural 3D Tile Mesh Builder ---

func _ensure_library() -> void:
	if (
		mesh_library != null
		and _material != null
		and mesh_library.get_item_list().size() == NAMES.size()
		and int(mesh_library.get_meta("lib_version", 0)) == LIBRARY_VERSION
	):
		return

	_material = _make_material()

	# Try loading cached external MeshLibrary first so scene load is instant & tiny
	if ResourceLoader.exists(LIBRARY_CACHE_PATH):
		var cached := ResourceLoader.load(LIBRARY_CACHE_PATH, "MeshLibrary", ResourceLoader.CACHE_MODE_REUSE)
		if (
			cached is MeshLibrary
			and int(cached.get_meta("lib_version", 0)) == LIBRARY_VERSION
			and cached.get_item_list().size() == NAMES.size()
		):
			var lib := cached as MeshLibrary
			for i in NAMES.size():
				var m := lib.get_item_mesh(i)
				if m != null and m.get_surface_count() > 0:
					m.surface_set_material(0, _material)
			mesh_library = lib
			return

	var fresh := _build_fresh_library()
	if Engine.is_editor_hint():
		_save_library_cache(fresh)
	mesh_library = fresh

func _build_fresh_library() -> MeshLibrary:
	var lib := MeshLibrary.new()
	lib.set_meta("lib_version", LIBRARY_VERSION)
	for i in NAMES.size():
		var mesh := _build_tile_mesh(i)
		lib.create_item(i)
		lib.set_item_mesh(i, mesh)
		lib.set_item_name(i, NAMES[i])
		lib.set_item_preview(i, _make_preview(i))
	return lib

func _save_library_cache(lib: MeshLibrary) -> void:
	var err := ResourceSaver.save(lib, LIBRARY_CACHE_PATH)
	if err == OK:
		lib.take_over_path(LIBRARY_CACHE_PATH)

func _build_tile_mesh(id: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(_material)

	match id:
		TERRAIN_LILY_POND:
			_build_lily_pond_geometry(st, id)
		TILE_HALF_TERRACE:
			_build_half_terrace_geometry(st, id)
		TILE_STONE_STAIRS:
			_build_stone_stairs_geometry(st, id)
		TILE_WOOD_STAIRS:
			_build_wood_stairs_geometry(st, id)
		TILE_WOOD_BRIDGE:
			_build_wood_bridge_geometry(st, id)
		TILE_STONE_BRIDGE:
			_build_stone_bridge_geometry(st, id)
		TILE_WOOD_DOCK:
			_build_wood_dock_geometry(st, id)
		TILE_STONE_WALL:
			_build_stone_wall_geometry(st, id, false)
		TILE_STONE_WALL_CORNER:
			_build_stone_wall_geometry(st, id, true)
		TILE_WOOD_FENCE:
			_build_wood_fence_geometry(st, id)
		TILE_HOUSE_FLOOR:
			_build_house_floor_geometry(st, id)
		TILE_HOUSE_WALL:
			_build_house_wall_geometry(st, id, false, false)
		TILE_HOUSE_WALL_CORNER:
			_build_house_wall_geometry(st, id, true, false)
		TILE_HOUSE_STONE_WALL:
			_build_house_wall_geometry(st, id, false, true)
		TILE_HOUSE_WINDOW:
			_build_house_window_geometry(st, id)
		TILE_HOUSE_DOOR_OPEN:
			_build_house_door_geometry(st, id, true)
		TILE_HOUSE_DOOR_CLOSED:
			_build_house_door_geometry(st, id, false)
		TILE_HOUSE_PILLAR:
			_build_house_pillar_geometry(st, id)
		TILE_HOUSE_ROOF_SLOPE:
			_build_house_roof_slope_geometry(st, id, 8)
		TILE_HOUSE_ROOF_OUTER:
			_build_house_roof_outer_geometry(st, id, 8)
		TILE_HOUSE_ROOF_INNER:
			_build_house_roof_inner_geometry(st, id, 8)
		TILE_HOUSE_ROOF_RIDGE:
			_build_house_roof_ridge_geometry(st, id, 8)
		TILE_HOUSE_GABLE:
			_build_house_gable_geometry(st, id)
		TILE_HOUSE_ROOF_SLATE:
			_build_house_roof_slope_geometry(st, id, 12)
		TILE_HOUSE_ROOF_SLATE_OUTER:
			_build_house_roof_outer_geometry(st, id, 12)
		TILE_HOUSE_CHIMNEY:
			_build_house_chimney_geometry(st, id)
		_:
			_build_heightfield_geometry(st, id)

	return st.commit()

func _emit_quad(
	st: SurfaceTool,
	p00: Vector3, p10: Vector3, p11: Vector3, p01: Vector3,
	n00: Vector3, n10: Vector3, n11: Vector3, n01: Vector3,
	c00: Color, c10: Color, c11: Color, c01: Color
) -> void:
	st.set_normal(n00)
	st.set_color(c00)
	st.add_vertex(p00)
	st.set_normal(n10)
	st.set_color(c10)
	st.add_vertex(p10)
	st.set_normal(n11)
	st.set_color(c11)
	st.add_vertex(p11)

	st.set_normal(n00)
	st.set_color(c00)
	st.add_vertex(p00)
	st.set_normal(n11)
	st.set_color(c11)
	st.add_vertex(p11)
	st.set_normal(n01)
	st.set_color(c01)
	st.add_vertex(p01)

func _add_box_part(st: SurfaceTool, min_p: Vector3, max_p: Vector3, id_r: float, part_id: int, include_bottom: bool = true, face_mask: int = 63) -> void:
	# face_mask bits: 1=Top, 2=Bottom, 4=Front(+Z), 8=Back(-Z), 16=Left(-X), 32=Right(+X)
	var pg := float(part_id) / 255.0
	var c00 := Color(id_r, pg, 0.0, 0.0)
	var c10 := Color(id_r, pg, 1.0, 0.0)
	var c11 := Color(id_r, pg, 1.0, 1.0)
	var c01 := Color(id_r, pg, 0.0, 1.0)
	# Top (+Y)
	if (face_mask & 1) != 0:
		_emit_quad(st,
			Vector3(min_p.x, max_p.y, min_p.z), Vector3(max_p.x, max_p.y, min_p.z),
			Vector3(max_p.x, max_p.y, max_p.z), Vector3(min_p.x, max_p.y, max_p.z),
			Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, c00, c10, c11, c01)
	# Bottom (-Y)
	if include_bottom and (face_mask & 2) != 0:
		_emit_quad(st,
			Vector3(min_p.x, min_p.y, max_p.z), Vector3(max_p.x, min_p.y, max_p.z),
			Vector3(max_p.x, min_p.y, min_p.z), Vector3(min_p.x, min_p.y, min_p.z),
			Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, c00, c10, c11, c01)
	# Front (+Z)
	if (face_mask & 4) != 0:
		_emit_quad(st,
			Vector3(min_p.x, min_p.y, max_p.z), Vector3(max_p.x, min_p.y, max_p.z),
			Vector3(max_p.x, max_p.y, max_p.z), Vector3(min_p.x, max_p.y, max_p.z),
			Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK, c00, c10, c11, c01)
	# Back (-Z)
	if (face_mask & 8) != 0:
		_emit_quad(st,
			Vector3(max_p.x, min_p.y, min_p.z), Vector3(min_p.x, min_p.y, min_p.z),
			Vector3(min_p.x, max_p.y, min_p.z), Vector3(max_p.x, max_p.y, min_p.z),
			Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD, c00, c10, c11, c01)
	# Left (-X)
	if (face_mask & 16) != 0:
		_emit_quad(st,
			Vector3(min_p.x, min_p.y, min_p.z), Vector3(min_p.x, min_p.y, max_p.z),
			Vector3(min_p.x, max_p.y, max_p.z), Vector3(min_p.x, max_p.y, min_p.z),
			Vector3.LEFT, Vector3.LEFT, Vector3.LEFT, Vector3.LEFT, c00, c10, c11, c01)
	# Right (+X)
	if (face_mask & 32) != 0:
		_emit_quad(st,
			Vector3(max_p.x, min_p.y, max_p.z), Vector3(max_p.x, min_p.y, min_p.z),
			Vector3(max_p.x, max_p.y, min_p.z), Vector3(max_p.x, max_p.y, max_p.z),
			Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, c00, c10, c11, c01)

func _add_sloped_beam(
	st: SurfaceTool,
	x0: float, x1: float,
	z0: float, z1: float,
	bot0: float, top0: float,
	bot1: float, top1: float,
	id_r: float, part_id: int,
	cap_back: bool = true,
	cap_front: bool = true,
	include_bottom: bool = true
) -> void:
	# Clean sloped prism with optional end caps to avoid internal Z-fighting between segments
	var pg := float(part_id) / 255.0
	var c0 := Color(id_r, pg, 0.0, 0.0)
	var c1 := Color(id_r, pg, 1.0, 1.0)
	var dz := z1 - z0
	var top_n := Vector3(0.0, dz, -(top1 - top0)).normalized()
	var bot_n := Vector3(0.0, -dz, (bot1 - bot0)).normalized()

	# Top
	_emit_quad(st,
		Vector3(x0, top0, z0), Vector3(x1, top0, z0),
		Vector3(x1, top1, z1), Vector3(x0, top1, z1),
		top_n, top_n, top_n, top_n, c0, c0, c1, c1)
	# Bottom
	if include_bottom:
		_emit_quad(st,
			Vector3(x0, bot1, z1), Vector3(x1, bot1, z1),
			Vector3(x1, bot0, z0), Vector3(x0, bot0, z0),
			bot_n, bot_n, bot_n, bot_n, c1, c1, c0, c0)
	# Left (-X)
	_emit_quad(st,
		Vector3(x0, bot0, z0), Vector3(x0, bot1, z1),
		Vector3(x0, top1, z1), Vector3(x0, top0, z0),
		Vector3.LEFT, Vector3.LEFT, Vector3.LEFT, Vector3.LEFT, c0, c1, c1, c0)
	# Right (+X)
	_emit_quad(st,
		Vector3(x1, bot1, z1), Vector3(x1, bot0, z0),
		Vector3(x1, top0, z0), Vector3(x1, top1, z1),
		Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, c1, c0, c0, c1)
	# Back (-Z, at z0)
	if cap_back:
		_emit_quad(st,
			Vector3(x1, bot0, z0), Vector3(x0, bot0, z0),
			Vector3(x0, top0, z0), Vector3(x1, top0, z0),
			Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD, c0, c0, c0, c0)
	# Front (+Z, at z1)
	if cap_front:
		_emit_quad(st,
			Vector3(x0, bot1, z1), Vector3(x1, bot1, z1),
			Vector3(x1, top1, z1), Vector3(x0, top1, z1),
			Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK, c1, c1, c1, c1)

func _vertex_normal_uv(id: int, u: float, v: float) -> Vector3:
	if id <= 17 or (id >= 19 and id <= 24) or id == TILE_HALF_TERRACE or (id >= TILE_STONE_WALL and id <= TILE_WOOD_FENCE):
		return Vector3.UP
	var eps := 0.025
	var hx := (_mesh_height_uv(id, minf(1.0, u + eps), v) - _mesh_height_uv(id, maxf(0.0, u - eps), v)) / (2.0 * eps * CELL)
	var hz := (_mesh_height_uv(id, u, minf(1.0, v + eps)) - _mesh_height_uv(id, u, maxf(0.0, v - eps))) / (2.0 * eps * CELL)
	return Vector3(-hx, 1.0, -hz).normalized()

func _build_heightfield_geometry(st: SurfaceTool, id: int) -> void:
	var id_r := float(id) / 255.0
	var is_sculpted_cliff := (id >= TILE_CLIFF_STRAIGHT and id <= TILE_CLIFF_WATERFALL)

	var stops: Array[float] = []
	if is_water_tile(id):
		for i in 5:
			stops.append(float(i) / 4.0)
	elif is_flat_bevelable(id):
		for s in FLAT_STOPS:
			stops.append(s)
	else:
		var subdiv := 18
		for i in range(subdiv + 1):
			stops.append(float(i) / float(subdiv))

	var n := stops.size() - 1
	for iz in n:
		var v0 := stops[iz]
		var v1 := stops[iz + 1]
		for ix in n:
			var u0 := stops[ix]
			var u1 := stops[ix + 1]

			var h00 := _mesh_height_uv(id, u0, v0)
			var h10 := _mesh_height_uv(id, u1, v0)
			var h11 := _mesh_height_uv(id, u1, v1)
			var h01 := _mesh_height_uv(id, u0, v1)

			var p00 := Vector3((u0 - 0.5) * CELL, h00, (v0 - 0.5) * CELL)
			var p10 := Vector3((u1 - 0.5) * CELL, h10, (v0 - 0.5) * CELL)
			var p11 := Vector3((u1 - 0.5) * CELL, h11, (v1 - 0.5) * CELL)
			var p01 := Vector3((u0 - 0.5) * CELL, h01, (v1 - 0.5) * CELL)

			var n00 := _vertex_normal_uv(id, u0, v0)
			var n10 := _vertex_normal_uv(id, u1, v0)
			var n11 := _vertex_normal_uv(id, u1, v1)
			var n01 := _vertex_normal_uv(id, u0, v1)

			var part_g := 0.0
			var avg_h := (h00 + h10 + h11 + h01) * 0.25
			var avg_ny := (n00.y + n10.y + n11.y + n01.y) * 0.25
			if is_sculpted_cliff and (avg_ny < 0.78 or (avg_h > 0.04 and avg_h < 0.94)):
				if id == TILE_CLIFF_WATERFALL:
					# Entire waterfall cliff face uses part 4 so shader blends rock -> water smoothly!
					part_g = 4.0 / 255.0
				else:
					part_g = 1.0 / 255.0

			if part_g > 0.0:
				_emit_quad(
					st, p00, p10, p11, p01, n00, n10, n11, n01,
					Color(id_r, part_g, u0, clampf(h00, 0.0, 1.0)),
					Color(id_r, part_g, u1, clampf(h10, 0.0, 1.0)),
					Color(id_r, part_g, u1, clampf(h11, 0.0, 1.0)),
					Color(id_r, part_g, u0, clampf(h01, 0.0, 1.0))
				)
			else:
				_emit_quad(
					st, p00, p10, p11, p01, n00, n10, n11, n01,
					Color(id_r, 0.0, u0, v0),
					Color(id_r, 0.0, u1, v0),
					Color(id_r, 0.0, u1, v1),
					Color(id_r, 0.0, u0, v1)
				)

func _build_lily_pond_geometry(st: SurfaceTool, id: int) -> void:
	# Recessed calm pond surface
	_build_heightfield_geometry(st, id)
	var id_r := float(id) / 255.0
	var pg := 5.0 / 255.0
	var pad_y := WATER_SURFACE_Y + 0.015

	# 4 sculpted floating lily pads with V-notch cutouts + 2 lotus blossoms
	var pads := [
		{"pos": Vector2(-0.42, -0.34), "r": 0.28, "ang": 0.4, "flower": true},
		{"pos": Vector2(0.38, -0.22), "r": 0.24, "ang": 2.1, "flower": false},
		{"pos": Vector2(-0.18, 0.44), "r": 0.26, "ang": 4.0, "flower": false},
		{"pos": Vector2(0.46, 0.36), "r": 0.22, "ang": 5.2, "flower": true},
	]
	for pad in pads:
		var c2: Vector2 = pad["pos"]
		var r: float = pad["r"]
		var ang0: float = pad["ang"]
		var segs := 10
		var arc_span := TAU - 0.55 # Natural V-notch in lily pad
		var center_v := Vector3(c2.x, pad_y, c2.y)
		var c_mid := Color(id_r, pg, 0.0, 0.0)
		var c_rim := Color(id_r, pg, 0.0, 1.0)
		for i in segs:
			var a0 := ang0 + (float(i) / float(segs)) * arc_span
			var a1 := ang0 + (float(i + 1) / float(segs)) * arc_span
			var p1 := Vector3(c2.x + cos(a0) * r, pad_y + 0.008, c2.y + sin(a0) * r)
			var p2 := Vector3(c2.x + cos(a1) * r, pad_y + 0.008, c2.y + sin(a1) * r)
			st.set_normal(Vector3.UP)
			st.set_color(c_mid)
			st.add_vertex(center_v)
			st.set_normal(Vector3.UP)
			st.set_color(c_rim)
			st.add_vertex(p1)
			st.set_normal(Vector3.UP)
			st.set_color(c_rim)
			st.add_vertex(p2)

		if pad["flower"]:
			var petals := 6
			var pr := r * 0.48
			var fc := Vector3(c2.x, pad_y + 0.025, c2.y)
			var c_base := Color(id_r, pg, 0.5, 0.0)
			var c_tip := Color(id_r, pg, 0.5, 1.0)
			var c_gold := Color(id_r, pg, 1.0, 0.5)
			for p in petals:
				var pa := ang0 + float(p) * (TAU / float(petals))
				var pa_l := pa - 0.34
				var pa_r := pa + 0.34
				var tip := Vector3(c2.x + cos(pa) * pr, pad_y + 0.09, c2.y + sin(pa) * pr)
				var side_l := Vector3(c2.x + cos(pa_l) * pr * 0.55, pad_y + 0.045, c2.y + sin(pa_l) * pr * 0.55)
				var side_r := Vector3(c2.x + cos(pa_r) * pr * 0.55, pad_y + 0.045, c2.y + sin(pa_r) * pr * 0.55)
				var pn := Vector3(cos(pa) * 0.3, 0.95, sin(pa) * 0.3).normalized()
				_emit_quad(st, fc, side_l, tip, side_r, pn, pn, pn, pn, c_base, c_base, c_tip, c_base)
			# Small golden lotus heart
			var cr := pr * 0.25
			_emit_quad(st,
				Vector3(c2.x - cr, pad_y + 0.055, c2.y - cr), Vector3(c2.x + cr, pad_y + 0.055, c2.y - cr),
				Vector3(c2.x + cr, pad_y + 0.055, c2.y + cr), Vector3(c2.x - cr, pad_y + 0.055, c2.y + cr),
				Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, c_gold, c_gold, c_gold, c_gold)

func _build_half_terrace_geometry(st: SurfaceTool, id: int) -> void:
	# Flat +0.5m walkable auto-biome terrace top + crisp carved stone rim border
	var id_r := float(id) / 255.0
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var top_y := 0.5
	var inset := 0.08
	# Inner walkable auto-biome top (part 0)
	_emit_quad(st,
		Vector3(-hx + inset, top_y, -hz + inset), Vector3(hx - inset, top_y, -hz + inset),
		Vector3(hx - inset, top_y, hz - inset), Vector3(-hx + inset, top_y, hz - inset),
		Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP,
		Color(id_r, 0.0, 0.04, 0.04), Color(id_r, 0.0, 0.96, 0.04),
		Color(id_r, 0.0, 0.96, 0.96), Color(id_r, 0.0, 0.04, 0.96))
	# Stone coping lip around the 4 outer edges (part 2) with zero coplanar corner overlaps
	var lip_h := 0.10
	_add_box_part(st, Vector3(-hx, top_y - lip_h, -hz), Vector3(hx, top_y + 0.005, -hz + inset), id_r, 2, false, 61)
	_add_box_part(st, Vector3(-hx, top_y - lip_h, hz - inset), Vector3(hx, top_y + 0.005, hz), id_r, 2, false, 61)
	_add_box_part(st, Vector3(-hx, top_y - lip_h, -hz + inset), Vector3(-hx + inset, top_y + 0.005, hz - inset), id_r, 2, false, 49)
	_add_box_part(st, Vector3(hx - inset, top_y - lip_h, -hz + inset), Vector3(hx, top_y + 0.005, hz - inset), id_r, 2, false, 49)

func _build_stone_stairs_geometry(st: SurfaceTool, id: int) -> void:
	var id_r := float(id) / 255.0
	var steps := 5
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var curb_w := 0.20
	var pad := 0.004

	# 5 clean stone steps with ZERO internal coplanar faces:
	# - Each riser only spans from previous step top to this step top (no overlapping Z planes)
	# - Left/Right faces omitted (cleanly bounded by the curbs, zero coplanar X planes)
	# - Only the top step emits the full-height Back (-Z) face
	for s in steps:
		var v_back := float(steps - 1 - s) / float(steps)
		var v_front := float(steps - s) / float(steps)
		var z_back := (v_back - 0.5) * CELL
		var z_front := (v_front - 0.5) * CELL
		var y_prev := float(s) / float(steps)
		var y_top := float(s + 1) / float(steps)
		# Top tread + front riser only (face_mask: 1=Top, 4=Front)
		_add_box_part(st, Vector3(-hx + curb_w, y_prev, z_back), Vector3(hx - curb_w, y_top, z_front), id_r, 2, false, 1 | 4)

	# Full-height solid Back (-Z) wall behind top step (inset 2mm so stacked stairs never Z-fight)
	_add_box_part(st, Vector3(-hx + curb_w, 0.0, -hz + 0.002), Vector3(hx - curb_w, 1.0, -hz + 0.02), id_r, 2, false, 8)

	# Solid closed sloped stone curbs on West and East sides (inset 4mm from ±hx and 2mm from ±hz
	# so adjacent plateaus, _Cliffs, and stacked stairs never share a coplanar plane!)
	for side in [-1, 1]:
		var x0 := (-hx + pad) if side < 0 else (hx - curb_w)
		var x1 := (-hx + curb_w) if side < 0 else (hx - pad)
		_add_sloped_beam(st, x0, x1, -hz + 0.002, hz - 0.002, 0.0, 1.08, 0.0, 0.14, id_r, 2, true, true, false)

func _build_wood_stairs_geometry(st: SurfaceTool, id: int) -> void:
	var id_r := float(id) / 255.0
	var steps := 5
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var tread_hw := hx - 0.18

	# 5 thick timber stair treads (cleanly narrower than posts so zero coplanar faces)
	for s in steps:
		var v_back := float(steps - 1 - s) / float(steps)
		var v_front := float(steps - s) / float(steps)
		var z_back := (v_back - 0.5) * CELL
		var z_front := (v_front - 0.5) * CELL + 0.03
		var y_top := float(s + 1) / float(steps)
		_add_box_part(st, Vector3(-tread_hw, y_top - 0.09, z_back), Vector3(tread_hw, y_top, minf(hz - 0.004, z_front)), id_r, 3)

	# Twin solid sloped wooden stringers + 3D posts & 3D handrails (zero coplanar intersections)
	for side in [-1.0, 1.0]:
		var sx0: float = -hx + 0.04 if side < 0.0 else hx - 0.20
		var sx1: float = sx0 + 0.16
		_add_sloped_beam(st, sx0, sx1, -hz + 0.003, hz - 0.003, 0.0, 1.0, 0.0, 0.16, id_r, 3, true, true, false)

		var px: float = side * (hx - 0.11)
		# Posts extend slightly above handrails so handrail top never Z-fights with post top
		_add_box_part(st, Vector3(px - 0.05, 0.0, hz - 0.16), Vector3(px + 0.05, 0.68, hz - 0.06), id_r, 3, false)
		_add_box_part(st, Vector3(px - 0.05, 0.0, -0.05), Vector3(px + 0.05, 1.08, 0.05), id_r, 3, false)
		_add_box_part(st, Vector3(px - 0.05, 0.0, -hz + 0.06), Vector3(px + 0.05, 1.54, -hz + 0.16), id_r, 3, false)
		# Solid 3D sloped handrail (narrower than posts: ±0.038 vs ±0.05)
		_add_sloped_beam(st, px - 0.038, px + 0.038, -hz + 0.004, hz - 0.004, 1.38, 1.46, 0.54, 0.62, id_r, 3)

func _build_wood_bridge_geometry(st: SurfaceTool, id: int) -> void:
	# Pure 3D arched timber bridge (works over recessed water AND elevated gorges!)
	var id_r := float(id) / 255.0
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var planks := 9
	var deck_hw := hx * 0.80

	# Arched timber deck planks
	for i in planks:
		var v0 := float(i) / float(planks)
		var v1 := float(i + 1) / float(planks)
		var vm := (v0 + v1) * 0.5
		var arch_y := 0.02 + sin(vm * PI) * 0.18
		var z0 := (v0 - 0.5) * CELL + 0.015
		var z1 := (v1 - 0.5) * CELL - 0.015
		_add_box_part(st, Vector3(-deck_hw, arch_y - 0.06, z0), Vector3(deck_hw, arch_y + 0.03, z1), id_r, 3)

	# Twin underside longitudinal arched stringer beams + 6 vertical posts + solid 3D top & mid rails
	for sx in [-1.0, 1.0]:
		var px: float = sx * (deck_hw - 0.08)
		var beam_x: float = sx * (deck_hw - 0.22)

		for seg in 6:
			var v0 := float(seg) / 6.0
			var v1 := float(seg + 1) / 6.0
			var z0 := (v0 - 0.5) * CELL
			var z1 := (v1 - 0.5) * CELL
			var a0 := 0.02 + sin(v0 * PI) * 0.18
			var a1 := 0.02 + sin(v1 * PI) * 0.18
			var cb := (seg == 0)
			var cf := (seg == 5)
			# Underside longitudinal structural beam (no internal segment caps)
			_add_sloped_beam(st, beam_x - 0.07, beam_x + 0.07, z0, z1, a0 - 0.18, a0 - 0.065, a1 - 0.18, a1 - 0.065, id_r, 3, cb, cf)
			# Solid 3D top handrail
			_add_sloped_beam(st, px - 0.042, px + 0.042, z0, z1, a0 + 0.44, a0 + 0.52, a1 + 0.44, a1 + 0.52, id_r, 3, cb, cf)
			# Solid 3D mid-rail
			_add_sloped_beam(st, px - 0.03, px + 0.03, z0, z1, a0 + 0.22, a0 + 0.28, a1 + 0.22, a1 + 0.28, id_r, 3, cb, cf)

		# 3 sturdy vertical posts per side extending down as pilings into water/bank
		for zp in [-0.84, 0.0, 0.84]:
			var v_p: float = zp * 0.5 + 0.5
			var arch_y: float = 0.02 + sin(v_p * PI) * 0.18
			_add_box_part(
				st,
				Vector3(px - 0.06, -0.55, zp * hz - 0.06),
				Vector3(px + 0.06, arch_y + 0.58, zp * hz + 0.06),
				id_r, 3
			)

func _build_stone_bridge_geometry(st: SurfaceTool, id: int) -> void:
	# Arched masonry stone bridge with solid curved arch spandrels & stone parapets (zero Z-fighting)
	var id_r := float(id) / 255.0
	var hx := CELL * 0.5
	var deck_hw := hx * 0.86
	var parapet_w := 0.18
	var segs := 8

	for seg in segs:
		var v0 := float(seg) / float(segs)
		var v1 := float(seg + 1) / float(segs)
		var z0 := (v0 - 0.5) * CELL
		var z1 := (v1 - 0.5) * CELL
		var top0 := 0.02 + sin(v0 * PI) * 0.22
		var top1 := 0.02 + sin(v1 * PI) * 0.22
		var arch0 := -0.45 + pow(sin(v0 * PI), 0.72) * 0.52
		var arch1 := -0.45 + pow(sin(v1 * PI), 0.72) * 0.52
		var cb := (seg == 0)
		var cf := (seg == segs - 1)
		# Main arched deck & vault body (no internal segment caps)
		_add_sloped_beam(st, -deck_hw, deck_hw, z0, z1, arch0, top0, arch1, top1, id_r, 2, cb, cf, true)
		# Solid stone side parapets (cleanly seated on top0, inset 3mm from outer deck edge)
		_add_sloped_beam(st, -deck_hw + 0.003, -deck_hw + parapet_w, z0, z1, top0, top0 + 0.36, top1, top1 + 0.36, id_r, 2, cb, cf, false)
		_add_sloped_beam(st, deck_hw - parapet_w, deck_hw - 0.003, z0, z1, top0, top0 + 0.36, top1, top1 + 0.36, id_r, 2, cb, cf, false)
		# Wider coping capstone cleanly seated on top of parapet (top0 + 0.36 .. top0 + 0.43)
		_add_sloped_beam(st, -deck_hw - 0.02, -deck_hw + parapet_w + 0.02, z0, z1, top0 + 0.36, top0 + 0.43, top1 + 0.36, top1 + 0.43, id_r, 2, cb, cf, true)
		_add_sloped_beam(st, deck_hw - parapet_w - 0.02, deck_hw + 0.02, z0, z1, top0 + 0.36, top0 + 0.43, top1 + 0.36, top1 + 0.43, id_r, 2, cb, cf, true)

func _build_wood_dock_geometry(st: SurfaceTool, id: int) -> void:
	# Tiling weathered timber pier/dock deck (+0.06m) on wooden pilings
	var id_r := float(id) / 255.0
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var planks := 8
	for i in planks:
		var v0 := float(i) / float(planks)
		var v1 := float(i + 1) / float(planks)
		var z0 := (v0 - 0.5) * CELL + 0.012
		var z1 := (v1 - 0.5) * CELL - 0.012
		_add_box_part(st, Vector3(-hx + 0.02, -0.02, z0), Vector3(hx - 0.02, 0.06, z1), id_r, 3)

	# Underside joists (top cleanly below plank underside at -0.024)
	for sx in [-0.72, 0.0, 0.72]:
		_add_box_part(st, Vector3(sx - 0.06, -0.16, -hz + 0.04), Vector3(sx + 0.06, -0.024, hz - 0.04), id_r, 3)

	# 4 corner timber pilings / mooring bollards
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var px: float = sx * (hx - 0.14)
			var pz: float = sz * (hz - 0.14)
			_add_box_part(st, Vector3(px - 0.075, -0.68, pz - 0.075), Vector3(px + 0.075, 0.24, pz + 0.075), id_r, 3)

func _build_stone_wall_geometry(st: SurfaceTool, id: int, is_corner: bool) -> void:
	# Walkable auto-biome ground underneath (bevelable flat base)
	_build_heightfield_geometry(st, id)
	var id_r := float(id) / 255.0
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var wall_t := 0.34
	var wall_h := 0.62

	# Main stone wall along North edge (-Z) — omit bottom & top faces (covered by ground & coping)
	var n_x0 := (-hx + wall_t + 0.04) if is_corner else (-hx + 0.002)
	_add_box_part(st, Vector3(n_x0, 0.0, -hz + 0.002), Vector3(hx - 0.002, wall_h, -hz + wall_t), id_r, 2, false, 60)
	# Overhanging carved stone coping capstone
	_add_box_part(st, Vector3(n_x0, wall_h, -hz - 0.025), Vector3(hx - 0.002, wall_h + 0.09, -hz + wall_t + 0.03), id_r, 2, true)

	if is_corner:
		# Matching West-edge wall (-X) cleanly meeting the corner pillar (zero coplanar overlap)
		_add_box_part(st, Vector3(-hx + 0.002, 0.0, -hz + wall_t + 0.04), Vector3(-hx + wall_t, wall_h, hz - 0.002), id_r, 2, false, 60)
		_add_box_part(st, Vector3(-hx - 0.025, wall_h, -hz + wall_t + 0.04), Vector3(-hx + wall_t + 0.03, wall_h + 0.09, hz - 0.002), id_r, 2, true)
		# Corner stone pillar accent wrapping the L-junction
		_add_box_part(st, Vector3(-hx - 0.03, 0.0, -hz - 0.03), Vector3(-hx + wall_t + 0.05, wall_h + 0.18, -hz + wall_t + 0.05), id_r, 2, false)

func _build_wood_fence_geometry(st: SurfaceTool, id: int) -> void:
	# Walkable auto-biome ground underneath
	_build_heightfield_geometry(st, id)
	var id_r := float(id) / 255.0
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var fz := -hz + 0.16

	# 3 sturdy vertical wooden fence posts along North edge (omit bottom at y=0)
	for px in [-hx + 0.14, 0.0, hx - 0.14]:
		_add_box_part(st, Vector3(px - 0.065, 0.0, fz - 0.065), Vector3(px + 0.065, 0.68, fz + 0.065), id_r, 3, false)
	# Twin horizontal wooden fence rails (inset 2mm from ±hx so tiled fences don't Z-fight at ends)
	_add_box_part(st, Vector3(-hx + 0.002, 0.18, fz - 0.035), Vector3(hx - 0.002, 0.27, fz + 0.035), id_r, 3)
	_add_box_part(st, Vector3(-hx + 0.002, 0.46, fz - 0.035), Vector3(hx - 0.002, 0.56, fz + 0.035), id_r, 3)

# --- Group 7: House & Cottage Building Tile Geometry ---

func _add_house_floor_slab(st: SurfaceTool, id_r: float) -> void:
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	# Warm timber floor deck (y = -0.06..0.02)
	_add_box_part(st, Vector3(-hx + 0.001, -0.06, -hz + 0.001), Vector3(hx - 0.001, 0.02, hz - 0.001), id_r, 3, true)

func _build_house_floor_geometry(st: SurfaceTool, id: int) -> void:
	var id_r := float(id) / 255.0
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	_add_house_floor_slab(st, id_r)
	# Subtle stone foundation sub-skirt underneath so porches/floors sit solidly on ground
	_add_box_part(st, Vector3(-hx + 0.01, -0.18, -hz + 0.01), Vector3(hx - 0.01, -0.062, hz - 0.01), id_r, 2, false)

func _add_half_timber_wall_segment(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, id_r: float, is_stone: bool) -> void:
	# 2.0m-tall wall segment along X with stone plinth, plaster/stone body, and dark oak framing
	var wall_h := 2.0
	var plinth_h := 0.36
	# Stone foundation plinth
	_add_box_part(st, Vector3(x0, 0.0, z0 - 0.015), Vector3(x1, plinth_h, z1 + 0.015), id_r, 2, false)
	if is_stone:
		_add_box_part(st, Vector3(x0, plinth_h, z0), Vector3(x1, wall_h - 0.10, z1), id_r, 2, false)
		# Top stone cornice
		_add_box_part(st, Vector3(x0, wall_h - 0.10, z0 - 0.02), Vector3(x1, wall_h, z1 + 0.02), id_r, 2, true)
	else:
		# Main cream plaster wall
		_add_box_part(st, Vector3(x0, plinth_h, z0), Vector3(x1, wall_h, z1), id_r, 7, false)
		# Dark oak top beam, mid belt beam, and vertical posts
		var pad := 0.018
		_add_box_part(st, Vector3(x0, wall_h - 0.14, z0 - pad), Vector3(x1, wall_h + 0.01, z1 + pad), id_r, 10, true)
		_add_box_part(st, Vector3(x0, 1.02, z0 - pad), Vector3(x1, 1.13, z1 + pad), id_r, 10, true)
		_add_box_part(st, Vector3(x0, plinth_h - 0.02, z0 - pad), Vector3(x1, plinth_h + 0.08, z1 + pad), id_r, 10, true)
		# Left, center, and right vertical oak timber posts (4mm proud of horizontal beams to prevent Z-fighting)
		var vpad := pad + 0.004
		var mid_x := (x0 + x1) * 0.5
		_add_box_part(st, Vector3(x0 + 0.002, plinth_h, z0 - vpad), Vector3(minf(x0 + 0.13, x1), wall_h + 0.012, z1 + vpad), id_r, 10, false)
		_add_box_part(st, Vector3(maxf(x1 - 0.13, x0), plinth_h, z0 - vpad), Vector3(x1 - 0.002, wall_h + 0.012, z1 + vpad), id_r, 10, false)
		if x1 - x0 > 1.1:
			_add_box_part(st, Vector3(mid_x - 0.06, plinth_h, z0 - vpad), Vector3(mid_x + 0.06, wall_h + 0.012, z1 + vpad), id_r, 10, false)

func _add_half_timber_wall_z(st: SurfaceTool, z0: float, z1: float, x0: float, x1: float, id_r: float) -> void:
	# 2.0m-tall West-edge half-timber wall running along Z
	var wall_h := 2.0
	var plinth_h := 0.36
	var pad := 0.018
	_add_box_part(st, Vector3(x0 - 0.015, 0.0, z0), Vector3(x1 + 0.015, plinth_h, z1), id_r, 2, false)
	_add_box_part(st, Vector3(x0, plinth_h, z0), Vector3(x1, wall_h, z1), id_r, 7, false)
	_add_box_part(st, Vector3(x0 - pad, wall_h - 0.14, z0), Vector3(x1 + pad, wall_h + 0.01, z1), id_r, 10, true)
	_add_box_part(st, Vector3(x0 - pad, 1.02, z0), Vector3(x1 + pad, 1.13, z1), id_r, 10, true)
	_add_box_part(st, Vector3(x0 - pad, plinth_h - 0.02, z0), Vector3(x1 + pad, plinth_h + 0.08, z1), id_r, 10, true)
	var vpad := pad + 0.004
	var mid_z := (z0 + z1) * 0.5
	_add_box_part(st, Vector3(x0 - vpad, plinth_h, maxf(z1 - 0.13, z0)), Vector3(x1 + vpad, wall_h + 0.012, z1 - 0.002), id_r, 10, false)
	if z1 - z0 > 1.1:
		_add_box_part(st, Vector3(x0 - vpad, plinth_h, mid_z - 0.06), Vector3(x1 + vpad, wall_h + 0.012, mid_z + 0.06), id_r, 10, false)

func _build_house_wall_geometry(st: SurfaceTool, id: int, is_corner: bool, is_stone: bool) -> void:
	var id_r := float(id) / 255.0
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var wt := 0.26
	_add_house_floor_slab(st, id_r)

	var n_x0 := (-hx + wt) if is_corner else (-hx + 0.002)
	_add_half_timber_wall_segment(st, n_x0, hx - 0.002, -hz + 0.002, -hz + wt, id_r, is_stone)

	if is_corner:
		_add_half_timber_wall_z(st, -hz + wt, hz - 0.002, -hx + 0.002, -hx + wt, id_r)
		# Heavy corner oak post & stone plinth wrapping the L-junction cleanly
		_add_box_part(st, Vector3(-hx - 0.02, 0.0, -hz - 0.02), Vector3(-hx + wt + 0.02, 0.38, -hz + wt + 0.02), id_r, 2, false)
		_add_box_part(st, Vector3(-hx - 0.025, 0.36, -hz - 0.025), Vector3(-hx + wt + 0.025, 2.02, -hz + wt + 0.025), id_r, 10, true)

func _build_house_window_geometry(st: SurfaceTool, id: int) -> void:
	var id_r := float(id) / 255.0
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var wt := 0.26
	var z0 := -hz + 0.002
	var z1 := -hz + wt
	var pad := 0.018
	var win_hw := 0.46
	var win_bot := 0.84
	var win_top := 1.62
	_add_house_floor_slab(st, id_r)

	# Full-width stone foundation plinth
	_add_box_part(st, Vector3(-hx + 0.002, 0.0, z0 - 0.015), Vector3(hx - 0.002, 0.36, z1 + 0.015), id_r, 2, false)
	# Lower plaster panel under window & upper plaster header above window
	_add_box_part(st, Vector3(-win_hw, 0.36, z0), Vector3(win_hw, win_bot, z1), id_r, 7, false)
	_add_box_part(st, Vector3(-win_hw, win_top, z0), Vector3(win_hw, 2.0, z1), id_r, 7, false)
	# Left and right plaster piers flanking the window
	_add_box_part(st, Vector3(-hx + 0.002, 0.36, z0), Vector3(-win_hw, 2.0, z1), id_r, 7, false)
	_add_box_part(st, Vector3(win_hw, 0.36, z0), Vector3(hx - 0.002, 2.0, z1), id_r, 7, false)

	# Dark oak timber framing (top beam, bottom beam, corner posts)
	var vpad := pad + 0.004
	_add_box_part(st, Vector3(-hx + 0.002, 1.86, z0 - pad), Vector3(hx - 0.002, 2.01, z1 + pad), id_r, 10, true)
	_add_box_part(st, Vector3(-hx + 0.002, 0.34, z0 - pad), Vector3(hx - 0.002, 0.44, z1 + pad), id_r, 10, true)
	_add_box_part(st, Vector3(-hx + 0.002, 0.36, z0 - vpad), Vector3(-hx + 0.13, 2.012, z1 + vpad), id_r, 10, false)
	_add_box_part(st, Vector3(hx - 0.13, 0.36, z0 - vpad), Vector3(hx - 0.002, 2.012, z1 + vpad), id_r, 10, false)

	# Recessed warm glowing glass pane (part 9)
	var mid_z := (z0 + z1) * 0.5
	_add_box_part(st, Vector3(-win_hw + 0.04, win_bot + 0.03, mid_z - 0.03), Vector3(win_hw - 0.04, win_top - 0.03, mid_z + 0.03), id_r, 9, false)

	# Window frame, cross mullions & protruding windowsill ledge
	_add_box_part(st, Vector3(-win_hw - 0.06, win_bot - 0.06, z0 - 0.08), Vector3(win_hw + 0.06, win_bot + 0.04, z1 + 0.06), id_r, 10, true)
	_add_box_part(st, Vector3(-win_hw - 0.04, win_top - 0.04, z0 - 0.04), Vector3(win_hw + 0.04, win_top + 0.05, z1 + 0.04), id_r, 10, true)
	_add_box_part(st, Vector3(-win_hw - 0.04, win_bot, z0 - 0.03), Vector3(-win_hw + 0.05, win_top, z1 + 0.03), id_r, 10, false)
	_add_box_part(st, Vector3(win_hw - 0.05, win_bot, z0 - 0.03), Vector3(win_hw + 0.04, win_top, z1 + 0.03), id_r, 10, false)
	# Cross mullions
	_add_box_part(st, Vector3(-0.025, win_bot, mid_z - 0.045), Vector3(0.025, win_top, mid_z + 0.045), id_r, 10, false)
	var mid_y := (win_bot + win_top) * 0.5
	_add_box_part(st, Vector3(-win_hw, mid_y - 0.025, mid_z - 0.045), Vector3(win_hw, mid_y + 0.025, mid_z + 0.045), id_r, 10, false)
	# Decorative timber shutters on outside (-Z)
	_add_box_part(st, Vector3(-win_hw - 0.28, win_bot + 0.02, z0 - 0.055), Vector3(-win_hw - 0.05, win_top - 0.02, z0 - 0.005), id_r, 3, true)
	_add_box_part(st, Vector3(win_hw + 0.05, win_bot + 0.02, z0 - 0.055), Vector3(win_hw + 0.28, win_top - 0.02, z0 - 0.005), id_r, 3, true)

func _build_house_door_geometry(st: SurfaceTool, id: int, is_open: bool) -> void:
	var id_r := float(id) / 255.0
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var wt := 0.26
	var z0 := -hz + 0.002
	var z1 := -hz + wt
	var pad := 0.018
	var door_hw := 0.50
	var door_h := 1.72
	_add_house_floor_slab(st, id_r)

	# Left & right wall piers flanking the 1.0m-wide doorway
	_add_box_part(st, Vector3(-hx + 0.002, 0.0, z0 - 0.015), Vector3(-door_hw, 0.36, z1 + 0.015), id_r, 2, false)
	_add_box_part(st, Vector3(door_hw, 0.0, z0 - 0.015), Vector3(hx - 0.002, 0.36, z1 + 0.015), id_r, 2, false)
	_add_box_part(st, Vector3(-hx + 0.002, 0.36, z0), Vector3(-door_hw, 2.0, z1), id_r, 7, false)
	_add_box_part(st, Vector3(door_hw, 0.36, z0), Vector3(hx - 0.002, 2.0, z1), id_r, 7, false)
	# Upper wall lintel over doorway
	_add_box_part(st, Vector3(-door_hw, door_h, z0), Vector3(door_hw, 2.0, z1), id_r, 7, false)

	# Heavy dark oak door frame & wall beams
	_add_box_part(st, Vector3(-hx + 0.002, 1.86, z0 - pad), Vector3(hx - 0.002, 2.01, z1 + pad), id_r, 10, true)
	_add_box_part(st, Vector3(-door_hw - 0.06, door_h - 0.04, z0 - 0.04), Vector3(door_hw + 0.06, door_h + 0.08, z1 + 0.04), id_r, 10, true)
	_add_box_part(st, Vector3(-door_hw - 0.05, 0.0, z0 - 0.03), Vector3(-door_hw + 0.04, door_h, z1 + 0.03), id_r, 10, false)
	_add_box_part(st, Vector3(door_hw - 0.04, 0.0, z0 - 0.03), Vector3(door_hw + 0.05, door_h, z1 + 0.03), id_r, 10, false)
	# Outer corner posts
	var vpad := pad + 0.004
	_add_box_part(st, Vector3(-hx + 0.002, 0.36, z0 - vpad), Vector3(-hx + 0.13, 2.012, z1 + vpad), id_r, 10, false)
	_add_box_part(st, Vector3(hx - 0.13, 0.36, z0 - vpad), Vector3(hx - 0.002, 2.012, z1 + vpad), id_r, 10, false)
	# Stone doorstep threshold
	_add_box_part(st, Vector3(-door_hw - 0.10, 0.0, z0 - 0.16), Vector3(door_hw + 0.10, 0.06, z1 + 0.04), id_r, 2, false)

	if is_open:
		# Cozy wooden door leaf swung open inward along the left jamb (+Z into the room)
		_add_box_part(st, Vector3(-door_hw + 0.04, 0.06, z1 - 0.02), Vector3(-door_hw + 0.12, door_h - 0.06, z1 + 0.78), id_r, 3, true)
		_add_box_part(st, Vector3(-door_hw + 0.03, 0.42, z1 + 0.02), Vector3(-door_hw + 0.13, 0.50, z1 + 0.74), id_r, 10, true)
		_add_box_part(st, Vector3(-door_hw + 0.03, 1.24, z1 + 0.02), Vector3(-door_hw + 0.13, 1.32, z1 + 0.74), id_r, 10, true)
	else:
		# Closed recessed paneled cottage door with glowing upper window & timber crossbars
		var mid_z := (z0 + z1) * 0.5
		_add_box_part(st, Vector3(-door_hw + 0.04, 0.06, mid_z - 0.05), Vector3(door_hw - 0.04, door_h - 0.04, mid_z + 0.05), id_r, 3, false)
		_add_box_part(st, Vector3(-door_hw + 0.08, 0.40, mid_z - 0.068), Vector3(door_hw - 0.08, 0.49, mid_z + 0.068), id_r, 10, true)
		_add_box_part(st, Vector3(-door_hw + 0.08, 1.06, mid_z - 0.068), Vector3(door_hw - 0.08, 1.15, mid_z + 0.068), id_r, 10, true)
		# Small warm glowing cottage door window
		_add_box_part(st, Vector3(-0.20, 1.22, mid_z - 0.06), Vector3(0.20, 1.54, mid_z + 0.06), id_r, 9, false)
		# Door handle
		_add_box_part(st, Vector3(0.26, 0.86, z0 - 0.02), Vector3(0.35, 0.94, z1 + 0.02), id_r, 2, true)

func _build_house_pillar_geometry(st: SurfaceTool, id: int) -> void:
	var id_r := float(id) / 255.0
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	_add_house_floor_slab(st, id_r)
	# Sturdy NW porch pillar with stone plinth base and flared timber capital
	var px := -hx + 0.18
	var pz := -hz + 0.18
	_add_box_part(st, Vector3(px - 0.15, 0.0, pz - 0.15), Vector3(px + 0.15, 0.32, pz + 0.15), id_r, 2, false)
	_add_box_part(st, Vector3(px - 0.11, 0.32, pz - 0.11), Vector3(px + 0.11, 1.88, pz + 0.11), id_r, 10, false)
	_add_box_part(st, Vector3(px - 0.17, 1.86, pz - 0.17), Vector3(px + 0.17, 2.01, pz + 0.17), id_r, 10, true)

func _build_house_roof_slope_geometry(st: SurfaceTool, id: int, roof_part: int) -> void:
	# Pitched shingled roof rising from South eaves (+Z, y=-0.09 with overhang) to North ridge (-Z, y=1.0)
	var id_r := float(id) / 255.0
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var ov := 0.18
	var thick := 0.14
	var z_top := -hz
	var z_bot := hz + ov
	var y_top := 1.0
	var y_bot := -0.09
	_add_sloped_beam(st, -hx, hx, z_top, z_bot, y_top - thick, y_top, y_bot - thick, y_bot, id_r, roof_part, true, true, true)
	# Dark oak eave fascia trim tucked cleanly under the South overhang
	_add_box_part(st, Vector3(-hx, y_bot - thick - 0.04, z_bot - 0.08), Vector3(hx, y_bot - 0.05, z_bot + 0.005), id_r, 10, true)

func _emit_tri(
	st: SurfaceTool,
	p0: Vector3, p1: Vector3, p2: Vector3,
	c0: Color, c1: Color, c2: Color
) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP
	st.set_normal(n)
	st.set_color(c0)
	st.add_vertex(p0)
	st.set_normal(n)
	st.set_color(c1)
	st.add_vertex(p1)
	st.set_normal(n)
	st.set_color(c2)
	st.add_vertex(p2)

func _build_house_roof_outer_geometry(st: SurfaceTool, id: int, roof_part: int) -> void:
	# Hip roof outer corner: peak at NW (-hx, 1.0, -hz), eaves along South (+hz+ov) and East (+hx+ov)
	var id_r := float(id) / 255.0
	var pg := float(roof_part) / 255.0
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var ov := 0.18
	var y_top := 1.0
	var y_bot := -0.09
	var thick := 0.14

	var p_nw := Vector3(-hx, y_top, -hz)
	var p_ne := Vector3(hx + ov, y_bot, -hz)
	var p_sw := Vector3(-hx, y_bot, hz + ov)
	var p_se := Vector3(hx + ov, y_bot, hz + ov)

	var c_top := Color(id_r, pg, 0.0, 1.0)
	var c_l := Color(id_r, pg, 0.0, 0.0)
	var c_r := Color(id_r, pg, 1.0, 0.0)
	var c_m := Color(id_r, pg, 1.0, 0.0)

	# South hip slope (NW -> SE -> SW) & East hip slope (NW -> NE -> SE)
	_emit_tri(st, p_nw, p_se, p_sw, c_top, c_r, c_l)
	_emit_tri(st, p_nw, p_ne, p_se, c_top, c_l, c_m)
	# Underside soffit faces
	var off := Vector3(0.0, -thick, 0.0)
	_emit_tri(st, p_nw + off, p_sw + off, p_se + off, c_top, c_l, c_r)
	_emit_tri(st, p_nw + off, p_se + off, p_ne + off, c_top, c_m, c_l)
	# Dark oak eave fascia trim tucked cleanly under South & East overhangs
	_add_box_part(st, Vector3(-hx, y_bot - thick - 0.04, hz + ov - 0.08), Vector3(hx + ov, y_bot - 0.05, hz + ov + 0.005), id_r, 10, true)
	_add_box_part(st, Vector3(hx + ov - 0.08, y_bot - thick - 0.04, -hz), Vector3(hx + ov + 0.005, y_bot - 0.05, hz + ov), id_r, 10, true)

func _build_house_roof_inner_geometry(st: SurfaceTool, id: int, roof_part: int) -> void:
	# Valley / inner L-corner roof: high (y=1.0) along North (-Z) and West (-X) edges, dipping to SE (+hx, +hz)
	var id_r := float(id) / 255.0
	var pg := float(roof_part) / 255.0
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var y_top := 1.0
	var y_bot := -0.09
	var thick := 0.14

	var p_nw := Vector3(-hx, y_top, -hz)
	var p_ne := Vector3(hx, y_top, -hz)
	var p_sw := Vector3(-hx, y_top, hz)
	var p_se := Vector3(hx, y_bot, hz)

	var c_nw := Color(id_r, pg, 0.0, 1.0)
	var c_ne := Color(id_r, pg, 1.0, 1.0)
	var c_sw := Color(id_r, pg, 0.0, 1.0)
	var c_se := Color(id_r, pg, 1.0, 0.0)

	# North-facing valley plane & West-facing valley plane
	_emit_tri(st, p_nw, p_ne, p_se, c_nw, c_ne, c_se)
	_emit_tri(st, p_nw, p_se, p_sw, c_nw, c_se, c_sw)
	var off := Vector3(0.0, -thick, 0.0)
	_emit_tri(st, p_nw + off, p_se + off, p_ne + off, c_nw, c_se, c_ne)
	_emit_tri(st, p_nw + off, p_sw + off, p_se + off, c_nw, c_sw, c_se)

func _build_house_roof_ridge_geometry(st: SurfaceTool, id: int, roof_part: int) -> void:
	# Full A-frame double-pitched roof rising from both North & South eaves to central ridge at z=0
	var id_r := float(id) / 255.0
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var ov := 0.16
	var thick := 0.14
	var y_top := 1.0
	var y_bot := -0.08
	# South slope (z = 0 -> +hz+ov)
	_add_sloped_beam(st, -hx, hx, 0.0, hz + ov, y_top - thick, y_top, y_bot - thick, y_bot, id_r, roof_part, false, true, true)
	# North slope (z = -hz-ov -> 0)
	_add_sloped_beam(st, -hx, hx, -hz - ov, 0.0, y_bot - thick, y_bot, y_top - thick, y_top, id_r, roof_part, true, false, true)
	# Dark oak ridge cap beam along the crest
	_add_box_part(st, Vector3(-hx, y_top - 0.04, -0.09), Vector3(hx, y_top + 0.09, 0.09), id_r, 10, true)

func _build_house_gable_geometry(st: SurfaceTool, id: int) -> void:
	# Triangular half-timber plaster gable end along North (-Z) edge (y = 0..1.0) with cute attic window!
	var id_r := float(id) / 255.0
	var pg := 7.0 / 255.0
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var z0 := -hz + 0.01
	var z1 := -hz + 0.25
	var c0 := Color(id_r, pg, 0.0, 0.0)
	var c1 := Color(id_r, pg, 1.0, 0.0)
	var ct := Color(id_r, pg, 0.5, 1.0)

	# Front (+Z) & Back (-Z) triangular gable plaster faces
	_emit_tri(st, Vector3(-hx, 0.0, z1), Vector3(hx, 0.0, z1), Vector3(0.0, 1.0, z1), c0, c1, ct)
	_emit_tri(st, Vector3(hx, 0.0, z0), Vector3(-hx, 0.0, z0), Vector3(0.0, 1.0, z0), c1, c0, ct)
	# Base timber beam
	_add_box_part(st, Vector3(-hx, -0.02, z0 - 0.02), Vector3(hx, 0.10, z1 + 0.02), id_r, 10, true)
	# Center vertical king-post & cute small glowing attic window
	_add_box_part(st, Vector3(-0.055, 0.08, z0 - 0.015), Vector3(0.055, 0.96, z1 + 0.015), id_r, 10, false)
	_add_box_part(st, Vector3(-0.22, 0.24, z0 - 0.025), Vector3(0.22, 0.62, z1 + 0.025), id_r, 10, true)
	_add_box_part(st, Vector3(-0.16, 0.30, z0 - 0.032), Vector3(0.16, 0.56, z1 + 0.032), id_r, 9, false)
	# Sloped dark oak bargeboard rafters framing the two triangle sides
	for s_idx in 8:
		var t0 := float(s_idx) / 8.0
		var t1 := float(s_idx + 1) / 8.0
		var xm := lerpf(-hx, 0.0, (t0 + t1) * 0.5)
		var ym := lerpf(0.0, 1.0, (t0 + t1) * 0.5)
		_add_box_part(st, Vector3(xm - 0.09, ym - 0.07, z0 - 0.04), Vector3(xm + 0.09, ym + 0.07, z1 + 0.04), id_r, 10, true)
		_add_box_part(st, Vector3(-xm - 0.09, ym - 0.07, z0 - 0.04), Vector3(-xm + 0.09, ym + 0.07, z1 + 0.04), id_r, 10, true)

func _build_house_chimney_geometry(st: SurfaceTool, id: int) -> void:
	# Cozy brick cottage chimney stack with carved stone crown & terracotta pot
	var id_r := float(id) / 255.0
	var hw := 0.34
	# Main brick shaft (extends down -1.0m so it embeds cleanly into sloped roofs at y=2 or y=3!)
	_add_box_part(st, Vector3(-hw, -1.0, -hw), Vector3(hw, 1.38, hw), id_r, 11, false)
	# Carved stone corbel crown
	_add_box_part(st, Vector3(-hw - 0.07, 1.34, -hw - 0.07), Vector3(hw + 0.07, 1.48, hw + 0.07), id_r, 2, true)
	# Terracotta chimney pot on top
	_add_box_part(st, Vector3(-0.18, 1.48, -0.18), Vector3(0.18, 1.72, 0.18), id_r, 8, false)
	_add_box_part(st, Vector3(-0.21, 1.66, -0.21), Vector3(0.21, 1.74, 0.21), id_r, 8, true)

# --- Materials ---

func _make_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER_PATH)
	var dummy := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	dummy.fill(Color(1.0, 0.0, 0.0, 0.0))
	_id_tex = ImageTexture.create_from_image(dummy)
	mat.set_shader_parameter("terrain_ids", _id_tex)
	mat.set_shader_parameter("tex_grass", _load_tex(TEX_PATHS[0]))
	mat.set_shader_parameter("tex_forest", _load_tex(TEX_PATHS[1]))
	mat.set_shader_parameter("tex_cobble", _load_tex(TEX_PATHS[2]))
	mat.set_shader_parameter("tex_rock_albedo", _load_tex(ROCK_TEX_PATH))
	mat.set_shader_parameter("tex_rock_normal", _load_tex(ROCK_NORM_PATH))
	mat.set_shader_parameter("tex_rock_roughness", _load_tex(ROCK_ROUGH_PATH))
	mat.set_shader_parameter("tex_leaf_atlas", _load_tex(LEAF_TEX_PATH))
	mat.set_shader_parameter("map_origin", Vector2.ZERO)
	mat.set_shader_parameter("cell_size", CELL)
	mat.set_shader_parameter("elevation_step", cell_size.y)
	mat.set_shader_parameter("uv_scale", 1.0 / texture_world_size)
	mat.set_shader_parameter("blend_width", blend_width)
	mat.set_shader_parameter("bevel_radius", bevel_radius)
	mat.set_shader_parameter("cliff_uv_scale", cliff_uv_scale)
	return mat

func _apply_material_params() -> void:
	if _material != null:
		_material.set_shader_parameter("uv_scale", 1.0 / texture_world_size)
		_material.set_shader_parameter("blend_width", blend_width)
		_material.set_shader_parameter("bevel_radius", bevel_radius)
		_material.set_shader_parameter("cliff_uv_scale", cliff_uv_scale)
		_material.set_shader_parameter("tex_leaf_atlas", _load_tex(LEAF_TEX_PATH))
	if _cliff_material != null:
		_cliff_material.set_shader_parameter("uv_scale", cliff_uv_scale)

func _load_tex(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	if path == LEAF_TEX_PATH:
		# The repo ignores .import files, so build the mip chain explicitly;
		# the atlas is sampled on a 3D ground plane and would shimmer without it.
		if _leaf_tex != null:
			return _leaf_tex
		var src := load(path) as Texture2D
		if src == null:
			return null
		var img := src.get_image()
		if img != null:
			if not img.has_mipmaps():
				img.generate_mipmaps()
			_leaf_tex = ImageTexture.create_from_image(img)
		else:
			_leaf_tex = src
		return _leaf_tex
	return load(path)

# --- Palette Preview Icon Generator ---

const PREVIEW_GRASS := Color(0.38, 0.63, 0.30)
const PREVIEW_FOREST := Color(0.38, 0.25, 0.14)
const PREVIEW_COBBLE := Color(0.73, 0.70, 0.64)
const PREVIEW_FLAGSTONE := Color(0.62, 0.65, 0.64)
const PREVIEW_BRICK := Color(0.68, 0.34, 0.22)
const PREVIEW_DIRT := Color(0.62, 0.45, 0.28)
const PREVIEW_SAND := Color(0.88, 0.79, 0.56)
const PREVIEW_GRAVEL := Color(0.56, 0.58, 0.62)
const PREVIEW_MUD := Color(0.30, 0.24, 0.19)
const PREVIEW_DARK_MOSS := Color(0.18, 0.42, 0.28)
const PREVIEW_FARMLAND := Color(0.34, 0.21, 0.12)
const PREVIEW_AUTUMN := Color(0.80, 0.42, 0.16)
const PREVIEW_RED_CLAY := Color(0.76, 0.38, 0.24)
const PREVIEW_SNOW := Color(0.89, 0.94, 0.99)
const PREVIEW_WATER := Color(0.14, 0.58, 0.68)
const PREVIEW_DEEP_WATER := Color(0.06, 0.28, 0.48)
const PREVIEW_ROCK := Color(0.45, 0.43, 0.40)
const PREVIEW_WOOD := Color(0.52, 0.33, 0.17)
const PREVIEW_PLASTER := Color(0.93, 0.90, 0.82)
const PREVIEW_TIMBER := Color(0.30, 0.19, 0.11)
const PREVIEW_ROOF_RED := Color(0.72, 0.29, 0.19)
const PREVIEW_ROOF_SLATE := Color(0.30, 0.36, 0.46)
const PREVIEW_GLASS := Color(0.96, 0.84, 0.48)

func _biome_rim_tint(id: int) -> Color:
	match id:
		TERRAIN_SNOW, TILE_SNOW_SLOPE: return Color(0.90, 0.95, 1.0, 1.0)
		TERRAIN_SAND, TILE_SAND_SLOPE, TILE_SAND_DIAG, TILE_SAND_CORNER: return Color(0.88, 0.79, 0.56, 1.0)
		TERRAIN_RED_CLAY: return Color(0.78, 0.40, 0.24, 1.0)
		TERRAIN_AUTUMN: return Color(0.82, 0.46, 0.18, 1.0)
		TERRAIN_DARK_MOSS: return Color(0.20, 0.44, 0.28, 1.0)
		TERRAIN_FOREST, TILE_FOREST_SLOPE: return Color(0.34, 0.32, 0.18, 1.0)
		TERRAIN_DIRT, TILE_DIRT_SLOPE, TERRAIN_FARMLAND: return Color(0.54, 0.38, 0.24, 1.0)
		TERRAIN_COBBLE, TERRAIN_FLAGSTONE, TILE_COBBLE_SLOPE: return Color(0.62, 0.62, 0.58, 1.0)
		TERRAIN_BRICK: return Color(0.66, 0.34, 0.22, 1.0)
		TERRAIN_GRAVEL, TILE_ROCKY_RAMP: return Color(0.54, 0.56, 0.58, 1.0)
		TERRAIN_MUD: return Color(0.30, 0.25, 0.20, 1.0)
		_: return Color(0.36, 0.58, 0.28, 1.0)

func _bank_wall_tint(id: int) -> Color:
	# Thin shore-bank wall: alpha 0.25 = sample tex_grass directly, alpha 0.5 = linear biome tint
	match id:
		TERRAIN_GRASS, TERRAIN_MEADOW, TILE_STREAM_CHANNEL:
			return Color(0.20, 0.36, 0.06, 0.25)
		TERRAIN_SAND, TILE_SAND_SLOPE, TILE_SAND_DIAG, TILE_SAND_CORNER:
			return Color(0.76, 0.68, 0.52, 0.5)
	var c := _biome_rim_tint(id)
	return Color(pow(c.r, 2.2), pow(c.g, 2.2), pow(c.b, 2.2), 0.5)

func _make_preview(id: int) -> Texture2D:
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var local := Vector2((float(x) + 0.5) / float(s), (float(y) + 0.5) / float(s))
			img.set_pixel(x, y, _preview_color(id, local))
	return ImageTexture.create_from_image(img)

func _preview_color(id: int, local: Vector2) -> Color:
	var diag := smoothstep(-0.07, 0.07, local.x - local.y)
	var corner_r1 := 1.0 - smoothstep(0.88, 1.04, local.distance_to(Vector2(1.0, 0.0)))

	match id:
		TERRAIN_GRASS:
			return PREVIEW_GRASS
		TERRAIN_MEADOW:
			var d := ((int(local.x * 7.0) * 13 + int(local.y * 7.0) * 29) % 11)
			if d == 0: return Color(0.98, 0.86, 0.20)
			elif d == 3: return Color(0.95, 0.95, 0.98)
			elif d == 7: return Color(0.55, 0.65, 0.96)
			return PREVIEW_GRASS
		TERRAIN_FOREST:
			return PREVIEW_FOREST
		TERRAIN_DIRT:
			return PREVIEW_DIRT
		TERRAIN_COBBLE:
			return PREVIEW_COBBLE
		TERRAIN_FLAGSTONE:
			var gx := fposmod(local.x * 3.0 + (0.5 if int(local.y * 3.0) % 2 == 1 else 0.0), 1.0)
			var gy := fposmod(local.y * 3.0, 1.0)
			if gx < 0.09 or gy < 0.09:
				return PREVIEW_DARK_MOSS
			return PREVIEW_FLAGSTONE
		TERRAIN_BRICK:
			var bx := fposmod(local.x * 3.0 + (0.5 if int(local.y * 6.0) % 2 == 1 else 0.0), 1.0)
			var by := fposmod(local.y * 6.0, 1.0)
			if bx < 0.08 or by < 0.14:
				return Color(0.56, 0.54, 0.49)
			return PREVIEW_BRICK
		TERRAIN_SAND:
			return PREVIEW_SAND.lightened(sin(local.x * 20.0 + local.y * 8.0) * 0.03)
		TERRAIN_GRAVEL:
			return PREVIEW_GRAVEL
		TERRAIN_MUD:
			var p := 1.0 - smoothstep(0.22, 0.35, local.distance_to(Vector2(0.5, 0.5)))
			return PREVIEW_MUD.lerp(Color(0.22, 0.28, 0.34), p * 0.7)
		TERRAIN_DARK_MOSS:
			return PREVIEW_DARK_MOSS.lightened(sin(local.x * 14.0) * sin(local.y * 14.0) * 0.05)
		TERRAIN_FARMLAND:
			var fur := sin(local.x * 28.0) * 0.5 + 0.5
			return PREVIEW_FARMLAND.lerp(PREVIEW_FARMLAND.lightened(0.22), fur)
		TERRAIN_AUTUMN:
			var ld := ((int(local.x * 8.0) * 17 + int(local.y * 8.0) * 31) % 7)
			if ld == 1: return Color(0.94, 0.72, 0.18)
			if ld == 4: return Color(0.76, 0.22, 0.14)
			return PREVIEW_AUTUMN
		TERRAIN_RED_CLAY:
			return PREVIEW_RED_CLAY.lightened(sin(local.x * 12.0 + local.y * 8.0) * 0.06)
		TERRAIN_SNOW:
			return PREVIEW_SNOW.darkened(smoothstep(0.5, 0.9, sin(local.x * 10.0 + local.y * 10.0) * 0.5 + 0.5) * 0.08)
		TERRAIN_SHALLOW_WATER:
			return PREVIEW_WATER.lightened(sin(local.x * 18.0 + local.y * 12.0) * 0.04)
		TERRAIN_DEEP_WATER:
			return PREVIEW_DEEP_WATER
		TERRAIN_LILY_POND:
			var d1 := local.distance_to(Vector2(0.32, 0.34))
			var d2 := local.distance_to(Vector2(0.68, 0.64))
			if d1 < 0.08: return Color(0.96, 0.60, 0.74)
			if d1 < 0.19 or d2 < 0.16: return Color(0.20, 0.52, 0.20)
			return PREVIEW_WATER.darkened(0.12)
		TILE_STREAM_CHANNEL:
			var dc := absf(local.x - 0.5)
			if dc < 0.24:
				return PREVIEW_WATER.lightened(sin(local.y * 22.0) * 0.06)
			elif dc < 0.32:
				return Color(0.86, 0.94, 0.97)
			return PREVIEW_GRASS
		TILE_COBBLE_DIAG:
			return PREVIEW_GRASS.lerp(PREVIEW_COBBLE, diag)
		TILE_COBBLE_CORNER:
			return PREVIEW_GRASS.lerp(PREVIEW_COBBLE, corner_r1)
		TILE_DIRT_DIAG:
			return PREVIEW_GRASS.lerp(PREVIEW_DIRT, diag)
		TILE_DIRT_CORNER:
			return PREVIEW_GRASS.lerp(PREVIEW_DIRT, corner_r1)
		TILE_SAND_DIAG:
			return PREVIEW_GRASS.lerp(PREVIEW_SAND, diag)
		TILE_SAND_CORNER:
			return PREVIEW_GRASS.lerp(PREVIEW_SAND, corner_r1)
		TILE_GRASS_SLOPE, TILE_FOREST_SLOPE, TILE_DIRT_SLOPE, TILE_COBBLE_SLOPE, TILE_SAND_SLOPE, TILE_SNOW_SLOPE, TILE_ROCKY_RAMP:
			var base := PREVIEW_GRASS
			if id == TILE_FOREST_SLOPE: base = PREVIEW_FOREST
			elif id == TILE_DIRT_SLOPE: base = PREVIEW_DIRT
			elif id == TILE_COBBLE_SLOPE: base = PREVIEW_COBBLE
			elif id == TILE_SAND_SLOPE: base = PREVIEW_SAND
			elif id == TILE_SNOW_SLOPE: base = PREVIEW_SNOW
			elif id == TILE_ROCKY_RAMP: base = PREVIEW_GRAVEL
			var shade := lerpf(0.75, 1.15, 1.0 - local.y)
			var arrow := 1.0 - smoothstep(0.0, 0.05, absf(local.y - (0.35 + absf(local.x - 0.5) * 0.7)))
			if local.x < 0.2 or local.x > 0.8:
				arrow = 0.0
			var arrow_col := Color(0.18, 0.22, 0.28) if id == TILE_SNOW_SLOPE else Color.WHITE
			return (base * shade).lerp(arrow_col, arrow * 0.80)
		TILE_SLOPE_OUTER:
			var h := (1.0 - local.x) * (1.0 - local.y)
			return PREVIEW_GRASS.lerp(Color(0.55, 0.82, 0.45), h) * lerpf(0.76, 1.18, h)
		TILE_SLOPE_INNER:
			var h := 1.0 - local.x * local.y
			return PREVIEW_GRASS.lerp(Color(0.55, 0.82, 0.45), h) * lerpf(0.76, 1.18, h)
		TILE_HALF_TERRACE:
			if local.x < 0.12 or local.x > 0.88 or local.y < 0.12 or local.y > 0.88:
				return PREVIEW_COBBLE.darkened(0.12)
			return PREVIEW_GRASS.lightened(0.08)
		TILE_HALF_SLOPE:
			var shade := lerpf(0.84, 1.08, 1.0 - local.y)
			var bar := 1.0 if absf(local.y - 0.5) < 0.06 and local.x > 0.25 and local.x < 0.75 else 0.0
			return (PREVIEW_GRASS * shade).lerp(Color.WHITE, bar * 0.7)
		TILE_STONE_STAIRS:
			var step_line := 1.0 if fposmod(local.y * 5.0, 1.0) >= 0.18 else 0.0
			var col := PREVIEW_COBBLE * lerpf(0.78, 1.12, 1.0 - local.y)
			return col.darkened((1.0 - step_line) * 0.35)
		TILE_WOOD_STAIRS:
			var step_line := 1.0 if fposmod(local.y * 5.0, 1.0) >= 0.18 else 0.0
			var col := PREVIEW_WOOD * lerpf(0.78, 1.15, 1.0 - local.y)
			return col.darkened((1.0 - step_line) * 0.38)
		TILE_WOOD_BRIDGE:
			if local.x > 0.14 and local.x < 0.86:
				var seam := 1.0 if fposmod(local.y * 8.0, 1.0) >= 0.14 else 0.0
				return PREVIEW_WOOD.darkened((1.0 - seam) * 0.4)
			return PREVIEW_WATER
		TILE_STONE_BRIDGE:
			if local.x > 0.12 and local.x < 0.88:
				if local.x < 0.22 or local.x > 0.78:
					return PREVIEW_COBBLE.lightened(0.14)
				return PREVIEW_COBBLE
			return PREVIEW_WATER
		TILE_WOOD_DOCK:
			var seam := 1.0 if fposmod(local.y * 8.0, 1.0) >= 0.12 else 0.0
			var corner := (local.x < 0.16 or local.x > 0.84) and (local.y < 0.16 or local.y > 0.84)
			if corner:
				return PREVIEW_WOOD.darkened(0.35)
			return PREVIEW_WOOD.lightened(0.08).darkened((1.0 - seam) * 0.3)
		TILE_STONE_WALL:
			if local.y < 0.28:
				return PREVIEW_COBBLE.darkened(0.08)
			return PREVIEW_GRASS
		TILE_STONE_WALL_CORNER:
			if local.y < 0.28 or local.x < 0.28:
				return PREVIEW_COBBLE.darkened(0.08)
			return PREVIEW_GRASS
		TILE_WOOD_FENCE:
			if local.y > 0.08 and local.y < 0.26:
				return PREVIEW_WOOD
			return PREVIEW_GRASS
		TILE_CLIFF_STRAIGHT:
			if local.y < 0.30: return PREVIEW_GRASS.lightened(0.12)
			elif local.y < 0.72: return PREVIEW_ROCK
			return PREVIEW_GRASS.darkened(0.15)
		TILE_CLIFF_CURVED_OUTER:
			var d := local.length()
			if d < 0.45: return PREVIEW_GRASS.lightened(0.12)
			elif d < 0.82: return PREVIEW_ROCK
			return PREVIEW_GRASS.darkened(0.15)
		TILE_CLIFF_CURVED_INNER:
			var d := local.distance_to(Vector2(1.0, 1.0))
			if d > 0.78: return PREVIEW_GRASS.lightened(0.12)
			elif d > 0.42: return PREVIEW_ROCK
			return PREVIEW_GRASS.darkened(0.15)
		TILE_CLIFF_WATERFALL:
			if absf(local.x - 0.5) < 0.24:
				var cascade := sin(local.y * 28.0) * 0.5 + 0.5
				return PREVIEW_WATER.lerp(Color.WHITE, cascade * 0.65)
			elif local.y < 0.30: return PREVIEW_GRASS.lightened(0.12)
			elif local.y < 0.72: return PREVIEW_ROCK
			return PREVIEW_GRASS.darkened(0.15)
		TILE_HOUSE_FLOOR:
			var seam := 1.0 if fposmod(local.y * 6.0, 1.0) >= 0.12 else 0.0
			return PREVIEW_WOOD.lightened(0.12).darkened((1.0 - seam) * 0.28)
		TILE_HOUSE_WALL:
			if local.y < 0.30:
				if local.x < 0.14 or local.x > 0.86 or local.y < 0.07 or local.y > 0.24:
					return PREVIEW_TIMBER
				return PREVIEW_PLASTER
			return PREVIEW_WOOD.lightened(0.08)
		TILE_HOUSE_WALL_CORNER:
			if local.y < 0.30 or local.x < 0.30:
				if local.x < 0.12 and local.y < 0.12:
					return PREVIEW_TIMBER
				if local.y < 0.07 or local.x < 0.07:
					return PREVIEW_TIMBER
				return PREVIEW_PLASTER
			return PREVIEW_WOOD.lightened(0.08)
		TILE_HOUSE_STONE_WALL:
			if local.y < 0.30:
				return PREVIEW_COBBLE.darkened(0.12)
			return PREVIEW_WOOD.lightened(0.08)
		TILE_HOUSE_WINDOW:
			if local.y < 0.32:
				if absf(local.x - 0.5) < 0.22 and local.y > 0.06 and local.y < 0.26:
					if absf(local.x - 0.5) < 0.03 or absf(local.y - 0.16) < 0.03:
						return PREVIEW_TIMBER
					return PREVIEW_GLASS
				if local.y < 0.06 or local.y > 0.26:
					return PREVIEW_TIMBER
				return PREVIEW_PLASTER
			return PREVIEW_WOOD.lightened(0.08)
		TILE_HOUSE_DOOR_OPEN:
			if local.y < 0.30:
				if absf(local.x - 0.5) < 0.22:
					return PREVIEW_WOOD.lightened(0.22)
				if absf(local.x - 0.5) < 0.28:
					return PREVIEW_TIMBER
				return PREVIEW_PLASTER
			return PREVIEW_WOOD.lightened(0.08)
		TILE_HOUSE_DOOR_CLOSED:
			if local.y < 0.30:
				if absf(local.x - 0.5) < 0.22:
					return PREVIEW_TIMBER.lightened(0.12)
				return PREVIEW_PLASTER
			return PREVIEW_WOOD.lightened(0.08)
		TILE_HOUSE_PILLAR:
			if local.x < 0.28 and local.y < 0.28:
				return PREVIEW_TIMBER
			return PREVIEW_WOOD.lightened(0.10)
		TILE_HOUSE_ROOF_SLOPE, TILE_HOUSE_ROOF_SLATE:
			var rbase := PREVIEW_ROOF_SLATE if id == TILE_HOUSE_ROOF_SLATE else PREVIEW_ROOF_RED
			var row_l := 1.0 if fposmod(local.y * 6.0, 1.0) >= 0.18 else 0.0
			return (rbase * lerpf(0.80, 1.15, 1.0 - local.y)).darkened((1.0 - row_l) * 0.28)
		TILE_HOUSE_ROOF_OUTER, TILE_HOUSE_ROOF_SLATE_OUTER:
			var rbase := PREVIEW_ROOF_SLATE if id == TILE_HOUSE_ROOF_SLATE_OUTER else PREVIEW_ROOF_RED
			var shade := lerpf(0.76, 1.18, clampf(1.0 - maxf(local.x, local.y), 0.0, 1.0))
			return rbase * shade
		TILE_HOUSE_ROOF_INNER:
			var shade := lerpf(0.76, 1.18, clampf(1.0 - minf(local.x, local.y), 0.0, 1.0))
			return PREVIEW_ROOF_RED * shade
		TILE_HOUSE_ROOF_RIDGE:
			if absf(local.y - 0.5) < 0.08:
				return PREVIEW_TIMBER
			var shade := lerpf(1.16, 0.78, absf(local.y - 0.5) * 2.0)
			return PREVIEW_ROOF_RED * shade
		TILE_HOUSE_GABLE:
			if local.y > absf(local.x - 0.5) * 1.6 + 0.10 and local.y < 0.88:
				if local.distance_to(Vector2(0.5, 0.58)) < 0.13:
					return PREVIEW_GLASS
				return PREVIEW_PLASTER
			return PREVIEW_TIMBER
		TILE_HOUSE_CHIMNEY:
			if absf(local.x - 0.5) < 0.26 and absf(local.y - 0.5) < 0.26:
				if absf(local.x - 0.5) < 0.14 and absf(local.y - 0.5) < 0.14:
					return PREVIEW_ROOF_RED
				return PREVIEW_BRICK
			return PREVIEW_ROOF_RED.darkened(0.25)
		_:
			return PREVIEW_GRASS

# --- Terrain ID Map, Tear-Free Cliff Edge Mask & Volume Rebuilder ---

func _edge_is_full_dropoff(self_y: float, top: Dictionary, neigh_xz: Vector2i, p_a: Vector2, p_mid: Vector2, p_b: Vector2) -> bool:
	# Only bevel a flat tile edge when ALL 3 sample points along the neighbor's shared edge
	# sit lower than self_y. Prevents the 22cm bevel tear where a slope/stair meets a plateau!
	if not top.has(neigh_xz):
		return (self_y - collision_base) >= 0.08
	var n_cell: Vector3i = top[neigh_xz]
	var n_id := get_cell_item(n_cell)
	# Do not bevel into a bridge/dock at same floor
	if is_bridge_or_dock(n_id) and absf(map_to_local(n_cell).y - self_y) < 0.25:
		return false
	var ha := _cell_world_height_at(n_cell, p_a)
	var hm := _cell_world_height_at(n_cell, p_mid)
	var hb := _cell_world_height_at(n_cell, p_b)
	return (self_y - ha >= 0.08) and (self_y - hm >= 0.08) and (self_y - hb >= 0.08)

func _compute_flat_cliff_mask(cell: Vector3i, top: Dictionary) -> int:
	var id := get_cell_item(cell)
	if not is_flat_bevelable(id):
		return 0
	var xz := Vector2i(cell.x, cell.z)
	var self_y := map_to_local(cell).y
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var mask := 0
	# Bit 0: West (-X) -> neighbor's East edge (+hx)
	if _edge_is_full_dropoff(self_y, top, xz + Vector2i(-1, 0), Vector2(hx, -hz), Vector2(hx, 0.0), Vector2(hx, hz)):
		mask |= 1
	# Bit 1: East (+X) -> neighbor's West edge (-hx)
	if _edge_is_full_dropoff(self_y, top, xz + Vector2i(1, 0), Vector2(-hx, -hz), Vector2(-hx, 0.0), Vector2(-hx, hz)):
		mask |= 2
	# Bit 2: North (-Z) -> neighbor's South edge (+hz)
	if _edge_is_full_dropoff(self_y, top, xz + Vector2i(0, -1), Vector2(-hx, hz), Vector2(0.0, hz), Vector2(hx, hz)):
		mask |= 4
	# Bit 3: South (+Z) -> neighbor's North edge (-hz)
	if _edge_is_full_dropoff(self_y, top, xz + Vector2i(0, 1), Vector2(-hx, -hz), Vector2(0.0, -hz), Vector2(hx, -hz)):
		mask |= 8
	return mask

func _surface_cells(cells: Array) -> Dictionary:
	# Highest non-bridge/non-roof terrain cell per (x, z), falling back to bridge/dock/building if alone in column
	var top: Dictionary = {}
	for cell in cells:
		var key := Vector2i(cell.x, cell.z)
		if not top.has(key):
			top[key] = cell
			continue
		var cur: Vector3i = top[key]
		var cur_id := get_cell_item(cur)
		var new_id := get_cell_item(cell)
		var cur_is_overlay := is_bridge_or_dock(cur_id) or is_building_tile(cur_id)
		var new_is_overlay := is_bridge_or_dock(new_id) or is_building_tile(new_id)
		if cur_is_overlay and not new_is_overlay:
			top[key] = cell
		elif not cur_is_overlay and new_is_overlay:
			continue
		elif cell.y > cur.y:
			top[key] = cell
	return top

func _rebuild_id_map() -> void:
	var cells := get_used_cells()
	var min_x := 0
	var min_z := 0
	var max_x := 0
	var max_z := 0
	if not cells.is_empty():
		min_x = cells[0].x
		min_z = cells[0].z
		max_x = min_x
		max_z = min_z
		for cell in cells:
			min_x = mini(min_x, cell.x)
			min_z = mini(min_z, cell.z)
			max_x = maxi(max_x, cell.x)
			max_z = maxi(max_z, cell.z)
	var w := maxi(1, max_x - min_x + 1)
	var h := maxi(1, max_z - min_z + 1)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(1.0, 0.0, 0.0, 0.0))

	var top := _surface_cells(cells)
	for key in top.keys():
		var cell: Vector3i = top[key]
		var id := get_cell_item(cell)
		if id < 0 or id >= NAMES.size():
			continue
		var rot := _get_cell_rot(cell)
		var cliff_mask := _compute_flat_cliff_mask(cell, top)
		img.set_pixel(
			cell.x - min_x,
			cell.z - min_z,
			Color(
				float(id) / 255.0,
				float(cell.y + 128) / 255.0,
				float(rot) / 255.0,
				float(cliff_mask) / 255.0
			)
		)

	_id_tex = ImageTexture.create_from_image(img)
	if _material != null:
		var origin := to_global(Vector3(float(min_x) * CELL, 0.0, float(min_z) * CELL))
		_material.set_shader_parameter("terrain_ids", _id_tex)
		_material.set_shader_parameter("map_origin", Vector2(origin.x, origin.z))
		_material.set_shader_parameter("cell_size", CELL)
		_material.set_shader_parameter("elevation_step", cell_size.y)

	_rebuild_columns(cells, top)
	_rebuild_cliffs(top)
	_rebuild_bridge_water(cells, top)
	_last_hash = _cells_hash()

func _height_body() -> StaticBody3D:
	var body := get_node_or_null("_HeightCollision") as StaticBody3D
	if body == null:
		body = StaticBody3D.new()
		body.name = "_HeightCollision"
		body.collision_layer = 1
		body.collision_mask = 0
		add_child(body, false, Node.INTERNAL_MODE_BACK)
	return body

func _add_bridge_rail_collision(body: StaticBody3D, origin: Vector3, rot: int, id: int) -> void:
	# The walkable deck hull alone leaves the handrails/parapets visual-only, so
	# players could walk straight through them. Add sloped barrier slabs that
	# follow the arched deck on both sides of every bridge.
	var hz := CELL * 0.5
	var wood := id == TILE_WOOD_BRIDGE
	var deck_hw := hz * (0.80 if wood else 0.86)
	var rail_x := deck_hw - 0.08
	var rail_half_t := 0.06 if wood else 0.10
	var rail_height := 0.55 if wood else 0.48
	var base_b := _basis_for_rot(rot)
	var segs := 6
	for side in [-1.0, 1.0]:
		for seg in segs:
			var v0 := float(seg) / float(segs)
			var v1 := float(seg + 1) / float(segs)
			var y0 := _mesh_height_uv(id, 0.5, v0) + 0.02
			var y1 := _mesh_height_uv(id, 0.5, v1) + 0.02
			var z0 := (v0 - 0.5) * CELL
			var z1 := (v1 - 0.5) * CELL
			var dy := y1 - y0
			var dz := z1 - z0
			var box := BoxShape3D.new()
			box.size = Vector3(
				rail_half_t * 2.0,
				rail_height + 0.06,
				sqrt(dy * dy + dz * dz) + 0.012
			)
			var shape := CollisionShape3D.new()
			shape.shape = box
			# Slope the slab along the deck arch, then apply the cell rotation.
			shape.basis = base_b * Basis(Vector3.RIGHT, -atan2(dy, dz))
			shape.position = origin + base_b * Vector3(
				side * rail_x,
				(y0 + y1) * 0.5 + rail_height * 0.5 - 0.03,
				(z0 + z1) * 0.5
			)
			body.add_child(shape, false, Node.INTERNAL_MODE_BACK)

func _add_wood_stair_rail_collision(body: StaticBody3D, origin: Vector3, rot: int) -> void:
	# The generated timber handrails are visual-only. Add sloped rail slabs that
	# follow the handrail line so players cannot step sideways through them.
	var hx := CELL * 0.5
	var rail_x := hx - 0.11
	var y_bottom := 0.62
	var y_top := 1.46
	var dz := CELL - 0.008
	var dy := y_bottom - y_top
	var rail_len := sqrt(dy * dy + dz * dz)
	var b := _basis_for_rot(rot)
	for side in [-1.0, 1.0]:
		var box := BoxShape3D.new()
		box.size = Vector3(0.10, 0.35, rail_len + 0.02)
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.basis = b * Basis(Vector3.RIGHT, -atan2(dy, dz))
		shape.position = origin + b * Vector3(side * rail_x, (y_bottom + y_top) * 0.5, 0.0)
		body.add_child(shape, false, Node.INTERNAL_MODE_BACK)

func _add_building_box_col(body: StaticBody3D, origin: Vector3, b: Basis, local_min: Vector3, local_max: Vector3) -> void:
	var sz := local_max - local_min
	if sz.x <= 0.005 or sz.y <= 0.005 or sz.z <= 0.005:
		return
	var box := BoxShape3D.new()
	box.size = sz
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.basis = b
	shape.position = origin + b * ((local_min + local_max) * 0.5)
	body.add_child(shape, false, Node.INTERNAL_MODE_BACK)

func _add_building_tile_collision(body: StaticBody3D, origin: Vector3, rot: int, id: int) -> void:
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var wt := 0.28
	var b := _basis_for_rot(rot)

	# Walkable floor slab for floor, wall, window, door & pillar tiles
	if id >= TILE_HOUSE_FLOOR and id <= TILE_HOUSE_PILLAR:
		_add_building_box_col(body, origin, b, Vector3(-hx, -0.10, -hz), Vector3(hx, 0.02, hz))

	match id:
		TILE_HOUSE_WALL, TILE_HOUSE_STONE_WALL, TILE_HOUSE_WINDOW, TILE_HOUSE_DOOR_CLOSED:
			_add_building_box_col(body, origin, b, Vector3(-hx, 0.0, -hz), Vector3(hx, 2.0, -hz + wt))
		TILE_HOUSE_WALL_CORNER:
			_add_building_box_col(body, origin, b, Vector3(-hx, 0.0, -hz), Vector3(hx, 2.0, -hz + wt))
			_add_building_box_col(body, origin, b, Vector3(-hx, 0.0, -hz + wt), Vector3(-hx + wt, 2.0, hz))
		TILE_HOUSE_DOOR_OPEN:
			# Left & right wall piers + upper lintel leaving 1.0m x 1.72m walk-through opening!
			_add_building_box_col(body, origin, b, Vector3(-hx, 0.0, -hz), Vector3(-0.50, 2.0, -hz + wt))
			_add_building_box_col(body, origin, b, Vector3(0.50, 0.0, -hz), Vector3(hx, 2.0, -hz + wt))
			_add_building_box_col(body, origin, b, Vector3(-0.50, 1.72, -hz), Vector3(0.50, 2.0, -hz + wt))
		TILE_HOUSE_PILLAR:
			_add_building_box_col(body, origin, b, Vector3(-hx + 0.03, 0.0, -hz + 0.03), Vector3(-hx + 0.33, 2.0, -hz + 0.33))
		TILE_HOUSE_GABLE:
			_add_building_box_col(body, origin, b, Vector3(-hx, 0.0, -hz), Vector3(hx, 1.0, -hz + wt))
		TILE_HOUSE_CHIMNEY:
			_add_building_box_col(body, origin, b, Vector3(-0.36, -0.35, -0.36), Vector3(0.36, 1.74, 0.36))
		TILE_HOUSE_ROOF_SLOPE, TILE_HOUSE_ROOF_SLATE:
			var pts := PackedVector3Array([
				Vector3(-hx, 0.86, -hz), Vector3(hx, 0.86, -hz),
				Vector3(-hx, 1.00, -hz), Vector3(hx, 1.00, -hz),
				Vector3(-hx, -0.22, hz + 0.16), Vector3(hx, -0.22, hz + 0.16),
				Vector3(-hx, -0.08, hz + 0.16), Vector3(hx, -0.08, hz + 0.16),
			])
			var conv := ConvexPolygonShape3D.new()
			conv.points = pts
			var shape := CollisionShape3D.new()
			shape.shape = conv
			shape.basis = b
			shape.position = origin
			body.add_child(shape, false, Node.INTERNAL_MODE_BACK)
		TILE_HOUSE_ROOF_OUTER, TILE_HOUSE_ROOF_SLATE_OUTER:
			var pts := PackedVector3Array([
				Vector3(-hx, 0.86, -hz), Vector3(-hx, 1.00, -hz),
				Vector3(hx + 0.16, -0.22, -hz), Vector3(hx + 0.16, -0.08, -hz),
				Vector3(-hx, -0.22, hz + 0.16), Vector3(-hx, -0.08, hz + 0.16),
				Vector3(hx + 0.16, -0.22, hz + 0.16), Vector3(hx + 0.16, -0.08, hz + 0.16),
			])
			var conv := ConvexPolygonShape3D.new()
			conv.points = pts
			var shape := CollisionShape3D.new()
			shape.shape = conv
			shape.basis = b
			shape.position = origin
			body.add_child(shape, false, Node.INTERNAL_MODE_BACK)
		TILE_HOUSE_ROOF_INNER:
			var pts := PackedVector3Array([
				Vector3(-hx, 0.86, -hz), Vector3(-hx, 1.00, -hz),
				Vector3(hx, 0.86, -hz), Vector3(hx, 1.00, -hz),
				Vector3(-hx, 0.86, hz), Vector3(-hx, 1.00, hz),
				Vector3(hx, -0.22, hz), Vector3(hx, -0.08, hz),
			])
			var conv := ConvexPolygonShape3D.new()
			conv.points = pts
			var shape := CollisionShape3D.new()
			shape.shape = conv
			shape.basis = b
			shape.position = origin
			body.add_child(shape, false, Node.INTERNAL_MODE_BACK)
		TILE_HOUSE_ROOF_RIDGE:
			var pts := PackedVector3Array([
				Vector3(-hx, 0.86, 0.0), Vector3(hx, 0.86, 0.0),
				Vector3(-hx, 1.00, 0.0), Vector3(hx, 1.00, 0.0),
				Vector3(-hx, -0.20, -hz - 0.14), Vector3(hx, -0.20, -hz - 0.14),
				Vector3(-hx, -0.08, -hz - 0.14), Vector3(hx, -0.08, -hz - 0.14),
				Vector3(-hx, -0.20, hz + 0.14), Vector3(hx, -0.20, hz + 0.14),
				Vector3(-hx, -0.08, hz + 0.14), Vector3(hx, -0.08, hz + 0.14),
			])
			var conv := ConvexPolygonShape3D.new()
			conv.points = pts
			var shape := CollisionShape3D.new()
			shape.shape = conv
			shape.basis = b
			shape.position = origin
			body.add_child(shape, false, Node.INTERNAL_MODE_BACK)


func _rebuild_columns(cells: Array, top: Dictionary) -> void:
	var body := _height_body()
	for child in body.get_children():
		child.queue_free()
	if cells.is_empty():
		return

	var min_top := INF
	for cell in cells:
		min_top = minf(min_top, map_to_local(cell).y)
	var base := minf(collision_base, min_top - cell_size.y)
	var hx := CELL * 0.5
	var hz := CELL * 0.5

	for cell in cells:
		var key := Vector2i(cell.x, cell.z)
		var id := get_cell_item(cell)
		if id < 0 or id >= NAMES.size():
			continue
		var is_top_terrain: bool = (top.get(key) == cell)
		if not is_top_terrain and not is_bridge_or_dock(id) and not is_building_tile(id):
			continue

		var origin := map_to_local(cell)
		var rot := _get_cell_rot(cell)

		if is_building_tile(id):
			_add_building_tile_collision(body, origin, rot, id)
		elif id == TILE_WOOD_BRIDGE or id == TILE_STONE_BRIDGE:
			var arch_h := 0.20 if id == TILE_WOOD_BRIDGE else 0.24
			# Walkable arched bridge deck hull (thin enough to allow walking/water below if elevated!)
			var pts := PackedVector3Array([
				Vector3(-hx * 0.85, -0.18, -hz),
				Vector3(hx * 0.85, -0.18, -hz),
				Vector3(hx * 0.85, -0.18, hz),
				Vector3(-hx * 0.85, -0.18, hz),
				Vector3(-hx * 0.85, 0.03, -hz),
				Vector3(hx * 0.85, 0.03, -hz),
				Vector3(hx * 0.85, 0.03, hz),
				Vector3(-hx * 0.85, 0.03, hz),
				Vector3(-hx * 0.85, arch_h, 0.0),
				Vector3(hx * 0.85, arch_h, 0.0),
			])
			var conv := ConvexPolygonShape3D.new()
			conv.points = pts
			var shape := CollisionShape3D.new()
			shape.shape = conv
			shape.position = origin
			shape.basis = _basis_for_rot(rot)
			body.add_child(shape, false, Node.INTERNAL_MODE_BACK)
			_add_bridge_rail_collision(body, origin, rot, id)
		elif id == TILE_WOOD_DOCK:
			var box := BoxShape3D.new()
			box.size = Vector3(CELL, 0.24, CELL)
			var shape := CollisionShape3D.new()
			shape.shape = box
			shape.position = origin + Vector3(0.0, -0.06, 0.0)
			body.add_child(shape, false, Node.INTERNAL_MODE_BACK)
		elif id == TILE_HALF_TERRACE:
			var col_h := (origin.y + 0.5) - base
			if col_h >= 0.05:
				var box := BoxShape3D.new()
				box.size = Vector3(CELL, col_h, CELL)
				var shape := CollisionShape3D.new()
				shape.shape = box
				shape.position = Vector3(origin.x, base + col_h * 0.5, origin.z)
				body.add_child(shape, false, Node.INTERNAL_MODE_BACK)
		elif id == TILE_STONE_WALL or id == TILE_STONE_WALL_CORNER or id == TILE_WOOD_FENCE:
			# Ground base
			var col_h := origin.y - base
			if col_h >= 0.05:
				var box := BoxShape3D.new()
				box.size = Vector3(CELL, col_h, CELL)
				var shape := CollisionShape3D.new()
				shape.shape = box
				shape.position = Vector3(origin.x, base + col_h * 0.5, origin.z)
				body.add_child(shape, false, Node.INTERNAL_MODE_BACK)
			# Wall / Fence barrier collision along North edge (and West for corner)
			var wall_t := 0.22 if id == TILE_WOOD_FENCE else 0.38
			var wall_h := 0.72
			var b := _basis_for_rot(rot)
			var wbox := BoxShape3D.new()
			wbox.size = Vector3(CELL, wall_h, wall_t)
			var wshape := CollisionShape3D.new()
			wshape.shape = wbox
			wshape.basis = b
			wshape.position = origin + b * Vector3(0.0, wall_h * 0.5, -hz + wall_t * 0.5)
			body.add_child(wshape, false, Node.INTERNAL_MODE_BACK)
			if id == TILE_STONE_WALL_CORNER:
				var wbox2 := BoxShape3D.new()
				wbox2.size = Vector3(wall_t, wall_h, CELL)
				var wshape2 := CollisionShape3D.new()
				wshape2.shape = wbox2
				wshape2.basis = b
				wshape2.position = origin + b * Vector3(-hx + wall_t * 0.5, wall_h * 0.5, 0.0)
				body.add_child(wshape2, false, Node.INTERNAL_MODE_BACK)
		elif id == TILE_STREAM_CHANNEL or is_heightfield_slope_or_cliff(id):
			var pts := PackedVector3Array([
				Vector3(-hx, base - origin.y, -hz),
				Vector3(hx, base - origin.y, -hz),
				Vector3(hx, base - origin.y, hz),
				Vector3(-hx, base - origin.y, hz),
			])
			var grid_n := 4
			for iz in range(grid_n + 1):
				var v := float(iz) / float(grid_n)
				for ix in range(grid_n + 1):
					var u := float(ix) / float(grid_n)
					var h_val := _mesh_height_uv(id, u, v)
					if id == TILE_STONE_STAIRS or id == TILE_WOOD_STAIRS:
						h_val = 1.0 - v
					pts.append(Vector3((u - 0.5) * CELL, h_val, (v - 0.5) * CELL))
			var conv := ConvexPolygonShape3D.new()
			conv.points = pts
			var shape := CollisionShape3D.new()
			shape.shape = conv
			shape.position = origin
			shape.basis = _basis_for_rot(rot)
			body.add_child(shape, false, Node.INTERNAL_MODE_BACK)
			if id == TILE_WOOD_STAIRS:
				_add_wood_stair_rail_collision(body, origin, rot)
		else:
			var surface_offset := 0.0
			if id == TERRAIN_SHALLOW_WATER or id == TERRAIN_LILY_POND:
				surface_offset = -0.22
			elif id == TERRAIN_DEEP_WATER:
				surface_offset = -0.48
			var col_h := (origin.y + surface_offset) - base
			if col_h < 0.05:
				continue
			var box := BoxShape3D.new()
			box.size = Vector3(CELL, col_h, CELL)
			var shape := CollisionShape3D.new()
			shape.shape = box
			shape.position = Vector3(origin.x, base + col_h * 0.5, origin.z)
			body.add_child(shape, false, Node.INTERNAL_MODE_BACK)

func _rebuild_bridge_water(cells: Array, top: Dictionary) -> void:
	var mesh_inst := get_node_or_null("_BridgeWater") as MeshInstance3D
	if mesh_inst == null:
		mesh_inst = MeshInstance3D.new()
		mesh_inst.name = "_BridgeWater"
		mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh_inst, false, Node.INTERNAL_MODE_BACK)

	# Count cells per (x, z) so we know when a bridge has NO underlying tile in its column
	var col_counts: Dictionary = {}
	for c in cells:
		var k := Vector2i(c.x, c.z)
		col_counts[k] = int(col_counts.get(k, 0)) + 1

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_any := false
	var hx := CELL * 0.5
	var hz := CELL * 0.5
	var id_r := float(TERRAIN_SHALLOW_WATER) / 255.0

	for cell in cells:
		var id := get_cell_item(cell)
		if not is_bridge_or_dock(id):
			continue
		var xz := Vector2i(cell.x, cell.z)
		if int(col_counts.get(xz, 0)) > 1:
			# Already has a real water/ground cell underneath in this column!
			continue
		var needs_water := (id == TILE_WOOD_DOCK)
		if not needs_water:
			# Emit water under standalone bridge ONLY when adjacent to water/stream/dock/bridge at same floor
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if top.has(xz + d):
					var nb: Vector3i = top[xz + d]
					var nb_id := get_cell_item(nb)
					if nb.y == cell.y and (is_water_tile(nb_id) or nb_id == TILE_STREAM_CHANNEL or is_bridge_or_dock(nb_id)):
						needs_water = true
						break
		if not needs_water:
			continue
		has_any = true
		var o := map_to_local(cell)
		var wy := o.y + WATER_SURFACE_Y
		var part_g := 6.0 / 255.0
		_emit_quad(
			st,
			Vector3(o.x - hx, wy, o.z - hz), Vector3(o.x + hx, wy, o.z - hz),
			Vector3(o.x + hx, wy, o.z + hz), Vector3(o.x - hx, wy, o.z + hz),
			Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP,
			Color(id_r, part_g, 0.0, 0.0), Color(id_r, part_g, 1.0, 0.0),
			Color(id_r, part_g, 1.0, 1.0), Color(id_r, part_g, 0.0, 1.0)
		)

	if has_any:
		mesh_inst.mesh = st.commit()
		mesh_inst.material_override = _material
	else:
		mesh_inst.mesh = null

func _rebuild_cliffs(top: Dictionary) -> void:
	var mesh_inst := get_node_or_null("_Cliffs") as MeshInstance3D
	if mesh_inst == null:
		mesh_inst = MeshInstance3D.new()
		mesh_inst.name = "_Cliffs"
		mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mesh_inst, false, Node.INTERNAL_MODE_BACK)
	if top.is_empty():
		mesh_inst.mesh = null
		return

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hx := CELL * 0.5
	var hz := CELL * 0.5

	for key in top.keys():
		var xz: Vector2i = key
		var cell: Vector3i = top[xz]
		var id := get_cell_item(cell)
		# Bridges, Docks & Building tiles never generate solid rock cliff skirts underneath!
		if is_bridge_or_dock(id) or is_building_tile(id):
			continue
		var origin := map_to_local(cell)
		var top_y := origin.y
		var rim_col := _biome_rim_tint(id)

		if is_heightfield_slope_or_cliff(id) or id == TILE_STREAM_CHANNEL:
			var bank_c := _bank_wall_tint(id)
			for edge_info in [
				[Vector2i(1, 0), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, -hz), Vector2(-hx, hz), Vector3(1, 0, 0)],
				[Vector2i(-1, 0), Vector2(-hx, hz), Vector2(-hx, -hz), Vector2(hx, hz), Vector2(hx, -hz), Vector3(-1, 0, 0)],
				[Vector2i(0, 1), Vector2(hx, hz), Vector2(-hx, hz), Vector2(hx, -hz), Vector2(-hx, -hz), Vector3(0, 0, 1)],
				[Vector2i(0, -1), Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(-hx, hz), Vector2(hx, hz), Vector3(0, 0, -1)],
			]:
				var nxz: Vector2i = xz + (edge_info[0] as Vector2i)
				var col := rim_col
				if id == TILE_STREAM_CHANNEL and top.has(nxz):
					var nb: Vector3i = top[nxz]
					if nb.y == cell.y and is_water_tile(get_cell_item(nb)):
						col = bank_c
				_add_segmented_edge_cliff(st, cell, top, nxz, edge_info[1], edge_info[2], edge_info[3], edge_info[4], edge_info[5], 0.0, col)
			continue

		if is_water_tile(id):
			# Water tiles only generate cliff skirt on outer map boundary or deep dropoffs
			var wy := top_y + WATER_SURFACE_Y
			for dir_info in [
				[Vector2i(1, 0), Vector2(origin.x + hx, origin.z - hz), Vector2(origin.x + hx, origin.z + hz), Vector3(1, 0, 0)],
				[Vector2i(-1, 0), Vector2(origin.x - hx, origin.z + hz), Vector2(origin.x - hx, origin.z - hz), Vector3(-1, 0, 0)],
				[Vector2i(0, 1), Vector2(origin.x + hx, origin.z + hz), Vector2(origin.x - hx, origin.z + hz), Vector3(0, 0, 1)],
				[Vector2i(0, -1), Vector2(origin.x - hx, origin.z - hz), Vector2(origin.x + hx, origin.z - hz), Vector3(0, 0, -1)],
			]:
				var nxz: Vector2i = xz + (dir_info[0] as Vector2i)
				var ny := _cell_world_height_at(top[nxz], Vector2.ZERO) if top.has(nxz) else collision_base
				if wy - ny >= 0.35:
					_add_cliff_wall_quad(st, dir_info[1], dir_info[2], ny, ny, wy, wy, dir_info[3], rim_col)
			continue

		# Flat ground tiles: use exact same 3-point bevel mask as vertex shader -> ZERO tears!
		var mask := _compute_flat_cliff_mask(cell, top)
		var bevel_w := (mask & 1) != 0
		var bevel_e := (mask & 2) != 0
		var bevel_n := (mask & 4) != 0
		var bevel_s := (mask & 8) != 0

		var has_e := top.has(xz + Vector2i(1, 0))
		var has_w := top.has(xz + Vector2i(-1, 0))
		var has_n := top.has(xz + Vector2i(0, -1))
		var has_s := top.has(xz + Vector2i(0, 1))

		var n_east := _cell_world_height_at(top[xz + Vector2i(1, 0)], Vector2(-hx, 0.0)) if has_e else collision_base
		var n_west := _cell_world_height_at(top[xz + Vector2i(-1, 0)], Vector2(hx, 0.0)) if has_w else collision_base
		var n_north := _cell_world_height_at(top[xz + Vector2i(0, -1)], Vector2(0.0, hz)) if has_n else collision_base
		var n_south := _cell_world_height_at(top[xz + Vector2i(0, 1)], Vector2(0.0, -hz)) if has_s else collision_base

		# Skip rock wall on gentle 0.18m water shore banks (the curved bevel covers it cleanly!)
		var wall_e := bevel_e and (top_y - n_east >= 0.28)
		var wall_w := bevel_w and (top_y - n_west >= 0.28)
		var wall_n := bevel_n and (top_y - n_north >= 0.28)
		var wall_s := bevel_s and (top_y - n_south >= 0.28)

		# Gentle shore banks (land -> water, < 0.28m): no rock wall, but where the rounded bevel tapers back
		# to 0 at shore corners the bank rises above the water surface, so close it with a thin bank wall.
		var bank_col := _bank_wall_tint(id)
		var bank_e := bevel_e and not wall_e
		var bank_w := bevel_w and not wall_w
		var bank_n := bevel_n and not wall_n
		var bank_s := bevel_s and not wall_s

		var mask_e := _compute_flat_cliff_mask(top[xz + Vector2i(1, 0)], top) if (has_e and top[xz + Vector2i(1, 0)].y == cell.y) else 0
		var mask_w := _compute_flat_cliff_mask(top[xz + Vector2i(-1, 0)], top) if (has_w and top[xz + Vector2i(-1, 0)].y == cell.y) else 0
		var mask_n := _compute_flat_cliff_mask(top[xz + Vector2i(0, -1)], top) if (has_n and top[xz + Vector2i(0, -1)].y == cell.y) else 0
		var mask_s := _compute_flat_cliff_mask(top[xz + Vector2i(0, 1)], top) if (has_s and top[xz + Vector2i(0, 1)].y == cell.y) else 0

		# East edge (+X): u runs North (-hz, t=0) -> South (+hz, t=1)
		var taper_e_n := (not bevel_n) and ((mask_n & 2) == 0)
		var taper_e_s := (not bevel_s) and ((mask_s & 2) == 0)
		if has_e and (is_heightfield_slope_or_cliff(get_cell_item(top[xz + Vector2i(1, 0)])) or get_cell_item(top[xz + Vector2i(1, 0)]) == TILE_STREAM_CHANNEL):
			var drop_e := bevel_radius if bevel_e else 0.0
			_add_segmented_edge_cliff(st, cell, top, xz + Vector2i(1, 0), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, -hz), Vector2(-hx, hz), Vector3(1, 0, 0), drop_e, rim_col, taper_e_n, taper_e_s)
		elif wall_e or bank_e:
			_add_beveled_flat_cliff_wall(st, Vector2(origin.x + hx, origin.z - hz), Vector2(origin.x + hx, origin.z + hz), n_east, top_y, bevel_n, bevel_s, taper_e_n, taper_e_s, Vector3(1.0, 0.0, 0.0), (rim_col if wall_e else bank_col))
		elif has_e and is_bridge_or_dock(get_cell_item(top[xz + Vector2i(1, 0)])) and top[xz + Vector2i(1, 0)].y == cell.y:
			_add_cliff_wall_quad(st, Vector2(origin.x + hx, origin.z - hz), Vector2(origin.x + hx, origin.z + hz), top_y + WATER_SURFACE_Y, top_y + WATER_SURFACE_Y, top_y, top_y, Vector3(1.0, 0.0, 0.0), bank_col)

		# West edge (-X): u runs South (+hz, t=0) -> North (-hz, t=1)
		var taper_w_s := (not bevel_s) and ((mask_s & 1) == 0)
		var taper_w_n := (not bevel_n) and ((mask_n & 1) == 0)
		if has_w and (is_heightfield_slope_or_cliff(get_cell_item(top[xz + Vector2i(-1, 0)])) or get_cell_item(top[xz + Vector2i(-1, 0)]) == TILE_STREAM_CHANNEL):
			var drop_w := bevel_radius if bevel_w else 0.0
			_add_segmented_edge_cliff(st, cell, top, xz + Vector2i(-1, 0), Vector2(-hx, hz), Vector2(-hx, -hz), Vector2(hx, hz), Vector2(hx, -hz), Vector3(-1, 0, 0), drop_w, rim_col, taper_w_s, taper_w_n)
		elif wall_w or bank_w:
			_add_beveled_flat_cliff_wall(st, Vector2(origin.x - hx, origin.z + hz), Vector2(origin.x - hx, origin.z - hz), n_west, top_y, bevel_s, bevel_n, taper_w_s, taper_w_n, Vector3(-1.0, 0.0, 0.0), (rim_col if wall_w else bank_col))
		elif has_w and is_bridge_or_dock(get_cell_item(top[xz + Vector2i(-1, 0)])) and top[xz + Vector2i(-1, 0)].y == cell.y:
			_add_cliff_wall_quad(st, Vector2(origin.x - hx, origin.z + hz), Vector2(origin.x - hx, origin.z - hz), top_y + WATER_SURFACE_Y, top_y + WATER_SURFACE_Y, top_y, top_y, Vector3(-1.0, 0.0, 0.0), bank_col)

		# South edge (+Z): u runs East (+hx, t=0) -> West (-hx, t=1)
		var taper_s_e := (not bevel_e) and ((mask_e & 8) == 0)
		var taper_s_w := (not bevel_w) and ((mask_w & 8) == 0)
		if has_s and (is_heightfield_slope_or_cliff(get_cell_item(top[xz + Vector2i(0, 1)])) or get_cell_item(top[xz + Vector2i(0, 1)]) == TILE_STREAM_CHANNEL):
			var drop_s := bevel_radius if bevel_s else 0.0
			_add_segmented_edge_cliff(st, cell, top, xz + Vector2i(0, 1), Vector2(hx, hz), Vector2(-hx, hz), Vector2(hx, -hz), Vector2(-hx, -hz), Vector3(0, 0, 1), drop_s, rim_col, taper_s_e, taper_s_w)
		elif wall_s or bank_s:
			_add_beveled_flat_cliff_wall(st, Vector2(origin.x + hx, origin.z + hz), Vector2(origin.x - hx, origin.z + hz), n_south, top_y, bevel_e, bevel_w, taper_s_e, taper_s_w, Vector3(0.0, 0.0, 1.0), (rim_col if wall_s else bank_col))
		elif has_s and is_bridge_or_dock(get_cell_item(top[xz + Vector2i(0, 1)])) and top[xz + Vector2i(0, 1)].y == cell.y:
			_add_cliff_wall_quad(st, Vector2(origin.x + hx, origin.z + hz), Vector2(origin.x - hx, origin.z + hz), top_y + WATER_SURFACE_Y, top_y + WATER_SURFACE_Y, top_y, top_y, Vector3(0.0, 0.0, 1.0), bank_col)

		# North edge (-Z): u runs West (-hx, t=0) -> East (+hx, t=1)
		var taper_n_w := (not bevel_w) and ((mask_w & 4) == 0)
		var taper_n_e := (not bevel_e) and ((mask_e & 4) == 0)
		if has_n and (is_heightfield_slope_or_cliff(get_cell_item(top[xz + Vector2i(0, -1)])) or get_cell_item(top[xz + Vector2i(0, -1)]) == TILE_STREAM_CHANNEL):
			var drop_n := bevel_radius if bevel_n else 0.0
			_add_segmented_edge_cliff(st, cell, top, xz + Vector2i(0, -1), Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(-hx, hz), Vector2(hx, hz), Vector3(0, 0, -1), drop_n, rim_col, taper_n_w, taper_n_e)
		elif wall_n or bank_n:
			_add_beveled_flat_cliff_wall(st, Vector2(origin.x - hx, origin.z - hz), Vector2(origin.x + hx, origin.z - hz), n_north, top_y, bevel_w, bevel_e, taper_n_w, taper_n_e, Vector3(0.0, 0.0, -1.0), (rim_col if wall_n else bank_col))
		elif has_n and is_bridge_or_dock(get_cell_item(top[xz + Vector2i(0, -1)])) and top[xz + Vector2i(0, -1)].y == cell.y:
			_add_cliff_wall_quad(st, Vector2(origin.x - hx, origin.z - hz), Vector2(origin.x + hx, origin.z - hz), top_y + WATER_SURFACE_Y, top_y + WATER_SURFACE_Y, top_y, top_y, Vector3(0.0, 0.0, -1.0), bank_col)

		# Rounded convex corner arcs on beveled plateaus
		if wall_e and wall_s:
			var center := Vector3(origin.x + hx - bevel_radius, 0.0, origin.z + hz - bevel_radius)
			var n_se := _cell_world_height_at(top[xz + Vector2i(1, 1)], Vector2(-hx, -hz)) if top.has(xz + Vector2i(1, 1)) else collision_base
			_add_cliff_corner_arc(st, center, bevel_radius, 0.0, PI * 0.5, minf(n_east, minf(n_south, n_se)), top_y - bevel_radius, 4, rim_col)
		if wall_e and wall_n:
			var center := Vector3(origin.x + hx - bevel_radius, 0.0, origin.z - hz + bevel_radius)
			var n_ne := _cell_world_height_at(top[xz + Vector2i(1, -1)], Vector2(-hx, hz)) if top.has(xz + Vector2i(1, -1)) else collision_base
			_add_cliff_corner_arc(st, center, bevel_radius, -PI * 0.5, 0.0, minf(n_east, minf(n_north, n_ne)), top_y - bevel_radius, 4, rim_col)
		if wall_w and wall_s:
			var center := Vector3(origin.x - hx + bevel_radius, 0.0, origin.z + hz - bevel_radius)
			var n_sw := _cell_world_height_at(top[xz + Vector2i(-1, 1)], Vector2(hx, -hz)) if top.has(xz + Vector2i(-1, 1)) else collision_base
			_add_cliff_corner_arc(st, center, bevel_radius, PI * 0.5, PI, minf(n_west, minf(n_south, n_sw)), top_y - bevel_radius, 4, rim_col)
		if wall_w and wall_n:
			var center := Vector3(origin.x - hx + bevel_radius, 0.0, origin.z - hz + bevel_radius)
			var n_nw := _cell_world_height_at(top[xz + Vector2i(-1, -1)], Vector2(hx, hz)) if top.has(xz + Vector2i(-1, -1)) else collision_base
			_add_cliff_corner_arc(st, center, bevel_radius, PI, PI * 1.5, minf(n_west, minf(n_north, n_nw)), top_y - bevel_radius, 4, rim_col)

	mesh_inst.mesh = st.commit()
	mesh_inst.material_override = _cliff_mat()

func _bevel_corner_taper(s: float, taper_0: bool, taper_1: bool) -> float:
	var b := clampf(bevel_radius / maxf(CELL, 0.001), 0.01, 0.45)
	var span := maxf(b * 1.4, 0.001)
	var tp := 1.0
	if taper_0:
		var k0 := clampf(s / span, 0.0, 1.0)
		tp *= k0 * k0 * (3.0 - 2.0 * k0)
	if taper_1:
		var k1 := clampf((1.0 - s) / span, 0.0, 1.0)
		tp *= k1 * k1 * (3.0 - 2.0 * k1)
	return tp

func _add_beveled_flat_cliff_wall(
	st: SurfaceTool,
	edge_p0: Vector2,
	edge_p1: Vector2,
	y_bot: float,
	top_y: float,
	trim_0: bool,
	trim_1: bool,
	taper_0: bool,
	taper_1: bool,
	normal: Vector3,
	rim_col: Color
) -> void:
	var b := clampf(bevel_radius / maxf(CELL, 0.001), 0.01, 0.45)
	var s_min := b if trim_0 else 0.0
	var s_max := (1.0 - b) if trim_1 else 1.0
	if s_max <= s_min + 0.0001:
		return
	var stops: Array[float] = [s_min]
	for st_val: float in FLAT_STOPS:
		if st_val > s_min + 0.0005 and st_val < s_max - 0.0005:
			stops.append(st_val)
	stops.append(s_max)
	for i in range(stops.size() - 1):
		var s0 := stops[i]
		var s1 := stops[i + 1]
		var y1_a := top_y - bevel_radius * _bevel_corner_taper(s0, taper_0, taper_1)
		var y1_b := top_y - bevel_radius * _bevel_corner_taper(s1, taper_0, taper_1)
		# Never let the wall top dip below its base (shore banks: bevel sinks under the waterline)
		y1_a = maxf(y1_a, y_bot)
		y1_b = maxf(y1_b, y_bot)
		_add_cliff_wall_quad(
			st,
			edge_p0.lerp(edge_p1, s0),
			edge_p0.lerp(edge_p1, s1),
			y_bot,
			y_bot,
			y1_a,
			y1_b,
			normal,
			rim_col
		)

func _add_segmented_edge_cliff(
	st: SurfaceTool,
	cell: Vector3i,
	top: Dictionary,
	neigh_xz: Vector2i,
	self_p0: Vector2,
	self_p1: Vector2,
	neigh_p0: Vector2,
	neigh_p1: Vector2,
	normal: Vector3,
	top_bevel_drop: float,
	rim_col: Color,
	taper_0: bool = false,
	taper_1: bool = false
) -> void:
	var origin := map_to_local(cell)
	var self_id := get_cell_item(cell)
	var center_xz := Vector2(origin.x, origin.z)
	var has_n := top.has(neigh_xz)
	var n_cell: Vector3i = top[neigh_xz] if has_n else Vector3i.ZERO
	var segs := 10
	for i in segs:
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var sp0 := self_p0.lerp(self_p1, t0)
		var sp1 := self_p0.lerp(self_p1, t1)
		var np0 := neigh_p0.lerp(neigh_p1, t0)
		var np1 := neigh_p0.lerp(neigh_p1, t1)

		var drop0 := top_bevel_drop * _bevel_corner_taper(t0, taper_0, taper_1)
		var drop1 := top_bevel_drop * _bevel_corner_taper(t1, taper_0, taper_1)
		var y_top0 := _cell_world_height_at(cell, sp0) - drop0
		var y_top1 := _cell_world_height_at(cell, sp1) - drop1
		# Stairs already build their own curbs/stringers/back above origin.y — only generate
		# foundation cliff walls BELOW origin.y so _Cliffs never Z-fights with stair geometry!
		if self_id == TILE_STONE_STAIRS or self_id == TILE_WOOD_STAIRS:
			y_top0 = origin.y
			y_top1 = origin.y
		elif self_id == TILE_HALF_TERRACE:
			# Stop rock cliff cleanly below the stone coping lip (0.40..0.505)
			y_top0 = origin.y + 0.40
			y_top1 = origin.y + 0.40
		var y_bot0 := _cell_world_height_at(n_cell, np0) if has_n else collision_base
		var y_bot1 := _cell_world_height_at(n_cell, np1) if has_n else collision_base

		if maxf(y_top0 - y_bot0, y_top1 - y_bot1) > 0.03:
			_add_cliff_wall_quad(
				st,
				center_xz + sp0,
				center_xz + sp1,
				minf(y_bot0, y_top0),
				minf(y_bot1, y_top1),
				y_top0,
				y_top1,
				normal,
				rim_col
			)

func _add_cliff_wall_quad(
	st: SurfaceTool,
	p0: Vector2,
	p1: Vector2,
	y0_a: float,
	y0_b: float,
	y1_a: float,
	y1_b: float,
	normal: Vector3,
	rim_col: Color
) -> void:
	if maxf(y1_a - y0_a, y1_b - y0_b) < 0.02:
		return
	var a := Vector3(p0.x, y0_a, p0.y)
	var b := Vector3(p1.x, y0_b, p1.y)
	var c := Vector3(p1.x, y1_b, p1.y)
	var d := Vector3(p0.x, y1_a, p0.y)

	var u_a := a.x + a.z
	var u_b := b.x + b.z

	st.set_normal(normal)
	st.set_color(rim_col)
	st.set_uv(Vector2(u_a, -a.y) * cliff_uv_scale)
	st.set_uv2(Vector2(y1_a - a.y, a.y - y0_a))
	st.add_vertex(a)

	st.set_normal(normal)
	st.set_color(rim_col)
	st.set_uv(Vector2(u_b, -b.y) * cliff_uv_scale)
	st.set_uv2(Vector2(y1_b - b.y, b.y - y0_b))
	st.add_vertex(b)

	st.set_normal(normal)
	st.set_color(rim_col)
	st.set_uv(Vector2(u_b, -c.y) * cliff_uv_scale)
	st.set_uv2(Vector2(0.0, c.y - y0_b))
	st.add_vertex(c)

	st.set_normal(normal)
	st.set_color(rim_col)
	st.set_uv(Vector2(u_a, -a.y) * cliff_uv_scale)
	st.set_uv2(Vector2(y1_a - a.y, a.y - y0_a))
	st.add_vertex(a)

	st.set_normal(normal)
	st.set_color(rim_col)
	st.set_uv(Vector2(u_b, -c.y) * cliff_uv_scale)
	st.set_uv2(Vector2(0.0, c.y - y0_b))
	st.add_vertex(c)

	st.set_normal(normal)
	st.set_color(rim_col)
	st.set_uv(Vector2(u_a, -d.y) * cliff_uv_scale)
	st.set_uv2(Vector2(0.0, d.y - y0_a))
	st.add_vertex(d)

func _add_cliff_corner_arc(
	st: SurfaceTool,
	center: Vector3,
	radius: float,
	start_angle: float,
	end_angle: float,
	y0: float,
	y1: float,
	segments: int,
	rim_col: Color
) -> void:
	if y1 - y0 < 0.02:
		return
	var da := (end_angle - start_angle) / float(segments)
	var h_span := y1 - y0
	for i in segments:
		var a0 := start_angle + float(i) * da
		var a1 := start_angle + float(i + 1) * da
		var cos0 := cos(a0)
		var sin0 := sin(a0)
		var cos1 := cos(a1)
		var sin1 := sin(a1)

		var p0_bot := Vector3(center.x + radius * cos0, y0, center.z + radius * sin0)
		var p1_bot := Vector3(center.x + radius * cos1, y0, center.z + radius * sin1)
		var p1_top := Vector3(center.x + radius * cos1, y1, center.z + radius * sin1)
		var p0_top := Vector3(center.x + radius * cos0, y1, center.z + radius * sin0)

		var n0 := Vector3(cos0, 0.0, sin0)
		var n1 := Vector3(cos1, 0.0, sin1)
		var u0 := p0_bot.x + p0_bot.z
		var u1 := p1_bot.x + p1_bot.z

		st.set_normal(n0)
		st.set_color(rim_col)
		st.set_uv(Vector2(u0, -p0_bot.y) * cliff_uv_scale)
		st.set_uv2(Vector2(h_span, 0.0))
		st.add_vertex(p0_bot)

		st.set_normal(n1)
		st.set_color(rim_col)
		st.set_uv(Vector2(u1, -p1_bot.y) * cliff_uv_scale)
		st.set_uv2(Vector2(h_span, 0.0))
		st.add_vertex(p1_bot)

		st.set_normal(n1)
		st.set_color(rim_col)
		st.set_uv(Vector2(u1, -p1_top.y) * cliff_uv_scale)
		st.set_uv2(Vector2(0.0, h_span))
		st.add_vertex(p1_top)

		st.set_normal(n0)
		st.set_color(rim_col)
		st.set_uv(Vector2(u0, -p0_bot.y) * cliff_uv_scale)
		st.set_uv2(Vector2(h_span, 0.0))
		st.add_vertex(p0_bot)

		st.set_normal(n1)
		st.set_color(rim_col)
		st.set_uv(Vector2(u1, -p1_top.y) * cliff_uv_scale)
		st.set_uv2(Vector2(0.0, h_span))
		st.add_vertex(p1_top)

		st.set_normal(n0)
		st.set_color(rim_col)
		st.set_uv(Vector2(u0, -p0_top.y) * cliff_uv_scale)
		st.set_uv2(Vector2(0.0, h_span))
		st.add_vertex(p0_top)

func _cliff_mat() -> ShaderMaterial:
	if _cliff_material == null:
		var mat := ShaderMaterial.new()
		mat.shader = load(CLIFF_SHADER_PATH)
		mat.set_shader_parameter("tex_rock_albedo", _load_tex(ROCK_TEX_PATH))
		mat.set_shader_parameter("tex_rock_normal", _load_tex(ROCK_NORM_PATH))
		mat.set_shader_parameter("tex_rock_roughness", _load_tex(ROCK_ROUGH_PATH))
		mat.set_shader_parameter("tex_grass", _load_tex(TEX_PATHS[0]))
		mat.set_shader_parameter("uv_scale", cliff_uv_scale)
		mat.set_shader_parameter("normal_depth", 1.35)
		mat.set_shader_parameter("roughness_scale", 1.0)
		mat.set_shader_parameter("top_blend_height", 0.26)
		mat.set_shader_parameter("top_blend_strength", 0.42)
		_cliff_material = mat
	return _cliff_material

func _cells_hash() -> int:
	var h := 0
	for cell in get_used_cells():
		h = hash([h, cell.x, cell.y, cell.z, get_cell_item(cell), get_cell_item_orientation(cell)])
	return h

func _paint_default_layout() -> void:
	clear()
	for z in range(-7, 7):
		for x in range(-7, 7):
			set_cell_item(Vector3i(x, 0, z), TERRAIN_GRASS)
	for z in range(-7, -3):
		for x in range(-6, -2):
			set_cell_item(Vector3i(x, 0, z), TERRAIN_FOREST)
	for z in range(2, 6):
		for x in range(1, 5):
			set_cell_item(Vector3i(x, 0, z), TERRAIN_MEADOW)
	for z in range(-6, 6):
		set_cell_item(Vector3i(-1, 0, z), TERRAIN_COBBLE)
		set_cell_item(Vector3i(0, 0, z), TERRAIN_COBBLE)
	set_cell_item(Vector3i(-1, 0, 6), TILE_COBBLE_CORNER, _ortho_for_rot(0))
	set_cell_item(Vector3i(0, 0, 6), TILE_COBBLE_CORNER, _ortho_for_rot(3))
	set_cell_item(Vector3i(-1, 0, -7), TILE_COBBLE_CORNER, _ortho_for_rot(1))
	set_cell_item(Vector3i(0, 0, -7), TILE_COBBLE_CORNER, _ortho_for_rot(2))
	_snapshot_cells()
	_rebuild_id_map()
