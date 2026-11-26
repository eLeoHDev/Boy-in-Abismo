extends Resource
class_name DatosSusto
## Datos de un tipo de susto. Se crea un archivo .tres por cada tipo
## (clic derecho > Crear nuevo > Resource > DatosSusto).

## Imagen del screamer.
@export var texture: Texture2D

@export_group("Estado de susto")
## Segundos que el jugador queda paralizado y asustado cuando termina el screamer.
@export_range(0.5, 15.0, 0.1) var scared_duration := 3.0
## Velocidad a la que corre el tiempo de la partida durante ese estado (valor fijo).
@export_range(1.0, 8.0, 0.5) var time_multiplier := 8.0
