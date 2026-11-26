extends Node2D
class_name Cuerda
## «La cuerda»: haz de luz que sube desde la llave hacia el cielo.
## Solo se ve mientras el jugador está en la zona de la llave; al cambiar de zona
## se desvanece, para no mostrar un haz cuyo origen no se ve.


# --- Parámetros ---

@export_range(2.0, 40.0, 1.0) var beam_width := 14.0
@export_range(0.05, 2.0, 0.05) var fade_duration := 0.35
## Velocidad media de las partículas, en píxeles por segundo.
@export_range(1.0, 60.0, 1.0) var particle_speed := 15.0


# --- Nodos ---

@onready var haz: ColorRect = $Haz
@onready var particulas: GPUParticles2D = $Particulas


# --- Variables de estado ---

var _camera: Vista = null
var _zone := Vector2i.ZERO
var _tween: Tween


func _ready() -> void:
	_camera = get_viewport().get_camera_2d() as Vista

	if _camera == null:
		push_warning("La cuerda no encontró la cámara «Vista»: quedará siempre visible.")
		return

	_zone = _camera.obtener_zona(global_position)
	_ajustar_altura()

	_camera.zona_cambiada.connect(_al_cambiar_zona)

	# La cámara todavía no inició su zona actual, así que se calcula con el jugador.
	var player_zone := _camera.obtener_zona(_camera.player.global_position)
	_mostrar(player_zone == _zone, false)


# --- Forma del haz ---

# El haz llega hasta el borde superior de su zona y las partículas
# viven lo justo para recorrerlo.
func _ajustar_altura() -> void:
	var zone_top := _zone.y * _camera.zone_size.y
	var height := maxf(global_position.y - zone_top, 8.0)

	haz.size = Vector2(beam_width, height)
	haz.position = Vector2(-beam_width / 2.0, -height)

	var particle_material := particulas.process_material as ParticleProcessMaterial
	if particle_material != null:
		particle_material.initial_velocity_min = particle_speed * 0.7
		particle_material.initial_velocity_max = particle_speed * 1.3

	particulas.lifetime = height / particle_speed
	particulas.amount = maxi(int(height / 8.0), 4)
	# Al empezar (o reaparecer) ya está «llena» de partículas.
	particulas.preprocess = particulas.lifetime
	particulas.visibility_rect = Rect2(
		-beam_width, -height, beam_width * 2.0, height + 8.0
	)


# --- Visibilidad por zona ---

func _al_cambiar_zona(new_zone: Vector2i) -> void:
	_mostrar(new_zone == _zone)


func _mostrar(show_beam: bool, animated := true) -> void:
	if is_instance_valid(_tween):
		_tween.kill()

	var target_alpha := 1.0 if show_beam else 0.0

	if show_beam:
		visible = true
		particulas.restart()

	if not animated:
		modulate.a = target_alpha
		visible = show_beam
		return

	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", target_alpha, fade_duration)

	if not show_beam:
		_tween.tween_callback(hide)
