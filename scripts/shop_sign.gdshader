shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D sign_atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying flat float board_row;
void vertex() {
    board_row = float(INSTANCE_ID % 4);
}
void fragment() {
    vec2 uv = vec2(UV.x, (clamp(UV.y, 0.03, 0.97) + board_row) * 0.25);
    ALBEDO = texture(sign_atlas, uv).rgb;
    ROUGHNESS = 0.95;
}
