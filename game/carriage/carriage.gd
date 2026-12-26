# The carriage interior in blockout (card #42; docs/arquitetura.md, sections 7
# and 9): the cabin where the door happens, loaded the whole game inside the
# world's SubViewport. It only shows what the core decided: the gap opens and
# the lantern is raised toward the door while the visitor there has been
# investigated with them in this encounter, and both go back when the visitor
# leaves the door (decided by Leonardo on 15/12); when an action sent the
# visitor away, both stay for the departure, and the gap or the lantern that
# action paid for comes too (cards #74 and #86). Since card #94 every answer
# holds them, but for whoever goes in: the door swings wide, they cross the
# cabin in a moment of dark, and the gap and the lantern go back in it (card
# #215, game/carriage/way_in_dark.gd). Outside stands the
# stage of the region (#48): the door is at the back of the carriage, which
# rides away from it, and a window in each side wall shows the layers passing
# (decided by Leonardo on 16/12). There is no window to the front: the road
# ahead is never seen.
# The walls, the door, the bench, the hatch, the lantern and the periscope are
# models made in Blender by script (cards #117 and #124, tools/blender/), in palette tones: the relief
# takes the lantern's light and shadow. All but the lantern wear a texture of
# wood, iron, leather or brass over the tone, given at import by
# game/carriage/cabin_model_import.gd (card #123, a Proposal). The floor and the roof are still boxes with the art of card #76. The
# collision is still boxes too, under Walls. The flame on the lantern's wick is
# the game's, not the model's: it is the only place the player reads the oil
# (card #57), shrinking and dimming the cabin as it burns, and gone when the
# lantern is out. The cabin then stays dim but in sight, as eyes used to the
# dark would have it (decided by Leonardo on 19/12, card #116): with only the
# scene's ambient light, the whole picture fell on the palette's darkest tone
# and looked like textures that did not load. The light burns inside the
# lantern's body, so the body casts no shadow. At a stop (card #55) the lantern
# goes to the right window, where the view stands, and stays there until the
# carriage leaves or it is raised at a visitor. While the player is at the
# window's post it is held out through the opening, where they see its flame;
# once they get up it hangs inside again, within the sight's reach, and carried
# to that post it stays inside the wall (card #108). Raised at the door, it is
# held left of the gap's line of sight, beside the door (cards #76 and #88): in
# the line, the sprite of #76 hid the visitor, and the model is as wide.
# Whenever the player holds it (carried, raised at the door, held out of the
# window) the left hand holds it (card #120): the gloved fist of
# tools/blender/hand.py closes around the bail, turned as if its forearm reached
# back to a shoulder below the eyes, and the lantern hangs straight down from
# the fist, whichever way the head turns. The fist floats, without the arm: the
# sleeve did not meet the glove and looked crude (Matheus, 21/12). Got up from the door with it raised, the player carries it
# again, and raises it again back at the door: nobody held it beside the door.
# In hand it is pulled back near a wall or the roof (card #122), and off the
# bench and the floor where the player sits or crouches (card #125): 0.45 m ahead of
# eyes that stop 0.18 m from a wall, it stood outside with its light, and the
# cabin went dark.
# The roots on the left
# wall are a Proposal that waits for card #17 (what the living carriage is);
# deleting the Roots node removes them.
# The cabin is 2.4 x 4.8 m since card #128 (it was 2 x 2): it grew away from the
# door, so the door, the windows, the periscope and the hatch keep their places
# together, each measured from the others, and the bench went back with its wall.
# What stands between them (tools/blender/furniture.py) is decoration, with boxes
# of its own to bump into (Cabin/Furniture), which the lantern in hand keeps off.
# Around it stands the carriage as seen from outside (carriage_exterior.gd).
# The player walks the cabin (card #88, game/carriage/cabin_walker.gd) and stops
# at its posts (at the refuge the door stands open, with nobody knocking, and
# the player walks out to the camp, card #97, game/refuge/camp.gd): the door, the right window, the periscope hanging from the roof
# and the hatch in the roof. Each has a spot for the eyes and something the
# sight finds (an Area3D on the usable layer, its use in the "use" meta);
# the window's spot leans into the opening and narrows the view (its "fov"
# meta), so the stop, the stage's sky and a face at the glass fill it (card
# #108, measured by tests/game/test_window_framing.gd);
# game/carriage/posts.gd decides when they can be used. The lantern is picked
# up from its hook and carried in the hand; the hand and where the lantern is
# carried are only the screen's (the core never reads them).
# At the door (card #83) the player's right hand rises from the bottom of the
# screen toward the door, until the door's screen sends them back. Since card
# #121 it is a 3D glove (tools/blender/open_hand.py) that hangs from the eyes:
# the painted one had another line and another light than the fist beside it. It
# has no arm either, so the bottom edge of the picture cuts its cuff. Its
# material (open_glove.tres) draws it nearer the eyes than it is, in front of a
# door the body leans on, and glows faintly, to be seen with the lantern out.
# The plaques are the interface's.
# A knock shakes the door and shakes dust from its top, again every few seconds
# while nobody is at the door, for the player at the back of the cabin or
# playing without sound (docs/brainstorm.md, "Andar pela cabine e os postos").
# The door also muffles the voice of whoever is beyond it (card #46): the Door
# bus's low-pass, which the Voices bus goes through (docs/arquitetura.md,
# section 12), opens as the door swings, so the gap lets the voice in. What sounds
# outside, on the Exterior bus, opens with it too, and at the hatch, where the
# head is over the roof (card #189).
# With the lantern raised at the shut door, eyes that catch its light glint
# between the planks (card #73): the core counts that shine as seen, and the
# player saw nothing. Asking for the open gap instead made the tell cost two
# actions, and impostors ran out of patience before showing their N.
# With nobody at the door the player opens it to watch the road behind (card #158),
# past the gap, and the lantern in hand goes down as under the map: held up, it hid
# a third of the road. A knock shuts it at once: swinging shut, it would show for
# free the face the gap is paid for. The Apresentador's applause (card #159) shakes
# the door and brings dust down with each clap, more the nearer he is: it is how a
# player without sound knows it. The dust has emitters of its own, in turns, since
# near the door the claps come before it has fallen; with the door open there is none:
# it would fall between the eyes and the road.
# In the Feira's siege (card #49) the crowd's hands bang on the door, quicker
# and harder than a knock, while nobody is at it, and each bang jolts the cabin
# around the player: the carriage rocks with the crowd.
# The scene of the one taken (card #150, game/carriage/taken_scene.gd) borrows the
# door and the flame while it lasts: the door swings by itself, the flame gutters,
# and for a moment there is no light at all, not even the eyes' used to the dark.
# Decoration (section 6): it touches no rule and draws from no generator.
# Left out on purpose: the red accent mark on the flame (the shader card, #40),
# the door's and the flame's sound, which come with their cards, and letting the
# outside in by the windows: only the door and the hatch do.
extends Node3D

