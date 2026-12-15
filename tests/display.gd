extends SceneTree
var failures := 0
func _initialize() -> void:
 call_deferred("run")
func check(ok: bool, label: String) -> void:
 if not ok: failures += 1; push_error(label)
func run() -> void:
 var game = preload("res://main.tscn").instantiate()
 root.add_child(game)
 await create_timer(0.4).timeout
 check(root.mode == Window.MODE_FULLSCREEN,"Fullscreen startup")
 # Fullscreen covers exactly the screen it is on.
 var screen := root.current_screen
 print("SCREEN ",screen," ",DisplayServer.screen_get_position(screen)," ",DisplayServer.screen_get_size(screen)," window ",root.position," ",root.size)
 check(root.size == DisplayServer.screen_get_size(screen) and root.position == DisplayServer.screen_get_position(screen),"Fullscreen matches the screen")
 game.tips.hide()
 root.mode = Window.MODE_WINDOWED
 game.drawer.visible = true
 for size in [Vector2i(1024,768),Vector2i(1366,768),Vector2i(1280,800),Vector2i(1920,1080),Vector2i(1920,1200)]:
  for scale in [1.0,1.5]:
   root.size = size
   game.ui_scale = scale
   game._apply_scale()
   for tab in range(4):
    game.right_tabs.current_tab = tab
    for i in range(6): await process_frame
    var extent: Vector2 = game.get_viewport_rect().size
    for key in game.layout_panels:
     var rect: Rect2 = game.layout_panels[key].get_global_rect()
     check(Rect2(Vector2.ZERO,extent).grow(2).encloses(rect),"%s %s x%s tab %d: %s in %s" % [key,size,scale,tab,rect,extent])
   for dialog in [game.tips,game.options,game.book,game.quit_dialog]:
    game._popup(dialog,Vector2i(760,620))
    await process_frame
    check(Rect2(Vector2.ZERO,game.get_viewport_rect().size).encloses(Rect2(dialog.position,dialog.size)),"Dialog %s fits %s x%s: %s %s" % [dialog.title,size,scale,dialog.position,dialog.size])
    dialog.hide()
   root.get_texture().get_image().save_png("res://build/layout-%dx%d-%d.png" % [size.x,size.y,int(scale*100)])
 game.ui_scale = 1.0
 game._apply_scale()
 var event := InputEventKey.new()
 event.keycode = KEY_F11
 event.pressed = true
 game._unhandled_input(event)
 await create_timer(0.5).timeout
 check(root.mode == Window.MODE_FULLSCREEN,"F11 enables fullscreen")
 game._unhandled_input(event)
 await create_timer(0.3).timeout
 check(root.mode == Window.MODE_WINDOWED,"F11 restores window mode")
 check(DisplayServer.screen_get_usable_rect(root.current_screen).encloses(Rect2i(root.position,root.size)),"Window fits the usable screen")
 print("MOOSWINKEL DISPLAY: ",failures," failures")
 quit(0 if failures == 0 else 1)

