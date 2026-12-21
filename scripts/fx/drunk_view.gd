class_name DrunkView
extends CanvasLayer
## What the owner sees after a few glasses (owner question 2026-12-14, "can I get drunk?": it was only a slight
## sway). Under the HUD (layer -1, over the 3D view): the picture swims, splits into a drifting double image and
## darkens at the edges, all growing with Player.drunk (0..3). Hiccups now and then past HICCUP_FROM.
## Off (hidden, no cost) when sober. The wobble follows Settings.motion; the double image does not.

const SHADER := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float amount = 0.0;  // 0 sober .. 1 very drunk
uniform float wobble = 1.0;  // Settings.motion
uniform float high = 0.0;    // 0 straight .. 1 very high (a joint)
void fragment() {
	vec2 uv = SCREEN_UV;
	float a = amount;
	uv += vec2(sin(uv.y * 7.0 + TIME * 1.3), cos(uv.x * 6.0 + TIME * 1.1)) * 0.005 * a * wobble;
	vec2 off = vec2(sin(TIME * 0.8), cos(TIME * 0.63)) * 0.022 * a;
	vec3 c = textureLod(screen, uv, a * 0.5).rgb;
	vec3 ghost = textureLod(screen, uv + off, a * 0.9).rgb;
	c = mix(c, ghost, 0.42 * clamp(a * 1.4, 0.0, 1.0));
	float d = distance(SCREEN_UV, vec2(0.5));
	c *= 1.0 - smoothstep(0.3, 0.85, d) * 0.55 * a;
	c = mix(c, c * vec3(1.06, 1.0, 0.9), a * 0.5); // a warm whisky tint
	// high: colours swell and slowly breathe, the edges of the view go bloodshot red
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(l), c, 1.0 + 0.6 * high);
	c *= 1.0 + 0.05 * high * sin(TIME * 0.7);
	float rim = smoothstep(0.32, 0.8, d) * high;
	c = mix(c, c * vec3(1.25, 0.45, 0.42), rim * 0.7);
	COLOR = vec4(c, 1.0);
}
"""
const START := 0.35      ## drunk below this: nothing on screen
const FULL := 2.4        ## drunk at which the effect is at its strongest
const HICCUP_FROM := 1.2

var player: Player
var amount := 0.0 ## the effect strength shown (tests)
var _rect: ColorRect
var _mat: ShaderMaterial
var _hiccup_t := 6.0


func _init(p: Player) -> void:
	player = p
	name = "DrunkView"
	layer = -1


func _ready() -> void:
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_rect.material = _mat
	add_child(_rect)
	visible = false


static func strength(drunk: float) -> float:
	return clampf((drunk - START) / (FULL - START), 0.0, 1.0)


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	amount = strength(player.drunk)
	var h := clampf(player.high / 1.4, 0.0, 1.0)
	visible = amount > 0.005 or h > 0.02
	if visible:
		_mat.set_shader_parameter("amount", amount)
		_mat.set_shader_parameter("high", h)
		_mat.set_shader_parameter("wobble", Settings.motion)
	if player.drunk >= HICCUP_FROM:
		_hiccup_t -= delta
		if _hiccup_t <= 0.0:
			_hiccup_t = randf_range(5.0, 11.0) / maxf(1.0, player.drunk - 0.5)
			Game.sfx("hiccup", player.global_position, -6.0, 0.15)
			player.set("_dip", -0.06) # the head jumps up with it (_dip is a downward dip in metres)
	else:
		_hiccup_t = 6.0
