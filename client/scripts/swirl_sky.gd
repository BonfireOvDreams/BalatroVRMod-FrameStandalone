class_name SwirlSky
extends Node3D
## The game's paint swirl all around you, in the colours the game's own background has right now.
## It is painted once into a small picture (not per eye and pixel, which would cost the headset a lot)
## and laid over a distant sphere: one swirl ahead of you, its mirror image behind you, no seam.

const SIZE := 1024
const RADIUS := 60.0

var calm := false                 # Calm Lights: slower
var dim := 0.0                    # 0 .. 1: the last hand goes dark
var _view: SubViewport
var _paint: ShaderMaterial
var _time := 0.0
var _frame := 0
var every := 2                    # painted anew every so many frames (it moves slowly)
var _now := [Color(0.87, 0.27, 0.23), Color(0.0, 0.42, 0.71), Color(0.09, 0.14, 0.15), 1.0]
var _goal := _now.duplicate()


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(SIZE, SIZE)
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	var rect := ColorRect.new()
	rect.size = Vector2(SIZE, SIZE)
	_paint = ShaderMaterial.new()
	_paint.shader = Shader.new()
	_paint.shader.code = PAINT
	rect.material = _paint
	_view.add_child(rect)

	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = RADIUS
	mesh.height = RADIUS * 2.0
	ball.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = SKY
	mat.set_shader_parameter("picture", _view.get_texture())
	ball.material_override = mat
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)
	visible = false


## The game's background colours ("background" in the state message).
func set_colours(data: Dictionary) -> void:
	for i in 3:
		var c = data.get(["c", "l", "d"][i])
		if c is Array and c.size() >= 3:
			_goal[i] = Color(c[0], c[1], c[2])
	_goal[3] = clampf(float(data.get("contrast", 1.0)), 0.5, 4.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta * (0.35 if calm else 1.0)
	_frame += 1
	if _frame % every != 0:
		return
	var k := 1.0 - exp(-6.0 * delta * every)
	for i in 3:
		_now[i] = (_now[i] as Color).lerp(_goal[i], k)
		_paint.set_shader_parameter("colour_%d" % (i + 1), Vector3(_now[i].r, _now[i].g, _now[i].b))
	_now[3] = lerpf(_now[3], _goal[3], k)
	_paint.set_shader_parameter("contrast", _now[3])
	_paint.set_shader_parameter("time", _time)
	_paint.set_shader_parameter("brightness", 0.7 * (1.0 - 0.7 * dim))
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


const PAINT := """
shader_type canvas_item;
render_mode unshaded;
uniform vec3 colour_1 = vec3(0.87, 0.27, 0.23);
uniform vec3 colour_2 = vec3(0.0, 0.42, 0.71);
uniform vec3 colour_3 = vec3(0.09, 0.14, 0.15);
uniform float contrast = 1.0;
uniform float brightness = 0.7;
uniform float time = 0.0;

void fragment() {
	vec2 uv = (UV - 0.5) * 2.0;             // length 1: straight up, down, left and right of you
	float len = length(uv);
	float angle = atan(uv.y, uv.x) + time * 0.03 - 2.8 * len;
	uv = vec2(cos(angle), sin(angle)) * len * 15.0;
	vec2 uv2 = vec2(uv.x + uv.y);
	float speed = time * 0.9;
	for (int i = 0; i < 5; i++) {
		uv2 += sin(max(uv.x, uv.y)) + uv;
		uv += 0.5 * vec2(cos(5.1123 + 0.353 * uv2.y + speed * 0.131), sin(uv2.x - 0.113 * speed));
		uv -= cos(uv.x + uv.y) - sin(uv.x * 0.711 - uv.y);
	}
	float cm = 0.25 * contrast + 1.45;
	float paint = clamp(length(uv) * 0.035 * cm, 0.0, 2.0);
	float c1 = max(0.0, 1.0 - cm * abs(1.0 - paint));
	float c2 = max(0.0, 1.0 - cm * abs(paint));
	float c3 = 1.0 - min(1.0, c1 + c2);
	float base = 0.3 / contrast;
	COLOR = vec4((base * colour_1 + (1.0 - base) * (colour_1 * c1 + colour_2 * c2 + colour_3 * c3)) * brightness, 1.0);
}
"""

const SKY := """
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
uniform sampler2D picture : source_color, filter_linear, repeat_disable;
varying vec3 dir;

void vertex() { dir = VERTEX; }

void fragment() {
	vec3 d = normalize(dir);
	float r = acos(clamp(-d.z, -1.0, 1.0)) / (PI * 0.5); // 0 ahead, 1 beside you, 2 behind you
	r = r > 1.0 ? 2.0 - r : r;
	ALBEDO = texture(picture, 0.5 + 0.499 * r * vec2(d.x, -d.y) / max(length(d.xy), 0.0001)).rgb;
}
"""
