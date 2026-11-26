shader_type canvas_item;
render_mode blend_add;

// Resplandor suave alrededor de la parte llena de una barra horizontal.
// Se dibuja en un rectángulo que rodea la barra con un margen de «margin» píxeles.

uniform vec4 glow_color : source_color = vec4(0.4, 0.75, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 2.0) = 0.8;
uniform float radius = 6.0;   // hasta dónde llega el resplandor, en píxeles
uniform float margin = 6.0;   // espacio extra alrededor de la barra
uniform vec2 bar_size = vec2(440.0, 6.0);
uniform float fill : hint_range(0.0, 1.0) = 1.0;

void fragment() {
    // Posición en píxeles respecto a la esquina superior izquierda de la barra.
    vec2 p = UV * (bar_size + vec2(margin * 2.0)) - vec2(margin);

    // Distancia de ese punto al rectángulo lleno (0 si está dentro).
    vec2 half_size = vec2(bar_size.x * fill, bar_size.y) * 0.5;
    vec2 q = abs(p - half_size) - half_size;
    float dist = length(max(q, vec2(0.0)));

    // Caída suave que llega a cero a la distancia «radius».
    float glow = pow(clamp(1.0 - dist / radius, 0.0, 1.0), 2.0) * intensity;
    glow *= step(0.001, fill);

    // COLOR ya incluye el modulate del nodo y de sus padres.
    COLOR = vec4(glow_color.rgb * COLOR.rgb, glow * glow_color.a * COLOR.a);
}