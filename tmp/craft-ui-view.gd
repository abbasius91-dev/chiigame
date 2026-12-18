extends SceneTree
func _initialize():
	run.call_deferred()
func snap(id):
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tmp/craft-ui-%s.png"%id)
func run():
	var game = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	await process_frame
	var p=game.player
	p.has_crafting_kit=true
	p.has_portal_stone=true
	p.learned_recipes.assign(["light_elixir","healing_potion","sharpening_stone"])
	for id in ["blacksmith_key","necromancer_key","jailer_key","monster_blood","undead_ash","weapon_shard","recipe_light_elixir","recipe_sharpening_stone","recipe_healing_potion"]:
		p.add_inventory_item(id)
	p.add_inventory_item("beast_eye",4)
	game._grant_crafting_kit()
	await create_timer(0.6).timeout
	await snap("kit")
	game.reward_selection.get_node("Discovery/Panel/Accept").pressed.emit()
	game._on_recipe_learned("light_elixir")
	await create_timer(0.6).timeout
	await snap("scroll")
	game.reward_selection.get_node("Discovery/Panel/Accept").pressed.emit()
	game._on_room_exit_entered(game.active_room.get_room_exits()[0].get_offer())
	await snap("tabs")
	var menu=game.room_transition
	menu.get_node("%CraftTab").button_pressed=true
	var c=menu.get_node("%Crafting")
	c._choose()
	await snap("recipes")
	c.select_recipe("light_elixir")
	await snap("slots")
	for i in 4:
		var k=p.backpack.find({"id":"beast_eye","upgrade":0})+i
		c.transfer({"source_kind":"backpack","source_key":k,"item_instance":p.backpack[k]},"external",i)
	await snap("filled")
	c.craft()
	await create_timer(0.8).timeout
	await snap("result")
	quit()