const Stage := preload("res://game/stage/stage.gd")
const Portrait := preload("res://game/door/portrait.gd")
## The door shook under a knock (by the visitor's id), a shove of the contest
## (SHOVE) or the siege's hands (HANDS), this hard against a calm knock's:
## game/sound/game_sounds.gd makes it heard.
signal knocked(by: StringName, strength: float)

const SHOVE := &"shove"
const HANDS := &"hands"
const DOOR_GAP := &"investigation.door_gap"
const LANTERN := &"investigation.lantern"
## How far the door swings out for the gap. 26°, decided by Matheus on 16/12
## (card #71) from the angle comparison: the 14° of the blockout showed half the
## face and no lightning shadow at all; past 40° the door frame cuts the
## portrait and nothing is gained.
const GAP_ANGLE := deg_to_rad(26.0)
## How far it swings for whoever goes in, let or forcing it (card #94), while
## they go: past square, since at 80° the leaf still covered a shoulder of
## whoever stood in the middle of the opening (card #115).
const OPEN_ANGLE := deg_to_rad(120.0)
## How far the player opens it to watch the road (card #158, a Proposta): at the
## gap's 26° what is left of the road is a strip a hand wide.
const ROAD_ANGLE := deg_to_rad(60.0)
## How far the Door bus lets the voice through (card #46, Proposta, tuned by
## ear): shut, only the murmur's low half, as the bus was laid out; at the gap,
## the voice whole but dull; open, nothing in the way.
const MUFFLE_SHUT_HZ := 800.0
const MUFFLE_GAP_HZ := 6000.0
const MUFFLE_OPEN_HZ := 20500.0
## The same for the Exterior bus with the door shut (card #189, Proposta): the rain
## loses its hiss, some 3 dB. Dulled as much as the voice, the scream would lose
## 11 dB, and it tells the player what happened.
const OUTSIDE_SHUT_HZ := 1200.0
## How quickly the door and the lantern reach where the core put them.
const SETTLE_RATE := 6.0
## How each flame of the core burns in the cabin, against a full lantern: the
## size of the flame, the strength of its light, and how much it wavers.
const FLAME_LOOKS: Dictionary[StringName, Vector3] = {
	RunRules.FLAME_FULL: Vector3(1.0, 1.0, 1.0),
	RunRules.FLAME_LOW: Vector3(0.7, 0.6, 1.5),
	RunRules.FLAME_DYING: Vector3(0.45, 0.3, 3.0),
	RunRules.FLAME_OUT: Vector3.ZERO,
}
## The light's colour as a draught takes the flame down, and how much the flame itself
## leans for each metre its light does (card #206).
const LOW_LIGHT := Color(1.0, 0.6, 0.32)
const FLAME_LEAN := 9.0
## Farther than this in one frame, in metres, the lantern was put elsewhere, not swung there.
const PUT_ELSEWHERE := 0.15
## The ambient light with the flame out (card #116), and how quickly the eyes get
## used to it. Picked by the picture: the shapes and the boards show, and
## the picture as a whole is still darker than with a dying flame (tests/render/
## render_test_cabin_dark.gd). While a flame burns, the scene's own value holds.
## It was 2.0 in the short cabin: from the door a dying flame hardly reaches the
## bench of the longer one (card #128), and putting it out lit that end up.
const DARK_AMBIENT := 1.1
const DARK_RATE := 2.0
## How far from the middle of the cabin (to each side, and up from the floor)
## the lantern in hand may be: the relief of the walls comes in to 1.135 m and
## the hatch down to 1.79 m, less the lantern and the fist over it (card #122).
## Toward the door as z, toward the back wall HAND_ROOM_BACK (card #128).
const HAND_ROOM := Vector3(1.06, 1.57, 0.86)
const HAND_ROOM_BACK := 3.66
## Walking out to the refuge's camp (card #97) the lantern leaves that room by
## the door: where the player stands (z) as it begins to, and once it is all out.
const HAND_LEAVES := -0.55
const HAND_OUT := -1.45
## How far to the side of the door the player is off its steps, and it is out.
const HAND_DOORWAY := Vector2(0.35, 0.6)
## How far short of what stands in the camp the lantern in hand stops.
const HAND_OUTSIDE := 0.14
## How far off a piece of furniture the lantern's middle stays, to the side and
## past its ends, and how fast its room opens again beyond them, in metres to
## the side for each along the cabin (card #128).
const HAND_CLEAR := 0.11
const HAND_OPENS := 1.0
## Seated or crouched (card #125) the eyes are among the bench's leather, and the
## lantern also keeps off the bench's back and between its side boards.
const BENCH_BACK := 3.455
const BENCH_SIDE := 0.68
## How high the lantern's middle hangs over the floor and over the seat, and
## where, coming to the bench, it goes up from one to the other, on foot too. Held
## low in front of the seat instead, it left the leather, half the picture, in the
## dark.
const OVER_FLOOR := 0.14
const OVER_SEAT := 0.59
## Whoever rides on the bench (card #126) is a nearer wall, as the furniture is:
## how far from the middle of their seat the lantern's middle stays, to the side;
## where along the cabin it stops before their chest, and before their knees when
## held as low; and the heights between which it goes from one to the other: closer
## together, the lantern leapt.
const RIDER_SIDE := 0.35
const RIDER_CHEST := 3.08
const RIDER_KNEES := 2.84
const RIDER_LAP := Vector2(0.6, 0.9)
## From how far to the side of them the player is beside them and not in front.
const RIDER_BESIDE := Vector2(0.18, 0.42)
## Where it stops before whoever is on their feet (card #202), at any height.
const RIDER_STANDS := 2.45
const SEAT_NEAR := 2.92
const SEAT_FRONT := 3.17
## Pulled back by a wall farther than this, the lantern also goes down, as much
## as it is still pulled: at the height of the eyes the fist would stand in the
## middle of the view. Up to here the flame, where the oil is read, is in sight.
const PULLED_LEVEL := 0.17
## Pushed sideways by a wall beside the player, the fist slides toward the middle
## of the view: it goes down as much, up to this, which keeps the lantern in the picture.
const SIDE_DROP := 0.1
## How far back from the bail the glove's cuff also needs that room: its 0.18 m
## (tools/blender/hand.py) less what the room already leaves for the fist.
const CUFF_REACH := 0.13
## How far below its place at the door the right hand waits, in metres: out of
## the picture (the scene's transform is where it reaches the door).
const HAND_DROP := 0.32
## This close to the bottom of its way the hand is put away: easing toward it, it
## never quite arrives.
const HAND_AWAY := 0.01
## Seconds between knocks while a visitor waits with nobody at the door, how
## long a knock shakes the door, and how far, in radians.
const KNOCK_EVERY := 6.0
const KNOCK_SECONDS := 0.45
const KNOCK_SHAKE := 0.012
## How the knocks grow with the knocker's mood (card #91): away from the door
## the time only moves the mood, and the player hears it in knocks that come
## sooner and shake harder. Share of KNOCK_EVERY, and of KNOCK_SHAKE.
const KNOCK_BY_MOOD: Dictionary[StringName, Vector2] = {
	RunRules.MOOD_CALM: Vector2(1.0, 1.0),
	RunRules.MOOD_UNEASY: Vector2(0.8, 1.3),
	RunRules.MOOD_IMPATIENT: Vector2(0.6, 1.7),
	RunRules.MOOD_AT_LIMIT: Vector2(0.4, 2.2),
}
## Seconds between two shoves of a visitor forcing the door, in the contest of
## card #94: the door rattles as it is pushed and held.
const PUSH_EVERY := 0.22
## How hard each shove shakes the door, against a calm knock's.
const PUSH_STRENGTH := 2.0
## The door under each clap of the Apresentador (card #159, a Proposta), with him
## at his farthest and at the door: how hard it shakes, against a calm knock's, how
## long, and how many grains of dust it drops.
const CLAP_SHAKE := Vector2(0.15, 0.9)
const CLAP_SECONDS := 0.25
const CLAP_GRAINS := Vector2(4.0, 22.0)
## Enough for the claps at the door to let each fall whole.
const CLAP_DUSTS := 4
## The siege's hands on the door (card #49): seconds between two bangs, and how
## hard each shakes it, against a calm knock's.
const SIEGE_BANG_EVERY := 1.1
const SIEGE_BANG_STRENGTH := 1.6
## How low the wood creaks before something comes, how loud, and how hard it takes the
## flame and the door (card #203).
const CREAK_PITCH := 0.55
const CREAK_DB := 7.0
const CREAK_GUST := 0.9
const CREAK_SHAKE := 0.5
## The creak that helps (card #181) is higher than the one that warns.
const NUDGE_PITCH := 1.35
## The hatch, over where the player stands to use it, in metres.
const HATCH_OVER_SPOT := 0.6
## How far each bang of the siege jolts the cabin sideways, in metres.
const SIEGE_JOLT := 0.012
## How far down the lantern in hand goes while the map is open, in metres.
const MAP_LOWERS_LANTERN := 0.35
## The physics layer of what the sight can find.
const USABLE_LAYER := CabinWalker.USABLE

