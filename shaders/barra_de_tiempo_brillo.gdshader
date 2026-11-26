
shader_type canvas_item;

uniform vec4 glow_color : source_color = vec4(0.0, 0.8, 1.0, 1.0);
uniform float glow_intensity : hint_range(0.0, 5.0) = 1.5;
uniform float glow_size : hint_range(1.0, 10.0) = 3.0;

void fragment() {
    COLOR = texture(TEXTURE, UV) * COLOR;
}

void light() {
    LIGHT = vec4(glow_color.rgb * glow_intensity, glow_color.a);
}
