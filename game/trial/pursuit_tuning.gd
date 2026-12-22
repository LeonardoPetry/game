# The numbers of the Apresentador's pursuit in the trial stretch (card #153), all
# of them to be tuned by Leonardo in the inspector (game/trial/pursuit_tuning.tres)
# with no code to touch. Part of a throwaway prototype: it stays off the catalog.
class_name PursuitTuning
extends Resource

## How far behind he starts, in the seconds he takes to reach the carriage, and
## where he is again once he has taken someone.
@export var start_seconds := 75.0
## How long each look holds him, one after the other until the carriage leaves.
@export var bow_seconds := PackedFloat32Array([14.0, 10.0, 6.0, 2.0])
## Whether the bow ends as the door shuts. Off, one second's look buys all of it
## (the first version, which made looking back a chore).
@export var bow_only_while_watched := true
## How many seconds the carriage gains on him by setting off, up to start_seconds.
@export var lead_on_leaving := 20.0
## How much faster he comes with the lantern out, and once the mask was taken from
## him: 0.4 is four tenths more, and the two add up.
@export var haste_in_the_dark := 0.4
@export var haste_in_anger := 0.5
## The share of each bow he still makes in anger.
@export var bow_in_anger := 0.6
## Seconds of road before the first clap, and of silence once the mask is taken.
@export var claps_after := 8.0
@export var silence_in_anger := 3.5
## Seconds between two claps with him at start_seconds and at the door.
@export var clap_far := 2.4
@export var clap_near := 0.5
## How loud a clap is far and near, in decibels, and its treble there, in hertz.
@export var clap_far_db := -7.0
@export var clap_near_db := 4.0
@export var clap_far_hz := 900.0
@export var clap_near_hz := 6000.0
## How hard the door trembles with a clap far and near, against a calm knock's.
@export var tremble_far := 0.1
@export var tremble_near := 0.8
## How long each road takes, in seconds.
@export var road_seconds := 45.0
## Seconds at the carousel before someone knocks.
@export var knock_after := 18.0
## Seconds the carousel takes to turn once, in the dark.
@export var turn_seconds := 12.0