## The lantern is in the player's hand: picked up from where it hung.
var lantern_in_hand := false:
	set(value):
		lantern_in_hand = value
		_update_lantern_pick()

## Both hands hold the map (card #137): the lantern goes down out of the sight,
## still lit, with no fist round it, and the right hand leaves the door.
var hands_on_map := false

## The player holds the door open to watch the road, with nobody there (card #158).
var watching_road := false:
	set(value):
		watching_road = value
		_open_to_road = _open_to_road or value
		for dust: CPUParticles3D in _clap_dusts:
			dust.visible = not value

## What the scene of the one taken borrows (card #150): the door stands wide open,
## the flame burns as one dying, and the cabin has no light at all. Put back, the
## door and the flame are again what the core says.
var staged_door := false
## The same scene's door ajar, while he asks for someone (card #160).
var staged_gap := false
var staged_flame := false
var blackout := false:
	set(value):
		blackout = value
		# It has a glow of its own, to be read in a cabin with the lantern out.
		(_cabin.get_node(^"Playbill") as Node3D).visible = not value

## The Apresentador holds the carriage, from reaching it until who he takes is gone
## (card #160): it stands still, and whoever knocks waits out of sight, or the door
## he opens would show their face for free.
var held := false:
	set(value):
		held = value
		_portrait.visible = not value
		_beside.visible = not value
		_stage.held = value

var _gap_open := false
var _door_open := false
# The door was opened to the road and has not shut yet.
var _open_to_road := false
# Seconds left of the shake of a clap, how hard it is, and whose turn its dust is.
var _clap_left := 0.0
var _clap_shake := 0.0
var _clap_dusts: Array[CPUParticles3D] = []
var _next_dust := 0
# At the refuge, with nobody at the door, it stands wide open and the doorway
# lets the player out to the camp (card #97).
var _refuge_open := false
var _split: ShaderMaterial
var _opening := 0.0
## How the light comes as a run begins (card #181).
var first_light: FirstLight
var _caller := LeftOut.new()
var _hungry := false
# The visitor the gap and the lantern answer, and the seconds left of their
# departure when an action sent them away: the portrait still shows them.
var _shown_visitor := &""
var _departure_left := 0.0
# Seconds until the door swings open for whoever forced it: their last answer is
# read first (card #113), so the door, the figure and the plaque tell it at once.
var _opens_in := 0.0
var _lantern_raised := false
# The player got up from the door carrying the lantern raised at the visitor
# (card #120): the core still counts it raised for the encounter, but it is the
# player's again, to hang on the hook or at the window.
var _raise_carried_off := false
var _lantern_at_window := false
var _flame := RunRules.FLAME_FULL
var _flicker := FlameFlicker.new()
var _lantern_was := Vector3.INF
var _at_door := false
# The visitor whose knocks the door shows, and the seconds to their next knock
# and left of the current shake.
var _knocker := &""
var _next_knock := 0.0
var _shaking := 0.0
# The last bang was the siege's: it jolts the cabin, not only the door.
var _siege_bang := false
# How hard the last knock shook, against a calm visitor's (KNOCK_BY_MOOD).
var _knock_strength := 1.0
# Where the door swings to, kept apart from the shake laid over it.
var _door_angle := 0.0
# How open the cabin is to what sounds outside, as a swing of the door: the door's
# own, or wide open at the hatch.
var _outside_angle := 0.0
# A visitor pushes against the door the player holds (card #94).
var _pushed := false

