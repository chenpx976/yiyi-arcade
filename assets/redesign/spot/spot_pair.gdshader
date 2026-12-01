shader_type canvas_item;
uniform sampler2D alternate : source_color, filter_linear_mipmap;
uniform bool change_0 = false;
uniform vec4 region_0;
uniform bool change_1 = false;
uniform vec4 region_1;
uniform bool change_2 = false;
uniform vec4 region_2;
uniform bool change_3 = false;
uniform vec4 region_3;
uniform bool change_4 = false;
uniform vec4 region_4;
uniform bool change_5 = false;
uniform vec4 region_5;
float patch(vec2 uv, vec4 r) {
 vec2 a = smoothstep(r.xy, r.xy + vec2(0.006), uv);
 vec2 b = 1.0 - smoothstep(r.xy + r.zw - vec2(0.006), r.xy + r.zw, uv);
 return a.x * a.y * b.x * b.y;
}
void fragment() {
 float m = 0.0;
 if (change_0) m = max(m, patch(UV, region_0));
 if (change_1) m = max(m, patch(UV, region_1));
 if (change_2) m = max(m, patch(UV, region_2));
 if (change_3) m = max(m, patch(UV, region_3));
 if (change_4) m = max(m, patch(UV, region_4));
 if (change_5) m = max(m, patch(UV, region_5));
 COLOR = mix(texture(TEXTURE, UV), texture(alternate, UV), m);
}
