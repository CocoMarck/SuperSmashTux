@abstract
class_name Platform
extends StaticBody3D

## Clase abstracta papa de las plataformas del juego.
## Centraliza el registro en grupo y el calculo de la cara superior via collision shape.
## Las plataformas se definen con un BoxShape3D. Si el `$CollisionShape3D` no tiene de shape `BoxShape3D`, da crash.

# Constantes del script.
const GROUP_NAME := &"platforms"

# Propiedades privadas | Forma de la plataforma.
@onready var _collision_shape: CollisionShape3D = $CollisionShape3D

# Propiedades privadas | Getter
var _box: BoxShape3D:
	get:
		return _collision_shape.shape as BoxShape3D

# Funciones | Inicializar.
func _ready() -> void:
	'''
	Apuntar la plataforma al grupo comun. Es un solo grupo pa todas; de que tipo es cada una
	lo dice su clase, no el grupo. Si un hijo sobrescribe _ready() tiene que llamar super()
	o la plataforma se queda fuera del grupo y nadie la va a ver.
	'''
	assert(_collision_shape.shape is BoxShape3D, 
		"The shape in CollisionShape needs a BoxShape3D")
	add_to_group(GROUP_NAME)

# Funciones propias.
func get_top_y() -> float:
	'''
	Altura (Y global) de la cara superior de la plataforma, segun su caja.
	Ojo que esto ignora la rotacion; pa saber si algo anda encima de una plataforma inclinada,
	usa is_above_surface() en vez de esta.
	'''
	return get_aabb_global().end.y

func get_surface_normal() -> Vector3:
	'''
	Normal global de la cara +Y de la plataforma. Es el "para arriba" propio de la plataforma,
	asi que si esta inclinada, la normal viene inclinada igual.
	'''
	if _collision_shape == null:
		return Vector3.UP
	return _collision_shape.global_basis.y.normalized()

func is_above_surface(global_point: Vector3, margin: float = 0.0) -> bool:
	'''
	Saber si un punto global cae del lado de afuera de la cara +Y de la plataforma.
	Se trabaja con el plano de esa cara, no con alturas Y a pelo, asi la rotacion no estorba.
	El margin es una tolerancia en unidades globales pa perdonar al que anda pegadito a la superficie.
	'''
	var normal := get_surface_normal()
	var half_height: float = ( 
		(_box.size.y * 0.5) * _collision_shape.global_basis.get_scale().y)
	var surface_point: Vector3 = _collision_shape.global_position + (normal * half_height)
	return (global_point - surface_point).dot(normal) >= -margin

func get_aabb_global() -> AABB:
	'''
	Caja global de la plataforma, respetando escala y posición del colision shape.
	'''
	var size: Vector3 = _box.size * _collision_shape.global_basis.get_scale()
	return AABB(_collision_shape.global_position - size * 0.5, size)