@onready var _door_hinge: Node3D = %DoorHinge
@onready var _doorway: CollisionShape3D = %Doorway
@onready var _portrait: Portrait = $Portrait
@onready var _beside: Portrait = $PortraitBeside
@onready var _eye_glints: Node3D = %EyeGlints
@onready var _cabin: Node3D = $Cabin
@onready var _walker: CabinWalker = $Walker
@onready var _cabin_rest: Vector3 = _cabin.position
@onready var _lantern: Node3D = %Lantern
@onready var _lantern_light: OmniLight3D = %LanternLight
@onready var _lantern_flame: MeshInstance3D = %LanternFlame
# The flame stands on the candle's wick (card #117): it shrinks down onto it.
@onready var _flame_half_height: float = (_lantern_flame.mesh as SphereMesh).height / 2.0
@onready var _wick: Vector3 = _lantern_flame.position + Vector3.DOWN * _flame_half_height
@onready var _lantern_rest: Marker3D = %LanternRest
@onready var _lantern_window: Marker3D = %LanternWindow
@onready var _lantern_held_out: Marker3D = %LanternHeldOut
@onready var _lantern_carried_at_window: Marker3D = %LanternCarriedAtWindow
@onready var _lantern_at_door: Marker3D = %LanternAtDoor
@onready var _light_energy: float = _lantern_light.light_energy
@onready var _light_color: Color = _lantern_light.light_color
@onready var _light_place: Vector3 = _lantern_light.position
@onready var _stage: Stage = $Stage
@onready var _ambient: Environment = ($WorldEnvironment as WorldEnvironment).environment
@onready var _lit_ambient: float = _ambient.ambient_light_energy
@onready var _lantern_in_hand: Marker3D = %LanternInHand
@onready var _lantern_grip: Marker3D = %LanternGrip
@onready var _fist: Node3D = %Fist
@onready var _shoulder: Marker3D = %Shoulder
@onready var _lantern_pick: Area3D = %LanternPick
@onready var _lantern_hook: Area3D = %LanternHook
@onready var _hand: Node3D = %ReachingHand
@onready var _hand_raised: float = _hand.position.y
@onready var _dust: CPUParticles3D = %KnockDust
@onready var _visitor_periscope: SeatedCamera = %VisitorPeriscope
@onready var _furniture: Array[AABB] = _furniture_boxes()
@onready var _bench_riders: BenchRiders = $BenchRiders
@onready var _way_in: WayInDark = $WayInDark
@onready var _sounds: GameSounds = $Sounds
@onready var _spots: Dictionary[StringName, Node3D] = {
	RunState.POST_DOOR: %DoorSpot,
	RunState.POST_WINDOW: %WindowSpot,
	RunState.POST_PERISCOPE: %PeriscopeSpot,
	RunState.POST_HATCH: %HatchSpot,
}


func _ready() -> void:
	var grafts := CabinGrafts.new()
	grafts.walker = $Walker as CabinWalker
	$Cabin.add_child(grafts)
	first_light = FirstLight.new(self, _lantern, $Cabin/Playbill)
	add_child(first_light)
	add_child(_caller)
	($Scares as Scares).omen.creaked.connect(creak)
	# The glass and the roof would shut the light in: the shadows of the cabin
	# are the walls', the door's and the bench's, cast by this light. The fist
	# too: over the flame, it threw a blot across the ceiling. And the right
	# hand, which would throw one on the door.
	for model: Node3D in [_lantern, _fist, _hand]:
		for part: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for index: int in CLAP_DUSTS:
		var dust := _dust.duplicate(0) as CPUParticles3D
		dust.name = "ClapDust%d" % index
		dust.unique_name_in_owner = false
		_dust.get_parent().add_child(dust)
		_clap_dusts.append(dust)
	($Sounds as GameSounds).clapped.connect(_on_clapped)
	_aim_visitor_periscope()
	_way_in.closed.connect(_on_way_in_dark)
	Game.state_changed.connect(_refresh)
	_refresh()
	_settle(1.0)


func _process(delta: float) -> void:
	if _split != null:
		_opening = move_toward(_opening, 1.0 if _hungry else 0.0, delta * (0.8 if _hungry else 4.0))
		_split.set_shader_parameter(&"opening", _opening)
		if _opening == 0.0:
			$Cabin/Floor.material_override = null
			_split = null
	if _opens_in > 0.0:
		_opens_in -= delta
		if _opens_in <= 0.0:
			_let_in()
	if _departure_left > 0.0:
		_departure_left -= delta
		if _departure_left <= 0.0:
			_shown_visitor = &""
			_refresh()
	_settle(1.0 - exp(-SETTLE_RATE * delta))
	var flame := RunRules.FLAME_DYING if staged_flame and _flame != RunRules.FLAME_OUT else _flame
	var look := Vector3.ZERO if blackout else FLAME_LOOKS[flame]
	_carry_the_flame(delta)
	_flicker.advance(delta, look.z, _stage.pace())
	first_light.advance(delta)
	_lantern_light.light_energy = _light_energy * look.y * _flicker.light * first_light.cabin()
	_lantern_light.position = _light_place + _flicker.sway
	# Weaker, it burns redder.
	_lantern_light.light_color = _light_color.lerp(LOW_LIGHT, clampf((1.0 - _flicker.light) * 1.5, 0.0, 1.0))
	_lantern_flame.visible = look.x > 0.0
	var size := maxf(look.x * _flicker.size, 0.01)
	var lean := Basis(Quaternion(Vector3.UP, (Vector3.UP + _flicker.sway * FLAME_LEAN).normalized()))
	_lantern_flame.basis = lean.scaled_local(Vector3.ONE * size)
	_lantern_flame.position = _wick + lean.y * _flame_half_height * size
	# Ajar, the eyes themselves are in sight, and a lantern carried off lights none.
	_eye_glints.visible = _portrait.eyes_glint() and _lantern_beside_door() and door_swing() == 0.0 and not blackout and not held
	# Relit, the flame's light is alone at once: the two together would show more
	# oil than there is.
	if blackout:
		_ambient.ambient_light_energy = 0.0
	elif _flame == RunRules.FLAME_OUT:
		_ambient.ambient_light_energy = lerpf(_ambient.ambient_light_energy, DARK_AMBIENT, 1.0 - exp(-DARK_RATE * delta))
	else:
		_ambient.ambient_light_energy = _lit_ambient * first_light.cabin()
	_knock_on(delta)
	# One call is enough: the next ones would come from the windows.
	if _caller.calls > 0 and not _caller.playing:
		_caller.quiet()
	_caller.advance(delta, not _at_door)


