shader_type canvas_item;
render_mode blend_add;

// Haz vertical de luz: una línea central brillante con un resplandor suave a los lados.
// Es opaco abajo (origen) y se desvanece hacia arriba.

uniform vec4 beam_color : source_color = vec4(0.55, 0.8, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 3.0) = 1.0;
uniform float core_width : hint_range(0.01, 1.0) = 0.12;      // ancho de la línea central
uniform float halo_strength : hint_range(0.0, 1.0) = 0.35;    // fuerza del resplandor lateral
uniform float fade_power : hint_range(0.1, 4.0) = 1.5;        // qué tan rápido se desvanece hacia arriba

void fragment() {
    float x = abs(UV.x - 0.5) * 2.0;                 // 0 en el centro, 1 en los bordes
    float core = smoothstep(core_width, 0.0, x);
    float halo = pow(1.0 - x, 2.0) * halo_strength;
    float fade = pow(UV.y, fade_power);              // UV.y = 1 abajo, 0 arriba

    float light = clamp((core + halo) * fade * intensity, 0.0, 1.0);

    // COLOR ya incluye el modulate del nodo y de sus padres.
    COLOR = vec4(beam_color.rgb * COLOR.rgb, light * beam_color.a * COLOR.a);
}
