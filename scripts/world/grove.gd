# A set of the countryside's plants, and the places chosen for them. Fill it with plant(), then
# grow() draws everything, many copies of each shape at once.
class_name Grove
extends RefCounted

enum Kind { PINE, TALL_PINE, BIRCH, OAK, AUTUMN, BUSH, AUTUMN_BUSH, ROCK, FAR_PINE, FAR_OAK }

# Shapes are modelled once and shared.
static var _shapes: Dictionary[Kind, Array] = {}

var _places: Dictionary[ArrayMesh, Array] = {}
var _far: Dictionary[ArrayMesh, bool] = {}


static func shapes(kind: Kind) -> Array:
	if not _shapes.has(kind):
		var random := RandomNumberGenerator.new()
		random.seed = 41 + kind
		var made: Array = []
		for i in (3 if kind < Kind.BUSH else 2):
			match kind:
				Kind.PINE:
					made.append(Flora.pine(random, 8.0 + i, 10, 8))
				Kind.TALL_PINE:
					made.append(Flora.pine(random, 13.0 + i * 1.5, 14, 8))
				Kind.BIRCH:
					made.append(Flora.birch(random, 6.5 + i * 0.6, 420))
				Kind.OAK:
					made.append(Flora.broadleaf(random, 6.0 + i * 0.5, 480))
				Kind.AUTUMN:
					made.append(Flora.broadleaf(random, 5.5 + i * 0.5, 480, true))
				Kind.BUSH:
					made.append(Flora.bush(random, 0.75))
				Kind.AUTUMN_BUSH:
					made.append(Flora.bush(random, 0.65, true))
				Kind.ROCK:
					made.append(Flora.rock(random))
				Kind.FAR_PINE:
					made.append(Flora.pine(random, 11.0 + i * 2.0, 5, 6))
				Kind.FAR_OAK:
					made.append(Flora.broadleaf(random, 7.0 + i, 70))
		_shapes[kind] = made
	return _shapes[kind]


func plant(kind: Kind, random: RandomNumberGenerator, place: Transform3D) -> void:
	var here := shapes(kind)
	var mesh: ArrayMesh = here[random.randi() % here.size()]
	if not _places.has(mesh):
		_places[mesh] = []
		_far[mesh] = kind >= Kind.FAR_PINE
	_places[mesh].append(place)


func grow(parent: Node, chunk: float) -> void:
	for mesh in _places:
		var far := _far[mesh]
		# Far woods are drawn in big squares and cast no shadows.
		Foliage.plant(parent, mesh, Flora.material(), _places[mesh], chunk * 4.0 if far else chunk,
				not far)