## The player came to the door's post or left it: the right hand rises toward
## the door or goes down, and the fist holds a carried lantern raised beside the
## door or carries it away.
func approach_door(at_door: bool) -> void:
	_at_door = at_door
	if not at_door and _lantern_raised and lantern_in_hand:
		_raise_carried_off = true


## The contest of holding the door began or ended (game/door/hold_contest.gd).
func push_against_door(pushed: bool) -> void:
	_pushed = pushed
	_next_knock = 0.0


## Where the eyes go at this post of the cabin.
func post_spot(post: StringName) -> Node3D:
	return _spots.get(post)


## Where they go to watch the road through the open door (card #158).
func road_spot(_post: StringName) -> Node3D:
	return %RoadSpot


## The periscope's view of whoever stands at the door, from the roof, aimed at
## the visitor there now: each portrait has a size of its own.
func visitor_periscope() -> SeatedCamera:
	_aim_visitor_periscope()
	return _visitor_periscope


## Nothing the player does turns the roof's lens while held, and it stays where
## they left it: visitor_periscope aims it again.
func hold_visitor_periscope(held: bool) -> void:
	_visitor_periscope.still = held


## Where the left fist is, holding the lantern's bail at grip, its forearm (not
## drawn) reaching back to the shoulder: the fist's bar along the eyes' right (`right`), square to the
## forearm, so the back of the hand is up while the shoulder is behind the fist.
## A bar kept level instead swung half a turn, with the lantern, wherever the
## forearm passed straight up or down (looking up past about 63°).
static func fist_transform(grip: Vector3, shoulder: Vector3, right: Vector3) -> Transform3D:
	var back := (shoulder - grip).normalized()
	var across := right - back * right.dot(back)
	if across.length_squared() < 0.0001:
		across = Vector3.UP.cross(back)
	across = across.normalized()
	return Transform3D(Basis(across, back.cross(across), back), grip)


## Whether the lantern hangs where the player can take it: not while it hangs
## raised beside the door, nor already in hand. At the window too (card #92): the
## posts tell the core it came down.
func lantern_can_be_taken() -> bool:
	return not lantern_in_hand and not _raised_beside_door()


# Raised at the visitor and left there: only the core raised it, or the player
# never carried it away from the door.
func _raised_beside_door() -> bool:
	return _lantern_raised and not _raise_carried_off


# Whether the lantern is up beside the door now, held there by the player at the
# door or left there by the core's raise: where _settle takes it. The hands
# holding the map take a carried one down.
func _lantern_beside_door() -> bool:
	return _lantern_raised and _at_door and not _lantern_down() if lantern_in_hand else _raised_beside_door()


# Carried, it goes down out of the way: under the map, and of the road behind.
func _lantern_down() -> bool:
	return hands_on_map or watching_road


## How far open the door is going, in radians: 0 shut, more ajar, most wide open.
func door_swing() -> float:
	if held:
		return OPEN_ANGLE if staged_door else GAP_ANGLE if staged_gap else 0.0
	if _refuge_open and _hungry:
		return OPEN_ANGLE * 0.78
	if _door_open or _refuge_open or staged_door:
		return OPEN_ANGLE
	if watching_road and _shown_visitor == &"":
		return ROAD_ANGLE
	return GAP_ANGLE if _gap_open else 0.0


## The carriage feels something on its way (card #203): its wood creaks low, from here,
## dust falls and the flame shrinks. A knock already shaking it harder goes on.
func creak(index: int, at: Vector3) -> void:
	var player := _sounds.play(GameSounds.ROOF_LEAN, at, CREAK_DB) as AudioStreamPlayer3D
	player.pitch_scale = CREAK_PITCH + 0.05 * index
	_flicker.blow(CREAK_GUST)
	if knock_shaking() and _knock_strength > CREAK_SHAKE:
		return
	_knock_strength = CREAK_SHAKE
	_siege_bang = false
	_shaking = KNOCK_SECONDS
	_dust.restart()


## Whether a knock, or a creak of the carriage, is shaking the door now.
func knock_shaking() -> bool:
	return _shaking > 0.0


# How the lantern moves through the air.
func _carry_the_flame(delta: float) -> void:
	var at := _lantern.position
	var way := at - _lantern_was if _lantern_was.is_finite() and delta > 0.0 else Vector3.ZERO
	_lantern_was = at
	if way.length() > PUT_ELSEWHERE:
		way = Vector3.ZERO
	_flicker.carried = _lantern.basis.inverse() * way / maxf(delta, 0.001)


## How hard the last knock or creak shook the door, 1 for a calm visitor's knock.
func knock_strength() -> float:
	return _knock_strength


# The portrait is flat: seen straight down from the roof it would be edge on, and
# the first lens, just past the door, showed only the air above the head. So the
# lens stands back on the roof and looks at the upper half of the figure at
# about 55° down. The door's wall stands in that line: the lens sees only the
# render layer of the visitor (5, "visitor", on the portrait's meshes), since a
# near plane past the wall cut it into planks and a black band.
func _aim_visitor_periscope() -> void:
	var figure := get_node(^"Portrait/Figure") as MeshInstance3D
	var box := figure.global_transform * figure.get_aabb()
	var at := box.get_center() + Vector3(0.0, box.size.y * 0.25, 0.0) - _visitor_periscope.global_position
	var center := Vector2(atan2(at.y, Vector2(at.x, at.z).length()), atan2(-at.x, -at.z))
	_visitor_periscope.angles = center
	_visitor_periscope.limits = Rect2(center - Vector2(0.12, 0.2), Vector2(0.24, 0.4))
	_visitor_periscope.turn_speed = StopView.PERISCOPE_TURN_SPEED


