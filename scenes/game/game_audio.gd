class_name GameAudio
extends Node

const SWORD := preload("res://assets/sounds/sword.wav")
const BOW := preload("res://assets/sounds/bow.wav")
const IMPACT := preload("res://assets/sounds/impact.wav")
const HERO_HURT := preload("res://assets/sounds/hero_hurt.wav")
const ENEMY_HURT := preload("res://assets/sounds/enemy_hurt.wav")
const PICKUP := preload("res://assets/sounds/pickup.wav")

var voices: Dictionary[AudioStream, AudioStreamPlayer] = {}
var last_played: Dictionary[AudioStream, int] = {}


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		start()


func start() -> void:
	$Music.play()
	$Ambience.play()
	add_to_group(&"game_audio")
	for stream: AudioStream in [SWORD, BOW, IMPACT, HERO_HURT, ENEMY_HURT, PICKUP]:
		var voice := AudioStreamPlayer.new()
		voice.stream = stream
		voice.volume_db = -13.0 if stream == ENEMY_HURT else -9.0
		add_child(voice)
		voices[stream] = voice


static func play(source: Node, stream: AudioStream) -> void:
	if not source.is_inside_tree():
		return
	var audio := source.get_tree().get_first_node_in_group(&"game_audio") as GameAudio
	if audio:
		audio._play_effect(stream)


func _play_effect(stream: AudioStream) -> void:
	# A volley or an area hit can reach several targets in the same frame.
	var now := Time.get_ticks_msec()
	if now - last_played.get(stream, -60) < 60:
		return
	last_played[stream] = now
	voices[stream].play()


func _exit_tree() -> void:
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