## The rope by a side window, pulled there (CabinPosts.rope_pulled).
func hear_rope(at: Vector3) -> void:
	_sounds.play(GameSounds.WINDOW_ROPE, _sounds.to_local(at))


## Help for whoever does not get on (card #181, game/ui/stuck_help.gd): first the thing that
## leads on is heard and moves, then the wood creaks there, or whoever waits at the door
## calls. Both ropes, or it would choose a road. The creak is higher than the one that warns
## of something coming (creak), and shakes neither the door nor the flame.
func nudge(goal: StringName, step: int) -> void:
	match goal:
		StuckHelp.ANSWER:
			# The first step is the knock itself, which goes on (_knock_on).
			var def := Game.content.visitor(Game.rules.visitor_at_door())
			if step == 2 and def != null and def.voice != null:
				_caller.send(def.voice, 0)
		StuckHelp.PIECE:
			if step == 1:
				_sounds.play(GameSounds.PAPER, %WindowSpot.position)
			else:
				_nudge_creak(%HatchSpot.position + Vector3.UP * HATCH_OVER_SPOT)
		_:
			for rope: WindowRope in [$Cabin/LeftRope, $Cabin/RightRope]:
				rope.stir(float(step))
				if step == 1:
					_sounds.play(GameSounds.WINDOW_ROPE, rope.position)
				else:
					_nudge_creak(rope.position)


func _nudge_creak(at: Vector3) -> void:
	(_sounds.play(GameSounds.ROOF_LEAN, at) as AudioStreamPlayer3D).pitch_scale = NUDGE_PITCH


## A clap of the Apresentador, this near (GameSounds.clap).
func _on_clapped(near: float) -> void:
	_clap_left = CLAP_SECONDS
	_clap_shake = lerpf(CLAP_SHAKE.x, CLAP_SHAKE.y, near)
	if door_swing() > 0.0:
		return
	var dust := _clap_dusts[_next_dust]
	_next_dust = (_next_dust + 1) % CLAP_DUSTS
	dust.amount = roundi(lerpf(CLAP_GRAINS.x, CLAP_GRAINS.y, near))
	dust.restart()


func _knock_on(delta: float) -> void:
	_clap_left = maxf(_clap_left - delta, 0.0)
	_shaking = maxf(_shaking - delta, 0.0)
	if held:
		return
	var visitor := Game.rules.visitor_at_door() if Game.rules != null else &""
	if visitor != _knocker:
		_knocker = visitor
		_next_knock = 0.0
	var besieged := _knocker == &"" and Game.rules != null and Game.rules.siege_active()
	if ((_knocker == &"" and not besieged) or _at_door) and not _pushed:
		return
	# A knocker who grows impatient knocks sooner than the calm knock planned.
	var pace: Vector2 = KNOCK_BY_MOOD.get(Game.rules.visitor_mood(_knocker), Vector2.ONE)
	if besieged:
		pace = Vector2(SIEGE_BANG_EVERY / KNOCK_EVERY, SIEGE_BANG_STRENGTH)
	var every := PUSH_EVERY if _pushed else KNOCK_EVERY * pace.x
	_next_knock = minf(_next_knock, every) - delta
	if _next_knock <= 0.0:
		_next_knock = every
		_knock_strength = PUSH_STRENGTH if _pushed else pace.y
		_siege_bang = besieged and not _pushed
		_shaking = KNOCK_SECONDS
		_flicker.blow(0.4 + 0.4 * _knock_strength)
		_dust.restart()
		knocked.emit(SHOVE if _pushed else HANDS if besieged else _knocker, _knock_strength)


# A lantern raised or in hand is not there to be found by the sight, which would
# find the one in hand before anything it points at.
# The empty hook is where the lantern hangs, in the same shape: both on the
# usable layer, the sight's ray found either one (review of #88).
func _update_lantern_pick() -> void:
	if _lantern_pick != null:
		_lantern_pick.collision_layer = USABLE_LAYER if lantern_can_be_taken() else 0
		_lantern_hook.collision_layer = USABLE_LAYER if lantern_in_hand else 0


# The flame follows the core even while a visitor's departure holds the door.
func _refresh() -> void:
	_hungry = Game.rules != null and Game.rules.hunger != null
	if _hungry:
		if _split == null:
			_split = ShaderMaterial.new()
			_split.shader = preload("res://game/carriage/hungry_floor.gdshader")
			_split.set_shader_parameter(&"boards", preload("res://assets/graphics/cabin/floor.png"))
			$Cabin/Floor.material_override = _split
		_split.set_shader_parameter(&"reach", 0.0 if Game.rules.hunger.args["expedition"] == "1" else 1.0)
	_flame = Game.rules.flame() if Game.rules != null else RunRules.FLAME_FULL
	if _departure_left > 0.0:
		return
	var visitor := Game.rules.visitor_at_door() if Game.rules != null else &""
	var departure := Portrait.departure_seconds(Game.rules, _shown_visitor) if visitor != _shown_visitor else 0.0
	if departure > 0.0:
		_departure_left = departure
		# The encounter's queries stop at the door: the action that sent them
		# away is the last one of it.
		var sent := Game.rules.action_that_sent_away(_shown_visitor)
		_gap_open = _gap_open or sent == DOOR_GAP
		_lantern_raised = _lantern_raised or sent == LANTERN
		var end := Game.rules.encounter_end(_shown_visitor)
		var goes_in := RunRules.WENT_IN.has(end)
		_opens_in = Portrait.answer_seconds(Game.rules, _shown_visitor) if goes_in else 0.0
		if goes_in and _opens_in <= 0.0:
			_let_in()
		return
	_shown_visitor = visitor
	_door_open = false
	if visitor != &"" and _open_to_road:
		_open_to_road = false
		_door_angle = 0.0
		_door_hinge.rotation.y = 0.0
	var was_open := _refuge_open
	_refuge_open = Game.rules != null and visitor == &"" and Game.rules.current_region() == &""
	_doorway.set_deferred(&"disabled", _refuge_open)
	# Only as it shuts: a player leaning on the shut door is as near its wall as
	# one in the open doorway.
	if was_open and not _refuge_open:
		_walker.come_in()
	_gap_open = _done_at_the_door(visitor, DOOR_GAP)
	_lantern_raised = _done_at_the_door(visitor, LANTERN)
	_raise_carried_off = _raise_carried_off and _lantern_raised
	_lantern_at_window = Game.rules != null and Game.rules.lantern_hangs_at_window()
	_update_lantern_pick()


# The door and the lantern stay as they are when the player turns to the other of two who
# knock together (card #196): looking at each one up close is what is paid for again.
func _done_at_the_door(visitor: StringName, action: StringName) -> bool:
	if visitor == &"":
		return false
	var beside := Game.rules.visitor_beside()
	return Game.rules.investigated_this_encounter(visitor, action) or (beside != &"" and Game.rules.investigated_this_encounter(beside, action))


# What the action that spent the last patience showed is seen first (card #86):
# during their answer to it, or, with none, standing in the open door.
func _let_in() -> void:
	_door_open = true
	var showed := Game.rules.action_that_sent_away(_shown_visitor) != &""
	var answered := Portrait.answer_seconds(Game.rules, _shown_visitor) > 0.0
	_way_in.fall(Portrait.READ_SECONDS if showed and not answered else 0.0)


# Nobody sees now: whoever went in leaves the doorway for the bench, and the door
# and the lantern raised at them are back in place when the light returns. The
# door stays open only where it would open right after, on the refuge's camp.
func _on_way_in_dark() -> void:
	_portrait.leave_the_doorway()
	_bench_riders.sit_down()
	_door_open = Game.rules != null and Game.rules.current_region() == &"" and Game.rules.visitor_at_door() == &""
	_gap_open = false
	_lantern_raised = false
	_update_lantern_pick()
	_settle(1.0)


## A bus's cutoff for a door swung to angle: from shut, the voice's unless told, to
## the gap, then from the gap to open, each stretch even in octaves, as the ear
## hears pitch.
static func muffle_cutoff(angle: float, shut_hz := MUFFLE_SHUT_HZ) -> float:
	if angle <= GAP_ANGLE:
		return shut_hz * pow(MUFFLE_GAP_HZ / shut_hz, clampf(angle / GAP_ANGLE, 0.0, 1.0))
	var past_gap := clampf((angle - GAP_ANGLE) / (OPEN_ANGLE - GAP_ANGLE), 0.0, 1.0)
	return MUFFLE_GAP_HZ * pow(MUFFLE_OPEN_HZ / MUFFLE_GAP_HZ, past_gap)


# The buses outlive the cabin: leaving it, the door is shut again for the ear,
# or the next voices would be heard as through an open gap.
func _exit_tree() -> void:
	_muffle_for(0.0, 0.0)


static func _muffle_for(door: float, outside: float) -> void:
	_set_muffle(&"Door", muffle_cutoff(door))
	_set_muffle(&"Exterior", muffle_cutoff(outside, OUTSIDE_SHUT_HZ))


# The filter is the bus layout's own resource, read by the mixer as it plays,
# so changing it changes what is heard at once.
static func _set_muffle(bus_name: StringName, cutoff_hz: float) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus < 0:
		return
	var filter := AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter
	if filter != null:
		filter.cutoff_hz = cutoff_hz


# Where the hand holds the lantern when the walls or the roof are in the way of
# where it would be. The glove's cuff, reaching back to the shoulder, has to be
# inside too.
func _pulled_back(at: Vector3) -> Vector3:
	var grip := at + Vector3.UP * _lantern_grip.position.y
	var cuff := (_shoulder.global_position - grip).normalized() * CUFF_REACH
	var inside := _in_hand_room(at, cuff)
	var push := Vector3(inside.x - at.x, 0.0, inside.z - at.z)
	var pulled := push.length()
	# Looking up, it hangs over the head, and pulled back it would cross the sight:
	# it comes down to where it is carried looking ahead.
	var level := (_lantern_in_hand.get_parent() as Node3D).global_position.y + _lantern_in_hand.position.y
	if inside.y > level:
		inside.y = lerpf(inside.y, level, minf(pulled / PULLED_LEVEL, 1.0))
	var sideways := clampf(push.dot(_shoulder.global_basis.x), 0.0, SIDE_DROP)
	# Out of the sight's way: down, and looking down, back toward the body.
	var away := -_shoulder.global_basis.y if _shoulder.global_basis.z.y > 0.0 else Vector3.DOWN
	inside += away * (maxf(pulled - PULLED_LEVEL, 0.0) + sideways)
	return _in_hand_room(inside, cuff)


# Where the lantern goes while the hands hold the map: down from this place, but
# over the floor, the seat and whoever sits there; outside, over the ground.
func _lowered(at: Vector3, out: float) -> Vector3:
	var low := at + Vector3.DOWN * MAP_LOWERS_LANTERN
	low = _in_hand_room(low, Vector3.ZERO).lerp(low, out)
	low.y = maxf(low.y, _walker.global_position.y + OVER_FLOOR)
	return low


# How far the lantern in hand has left the cabin's room, from 0 to 1: little by
# little through the open door, and whole anywhere else outside.
func _hand_out() -> float:
	var at := _walker.position
	var by_the_door := smoothstep(HAND_LEAVES, HAND_OUT, at.z)
	if not _walker.outside():
		return by_the_door if _refuge_open else 0.0
	if at.z > CabinWalker.CABIN.end.y:
		return 1.0
	return maxf(by_the_door, smoothstep(HAND_DOORWAY.x, HAND_DOORWAY.y, absf(at.x)))


# Out in the camp there is no room to keep to, only things to stop short of: a
# barrel, a tree, the carriage's side.
func _short_of_things(at: Vector3) -> Vector3:
	var from := _walker.eyes.global_position
	var way := at - from
	var reach := way.length()
	var query := PhysicsRayQueryParameters3D.create(from, from + way * (1.0 + HAND_OUTSIDE / reach), CabinWalker.WALLS, [_walker.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return at
	return from + way / reach * maxf((hit["position"] as Vector3).distance_to(from) - HAND_OUTSIDE, 0.0)


# The nearest place to this one with room for the lantern, the fist and its cuff,
# in the cabin as it stands: the siege jolts it.
func _in_hand_room(at: Vector3, cuff: Vector3) -> Vector3:
	var place := _cabin.to_local(at)
	var low := maxf(_walker.crouch_share(), _walker.seat_share())
	place.z = clampf(place.z, -HAND_ROOM.z - minf(cuff.z, 0.0), lerpf(HAND_ROOM_BACK, BENCH_BACK, low) - maxf(cuff.z, 0.0))
	var over_seat := smoothstep(SEAT_NEAR, SEAT_FRONT, place.z)
	var left := lerpf(_furniture_side(place.z, -1.0), BENCH_SIDE, over_seat * low)
	var right := lerpf(_furniture_side(place.z, 1.0), BENCH_SIDE, over_seat * low)
	place.x = clampf(place.x, -left - minf(cuff.x, 0.0), right - maxf(cuff.x, 0.0))
	place.y = clampf(place.y, lerpf(OVER_FLOOR, OVER_SEAT, over_seat), HAND_ROOM.y)
	for seat: float in _bench_riders.places():
		place = _off_a_rider(place, cuff, seat, _bench_riders.stands_at(seat))
	return _cabin.to_global(place)


# The nearest place to this one clear of whoever sits at this x of the bench. The
# player beside them has the lantern kept to their side, and one in front has it
# kept short of them; between the two, a little of each, or it would leap.
func _off_a_rider(place: Vector3, cuff: Vector3, seat: float, standing: bool) -> Vector3:
	var off := _cabin.to_local(_walker.eyes.global_position).x - seat
	var way := 1.0 if off >= 0.0 else -1.0
	var stop := RIDER_STANDS if standing else lerpf(RIDER_KNEES, RIDER_CHEST, smoothstep(RIDER_LAP.x, RIDER_LAP.y, place.y))
	var beside := place
	var past := maxf(stop - place.z, 0.0)
	var side := RIDER_SIDE - past * HAND_OPENS + maxf(-cuff.x * way, 0.0)
	beside.x = seat + way * maxf((place.x - seat) * way, side)
	var before := place
	before.z = minf(place.z, stop - maxf(cuff.z, 0.0) + maxf(absf(place.x - seat) - RIDER_SIDE, 0.0) * HAND_OPENS)
	return before.lerp(beside, smoothstep(RIDER_BESIDE.x, RIDER_BESIDE.y, absf(off)))


# How far to the left (-1) or the right (1) the furniture lets the lantern go at
# this place along the cabin. All of it stands against the side walls, so a piece
# is a nearer wall, at any height, and the ways out of the sight's way that work
# beside a wall work beside it; it slopes at both ends, or turning the head past
# one would throw the lantern.
func _furniture_side(along: float, way: float) -> float:
	var side := HAND_ROOM.x
	for piece: AABB in _furniture:
		if piece.get_center().x * way < 0.0:
			continue
		var front := piece.position.x if way > 0.0 else -piece.end.x
		var past := maxf(maxf(piece.position.z - along, along - piece.end.z) - HAND_CLEAR, 0.0)
		side = minf(side, front - HAND_CLEAR + past * HAND_OPENS)
	return side


# The boxes the walker bumps into, in the cabin.
func _furniture_boxes() -> Array[AABB]:
	var boxes: Array[AABB] = []
	for node: Node in %Furniture.get_children():
		var piece := node as CollisionShape3D
		var size := (piece.shape as BoxShape3D).size
		boxes.append(AABB(piece.position - size * 0.5, size))
	return boxes


# In hand the lantern follows the eyes at once: settling, it would trail behind
# every turn of the head. Let go, it is where it hangs at once too: on its way
# there nobody would hold it.
func _settle(weight: float) -> void:
	var shake := sin(_shaking * 70.0) * KNOCK_SHAKE * _knock_strength * _shaking / KNOCK_SECONDS
	shake += sin(_clap_left * 90.0) * KNOCK_SHAKE * _clap_shake * _clap_left / CLAP_SECONDS
	_door_angle = lerpf(_door_angle, door_swing(), weight)
	_open_to_road = watching_road or (_open_to_road and _door_angle > 0.01)
	_door_hinge.rotation.y = _door_angle + shake
	var jolt := sin(_shaking * 55.0) * SIEGE_JOLT * _shaking / KNOCK_SECONDS if _siege_bang else 0.0
	_cabin.position = _cabin_rest + Vector3(0.0, 0.0, jolt)
	var at_hatch := Game.rules != null and Game.rules.state.post == RunState.POST_HATCH
	_outside_angle = lerpf(_outside_angle, OPEN_ANGLE if at_hatch else door_swing(), weight)
	_muffle_for(_door_angle, _outside_angle)
	var at_window := Game.rules != null and Game.rules.state.post == RunState.POST_WINDOW and not _lantern_down()
	var target := _lantern_rest
	var held := true
	# The fist holds only what the player carries: raised by the core alone, the
	# lantern hangs beside the door with nobody holding it.
	if _lantern_down() and lantern_in_hand:
		target = _lantern_in_hand
	elif _lantern_beside_door():
		target = _lantern_at_door
		held = lantern_in_hand
	elif _lantern_at_window:
		target = _lantern_held_out if at_window else _lantern_window
		held = at_window
	elif lantern_in_hand:
		target = _lantern_carried_at_window if at_window else _lantern_in_hand
	else:
		held = false
	var lantern_weight := 1.0 if target == _lantern_in_hand or (_fist.visible and not held) else weight
	var lantern := _lantern.global_transform
	var shoulder := _shoulder.global_position
	var goal := target.global_position
	if target == _lantern_in_hand:
		var out := _hand_out()
		goal = _pulled_back(goal).lerp(_short_of_things(goal), out) if out > 0.0 else _pulled_back(goal)
		# The shoulder goes along: moved apart, the forearm between them turned, and
		# the fist could spin half a turn (review of #122).
		shoulder += goal - target.global_position
		if _lantern_down():
			goal = _lowered(goal, out)
			held = false
	lantern.origin = lantern.origin.lerp(goal, lantern_weight)
	_fist.visible = held
	if held:
		var fist := fist_transform(lantern.origin + Vector3.UP * _lantern_grip.position.y, shoulder, _shoulder.global_basis.x)
		_fist.global_transform = fist
		# Hanging from the fist: upright, the bail along the fist's bar.
		lantern.basis = Basis(Vector3.UP, atan2(-fist.basis.x.z, fist.basis.x.x))
	else:
		lantern.basis = target.global_basis
	_lantern.global_transform = lantern
	var hand_put_away := _hand_raised - HAND_DROP
	_hand.position.y = lerpf(_hand.position.y, _hand_raised if _at_door and not hands_on_map else hand_put_away, weight)
	_hand.visible = _hand.position.y > hand_put_away + HAND_AWAY
