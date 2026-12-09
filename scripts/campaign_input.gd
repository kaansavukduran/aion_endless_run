class_name CampaignInput
extends RefCounted
## Campaign input routing: touch, mouse, keyboard and gamepad events, held
## action sources, grenade aim drags, stick and pointer aim and the walk
## assist. Input state stays on the AionCampaignGame host.

const REPORT_MENUS := ["complete","practice_result"]

static func release_all(host: AionCampaignGame) -> void:
	# Pause clears input sources but retains the frozen visible aim. Menu and
	# settings rebuilds release inputs again, so preservation belongs here.
	var keep_paused_aim: bool=host.world.state=="paused"
	var frozen_aim: Vector2=host.world.aim_direction
	if bool(host.world.grenade_throw.get("held",false)):CampaignGrenade.cancel(host.world)
	host.grenade_source="";host.grenade_pad_neutral=false
	if is_instance_valid(host.view):host.view.grenade_preview.clear()
	host.movement_keys.clear()
	host.held.clear();host.touch_actions.clear();host.stick_touch=-1;host.left_down=false;host.right_down=false;host.up_down=false;host.down_down=false;host.mouse_stick=false;host.mouse_axis=Vector2.ZERO;host.pad_axis=Vector2.ZERO;host.pad_look=Vector2.ZERO
	host.mouse_aim=false;host.auto_walk_moving=false
	host.world.stop_inputs()
	if keep_paused_aim:host.world.aim_direction=frozen_aim
	if is_instance_valid(host.stick):host.stick.axis=Vector2.ZERO;host.stick.active=false;host.stick.queue_redraw()

## Play resumed (travel, respawn, unpause): keys still physically held are
## picked up again, as the touch stick already is.
static func resync_keys(host: AionCampaignGame) -> void:
	for key in [KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT,KEY_W,KEY_UP,KEY_S,KEY_DOWN]:
		if Input.is_physical_key_pressed(key):host.movement_keys[key]=true
	host.left_down=host.movement_keys.has(KEY_A) or host.movement_keys.has(KEY_LEFT)
	host.right_down=host.movement_keys.has(KEY_D) or host.movement_keys.has(KEY_RIGHT)
	host.up_down=host.movement_keys.has(KEY_W) or host.movement_keys.has(KEY_UP)
	host.down_down=host.movement_keys.has(KEY_S) or host.movement_keys.has(KEY_DOWN)
	for key in [KEY_F,KEY_J]:
		if Input.is_physical_key_pressed(key):host.set_action("attack","key"+str(key),true)

static func capture_report_inputs(host: AionCampaignGame) -> void:
	host.report_guard_until=Time.get_ticks_msec()+600
	host.report_touches_down=host.touch_actions.duplicate()
	if host.stick_touch>=0:host.report_touches_down[host.stick_touch]=true
	var attack: Dictionary=host.held.get("attack",{})
	host.report_mouse_down=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or attack.has("mouse") or attack.has("mouse-touch")

static func clear_report_pointers(host: AionCampaignGame) -> void:
	host.report_touches_down.clear()
	host.report_mouse_down=false

static func consume_report_pointer(host: AionCampaignGame,event: InputEvent) -> bool:
	if event is InputEventScreenTouch and host.report_touches_down.has(event.index):
		if not event.pressed or event.canceled:host.report_touches_down.erase(event.index)
		return true
	if event is InputEventScreenDrag:return host.report_touches_down.has(event.index)
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and host.report_mouse_down:
		if not event.pressed:host.report_mouse_down=false
		return true
	return false

static func set_action(host: AionCampaignGame,key: String,source: String,down: bool,canceled: bool=false) -> void:
	# A press during the section fade must not remain latched when the next
	# section opens. Releases remain safe even for an already hidden control.
	if down and (host.fade>=0. or host.world.state!="playing" or CampaignVehicles.stunned(host.world)):return
	# Reject compact-form presses before adding a source to held. Reopening
	# the shell must require a new press, never a queued gun/jump/grenade.
	if down and key in ["attack","jump","grenade"] and MissionHeroAbilities.compact(host.world):return
	var sources: Dictionary=host.held.get(key,{})
	var before:=not sources.is_empty()
	if down:sources[source]=true
	else:sources.erase(source)
	host.held[key]=sources
	var after:=not sources.is_empty()
	if key=="grenade":
		if down and not before:
			host.update_arcade_aim()
			if CampaignGrenade.prepare(host.world):
				host.grenade_source=source
				host.grenade_drag=Vector2.ZERO
				host.grenade_drag_started=false
		elif not down and source==host.grenade_source:
			var aimed:=CampaignGrenade.aiming(host.world)
			var drag_canceled:=aimed and host.grenade_drag_started and host.grenade_drag.length()<16.
			if canceled or drag_canceled:
				CampaignGrenade.cancel(host.world)
			else:
				update_grenade_aim(host,0.)
				CampaignGrenade.confirm(host.world)
			host.grenade_pad_neutral=aimed and source.begins_with("pad")
			host.grenade_source=""
			host.view.grenade_preview.clear()
		return
	if before==after:return
	match key:
		"jump":
			if after:
				if CampaignGrenade.aiming(host.world):CampaignGrenade.cancel(host.world);host.view.grenade_preview.clear()
				host.world.jump_press()
			else:host.world.jump_release(not canceled)
		"attack":
			if after:
				host.update_arcade_aim()
				# Target selection runs before the next physics frame applies the aim facing.
				if absf(host.world.aim_direction.x)>.15:host.world.facing=1 if host.world.aim_direction.x>0. else -1
				host.world.attack_press()
			else:host.world.attack_release()
		"boost":host.world.boost_held=after
		"context":
			var item: AionCampaignTouch=host.actions.context
			if after and item.visible and not item.disabled:host.activate_context()

static func discard_compact_actions(host: AionCampaignGame) -> void:
	if not MissionHeroAbilities.compact(host.world):return
	for key in ["attack","jump","grenade"]:host.held.erase(key)
	host.world.attack_release();host.world.jump_release(false);host.world.jump_buffer_timer=0.

static func update_grenade_drag(host: AionCampaignGame,point: Vector2) -> void:
	host.grenade_drag=point-host.grenade_drag_origin
	host.grenade_drag_started=host.grenade_drag_started or host.grenade_drag.length()>=22.

static func grenade_aim_vector(host: AionCampaignGame,delta: Vector2,full_range: float) -> void:
	if delta.length()<5.:return
	var side:=int(host.world.grenade_throw.direction) if absf(delta.x)<5. else (1 if delta.x>0. else -1)
	var angle:=atan2(maxf(0.,-delta.y),absf(delta.x))
	var strength:=lerpf(CampaignGrenade.FORCE_MIN,CampaignGrenade.FORCE_MAX,clampf(delta.length()/full_range,0.,1.))
	CampaignGrenade.choose_aim(host.world,side,angle,strength)

static func update_grenade_aim(host: AionCampaignGame,dt: float) -> void:
	if not CampaignGrenade.aiming(host.world):return
	if host.grenade_source.begins_with("touch") or host.grenade_source=="mouse-touch":
		if host.grenade_drag.length()>=16.:grenade_aim_vector(host,host.grenade_drag,136.)
	elif host.grenade_source=="mouse-right":
		var transform:=host.view.get_global_transform_with_canvas()
		var body: Vector2=host.view.at(host.world.player-Vector2(0.,host.view.camera_y))
		grenade_aim_vector(host,transform.affine_inverse()*host.mouse_point-body,490.)
	elif host.grenade_source.begins_with("pad"):
		var pads:=Input.get_connected_joypads()
		if pads.is_empty():return
		var aim:=Vector2(Input.get_joy_axis(pads[0],JOY_AXIS_LEFT_X),Input.get_joy_axis(pads[0],JOY_AXIS_LEFT_Y))
		if aim.length()>maxf(.2,host.pad.deadzone):grenade_aim_vector(host,aim*100.,100.)
	else:
		var adjust_angle:=float(host.movement_keys.has(KEY_UP))-float(host.movement_keys.has(KEY_DOWN))
		var adjust_force:=float(host.movement_keys.has(KEY_RIGHT))-float(host.movement_keys.has(KEY_LEFT))
		var current: Dictionary=host.world.grenade_throw
		CampaignGrenade.choose_aim(host.world,int(current.direction),float(current.angle)+adjust_angle*dt*1.65,float(current.force)+adjust_force*dt*.85)

static func handle_input(host: AionCampaignGame,event: InputEvent) -> void:
	if event is InputEventScreenTouch and second_finger_button(host,event):
		host.get_viewport().set_input_as_handled();return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:host.active_input="touch";host.mouse_aim=false
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:host.active_input="gamepad";host.mouse_aim=false
	elif event is InputEventKey or (event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION):host.active_input="keyboard"
	var result_menu: bool=host.menu_kind in REPORT_MENUS
	var guarded_confirm: bool=result_menu or host.menu_kind in ["continue_offer","dead"]
	if result_menu and consume_report_pointer(host,event):
		host.get_viewport().set_input_as_handled();return
	if result_menu and Time.get_ticks_msec()<host.report_guard_until and event.is_pressed() and ((event is InputEventKey and (event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or event.is_action("ui_accept")))
			or (event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_A,JOY_BUTTON_X,JOY_BUTTON_START])):
		# A jump or fire press that lands on the report's first frames is not a choice.
		host.get_viewport().set_input_as_handled();return
	if event is InputEventKey and guarded_confirm and event.echo and (event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or event.is_action("ui_accept")):
		host.get_viewport().set_input_as_handled();return
	if event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_A,JOY_BUTTON_X,JOY_BUTTON_START]:
		var identity:=Vector2i(event.device,event.button_index)
		var was_down:=host.confirm_buttons_down.has(identity)
		if event.pressed:host.confirm_buttons_down[identity]=true
		else:host.confirm_buttons_down.erase(identity)
		if event.pressed and was_down and guarded_confirm:
			host.get_viewport().set_input_as_handled();return
	if host.fade>=0. or host.world.state=="travel":
		host.release_all();host.get_viewport().set_input_as_handled();return
	if host.presentation_stage!="":
		if ((event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_SPACE,KEY_ESCAPE])
				or (event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_A,JOY_BUTTON_X,JOY_BUTTON_B,JOY_BUTTON_START])
				or (event is InputEventScreenTouch and event.pressed and not event.canceled)):
			host.skip_presentation();host.get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadMotion and event.axis==JOY_AXIS_TRIGGER_RIGHT:
		if host.menu_kind=="":host.set_action("attack","trigger",event.axis_value>.5)
		host.get_viewport().set_input_as_handled();return
	if host.menu_kind=="continue_offer" and event is InputEventKey and event.keycode in [KEY_LEFT,KEY_RIGHT]:
		if event.pressed and not event.echo:host.page_continue_hero(-1 if event.keycode==KEY_LEFT else 1)
		host.get_viewport().set_input_as_handled();return
	if event is InputEventJoypadButton:
		if host.menu_kind!="":
			if not event.pressed:return
			if host.menu_kind=="continue_offer" and event.button_index in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
				host.page_continue_hero(-1 if event.button_index==JOY_BUTTON_DPAD_LEFT else 1)
			elif event.button_index in [JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_RIGHT]:menu_focus(host,1)
			elif event.button_index in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_LEFT]:menu_focus(host,-1)
			elif event.button_index in [JOY_BUTTON_A,JOY_BUTTON_X]:
				var focus:=host.get_viewport().gui_get_focus_owner()
				if focus is Button and focus.is_inside_tree() and focus.is_visible_in_tree() and not focus.disabled:focus.pressed.emit()
			elif event.button_index==JOY_BUTTON_B:host.menu_back()
			elif event.button_index==JOY_BUTTON_START:
				if host.menu_kind=="paused":host.close_menu()
				elif host.menu_kind=="continue_offer":host.confirm_continue()
			host.get_viewport().set_input_as_handled();return
		if event.button_index==JOY_BUTTON_START and event.pressed:host.toggle_pause();host.get_viewport().set_input_as_handled();return
		if host.workshop!=null and event.button_index==JOY_BUTTON_BACK and event.pressed:host.open_workshop_map();host.get_viewport().set_input_as_handled();return
		for key in ["jump","attack","shoot","duck","boost"]:
			if event.button_index==host.pad.bindings[key]:host.set_action({"shoot":"attack","duck":"grenade"}.get(key,key),"pad"+str(event.button_index),event.pressed)
		if event.pressed and event.button_index==host.interact_binding():host.activate_context()
		host.get_viewport().set_input_as_handled();return
	if host.menu_kind!="":
		# poll_pad alone moves menu focus with the stick; the built-in ui_*
		# stick actions would move it a second time.
		if event is InputEventJoypadMotion:host.get_viewport().set_input_as_handled()
		return
	var playing: bool=host.world.state=="playing"
	# A thumb already on the stick while the hero re-enters keeps steering.
	if not playing and not (host.world.state=="respawn" and stick_event(host,event)):host.get_viewport().set_input_as_handled();return
	if event is InputEventScreenTouch:
		var p: Vector2=host.screen_transform.affine_inverse()*event.position
		if event.pressed and not event.canceled and not playing:
			host.stick_touch=event.index;host.stick.axis=host.stick.value(p);host.stick.active=true;host.stick.queue_redraw();host.get_viewport().set_input_as_handled()
		elif event.pressed and not event.canceled:
			# Each finger owns its initial action until release, even on a
			# disabled button. Dragging across controls never fires them.
			if host.touch_actions.has(event.index):
				host.get_viewport().set_input_as_handled();return
			for key in host.actions:
				if host.actions[key].hit(p):
					if key=="grenade" and host.grenade_source.is_empty():host.grenade_drag_origin=p
					host.touch_actions[event.index]=key
					host.set_action(key,"touch"+str(event.index),true)
					host.get_viewport().set_input_as_handled()
					return
			if is_instance_valid(host.stick) and host.stick_touch<0 and Rect2(host.stick.position,host.stick.size).has_point(p):
				host.stick_touch=event.index;host.stick.axis=host.stick.value(p);host.stick.active=true;host.stick.queue_redraw();host.get_viewport().set_input_as_handled()
		else:
			if host.touch_actions.has(event.index):
				var action: String=str(host.touch_actions[event.index])
				if host.grenade_source=="touch"+str(event.index) and not event.canceled:update_grenade_drag(host,p)
				host.set_action(action,"touch"+str(event.index),false,event.canceled)
				host.touch_actions.erase(event.index);host.get_viewport().set_input_as_handled()
			if event.index==host.stick_touch:host.stick_touch=-1;host.stick.axis=Vector2.ZERO;host.stick.active=false;host.stick.queue_redraw();host.get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if host.touch_actions.has(event.index):
			if host.grenade_source=="touch"+str(event.index):update_grenade_drag(host,host.screen_transform.affine_inverse()*event.position)
			host.get_viewport().set_input_as_handled()
			return
		var dp: Vector2=host.screen_transform.affine_inverse()*event.position
		# A thumb held through a section change or respawn picks the stick back up.
		if host.stick_touch<0 and is_instance_valid(host.stick) and Rect2(host.stick.position,host.stick.size).has_point(dp):
			host.stick_touch=event.index;host.stick.active=true
		if event.index==host.stick_touch:host.stick.axis=host.stick.value(dp);host.stick.queue_redraw();host.get_viewport().set_input_as_handled()
		elif playing and host.actions.has("attack") and host.actions["attack"].hit(dp):
			# A finger still resting on Fire resumes firing on its next movement.
			host.touch_actions[event.index]="attack";host.set_action("attack","touch"+str(event.index),true);host.get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		var p: Vector2=host.screen_transform.affine_inverse()*event.position
		if event.button_index==MOUSE_BUTTON_RIGHT:
			host.mouse_point=event.position
			host.set_action("grenade","mouse-right",event.pressed);host.get_viewport().set_input_as_handled();return
		if event.button_index==MOUSE_BUTTON_LEFT:
			if not event.pressed:
				if host.grenade_source=="mouse-touch":update_grenade_drag(host,p)
				for key in host.actions:host.set_action(key,"mouse-touch",false)
				host.mouse_stick=false;host.mouse_axis=Vector2.ZERO
				if is_instance_valid(host.stick):host.stick.axis=Vector2.ZERO;host.stick.active=false;host.stick.queue_redraw()
				host.set_action("attack","mouse",false)
			else:
				for key in host.actions:
					if host.actions[key].hit(p):
						if key=="grenade" and host.grenade_source.is_empty():host.grenade_drag_origin=p
						host.set_action(key,"mouse-touch",true);host.get_viewport().set_input_as_handled();return
				if is_instance_valid(host.stick) and Rect2(host.stick.position,host.stick.size).has_point(p):host.mouse_stick=true;host.mouse_axis=host.stick.value(p);host.stick.axis=host.mouse_axis;host.stick.active=true;host.stick.queue_redraw();host.get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and not host.mouse_stick and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if host.grenade_source=="mouse-touch":update_grenade_drag(host,host.screen_transform.affine_inverse()*event.position)
		if event.relative.length_squared()>=1.:
			host.active_input="keyboard";host.mouse_aim=true;host.mouse_point=event.position
	elif event is InputEventMouseMotion and host.mouse_stick:
		host.mouse_axis=host.stick.value(host.screen_transform.affine_inverse()*event.position);host.stick.axis=host.mouse_axis;host.stick.queue_redraw();host.get_viewport().set_input_as_handled()

# Godot turns only the first finger into mouse clicks, so a Button under a
# second finger (Pause while a thumb holds the stick, Continue after the last
# life) never fired. Such taps press the Button on release, like a click.
static var mouse_finger:=-1
static var button_fingers:={}

static func second_finger_button(host: AionCampaignGame,event: InputEventScreenTouch) -> bool:
	if event.pressed and not event.canceled:
		if mouse_finger<0 or mouse_finger==event.index:
			mouse_finger=event.index;return false
		var button:=button_at(host,event.position)
		if button==null:return false
		button_fingers[event.index]=button
		return true
	if event.index==mouse_finger:mouse_finger=-1
	if not button_fingers.has(event.index):return false
	var held=button_fingers[event.index]
	button_fingers.erase(event.index)
	if not event.canceled and is_instance_valid(held) and held==button_at(host,event.position):held.pressed.emit()
	return true

static func button_at(host: AionCampaignGame,point: Vector2) -> BaseButton:
	if not is_instance_valid(host.ui):return null
	for node in host.ui.find_children("*","BaseButton",true,false):
		var button: BaseButton=node
		if not button.is_visible_in_tree() or button.disabled or button.mouse_filter==Control.MOUSE_FILTER_IGNORE:continue
		var local:=button.get_global_transform_with_canvas().affine_inverse()*point
		if Rect2(Vector2.ZERO,button.size).has_point(local):return button
	return null

static func stick_event(host: AionCampaignGame,event: InputEvent) -> bool:
	if not is_instance_valid(host.stick):return false
	if event is InputEventScreenDrag:return event.index==host.stick_touch
	if not event is InputEventScreenTouch:return false
	if event.index==host.stick_touch:return true
	var p: Vector2=host.screen_transform.affine_inverse()*event.position
	return event.pressed and not event.canceled and host.stick_touch<0 and Rect2(host.stick.position,host.stick.size).has_point(p)

static func handle_unhandled_input(host: AionCampaignGame,event: InputEvent) -> void:
	if host.fade>=0. or host.world.state=="travel":
		host.release_all();host.get_viewport().set_input_as_handled();return
	if event is InputEventKey:
		if event.echo:return
		if event.keycode==KEY_ESCAPE and event.pressed:
			if host.menu_kind!="":host.menu_back()
			else:host.toggle_pause()
			host.get_viewport().set_input_as_handled();return
		if host.menu_kind!="":return
		if event.pressed and event.physical_keycode in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT] and not host.world.fire_held and not host.down_down:
			host.mouse_aim=false
		match event.physical_keycode:
			KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT,KEY_W,KEY_UP,KEY_S,KEY_DOWN:
				if event.pressed:host.movement_keys[event.physical_keycode]=true
				else:host.movement_keys.erase(event.physical_keycode)
				host.left_down=host.movement_keys.has(KEY_A) or host.movement_keys.has(KEY_LEFT)
				host.right_down=host.movement_keys.has(KEY_D) or host.movement_keys.has(KEY_RIGHT)
				host.up_down=host.movement_keys.has(KEY_W) or host.movement_keys.has(KEY_UP)
				host.down_down=host.movement_keys.has(KEY_S) or host.movement_keys.has(KEY_DOWN)
			KEY_SPACE:host.set_action("jump","keyboard",event.pressed)
			KEY_F,KEY_J:host.set_action("attack","key"+str(event.physical_keycode),event.pressed)
			KEY_G:host.set_action("grenade","keyboard",event.pressed)
			KEY_SHIFT:host.set_action("boost","keyboard",event.pressed)
			KEY_E:
				if event.pressed:host.activate_context()
		host.get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION and host.menu_kind=="" and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			host.mouse_aim=true;host.mouse_point=event.position
		host.set_action("attack","mouse",event.pressed);host.get_viewport().set_input_as_handled()

static func menu_focus(host: AionCampaignGame,delta: int) -> void:
	if host.buttons.is_empty():return
	var focused:=host.get_viewport().gui_get_focus_owner()
	if focused in host.buttons:host.focus_index=host.buttons.find(focused)
	host.focus_index=posmod(host.focus_index+delta,host.buttons.size());host.buttons[host.focus_index].grab_focus()

static func interact_binding(host: AionCampaignGame) -> int:
	for candidate in [JOY_BUTTON_Y,JOY_BUTTON_X,JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		if candidate not in host.pad.bindings.values():return candidate
	return JOY_BUTTON_Y

static func pad_help(host: AionCampaignGame) -> String:
	var skill: Dictionary=MissionHeroAbilities.context(host.world)
	var context_label: String=host.t("ride")+(" / "+host.t(str(skill.label_key)) if bool(skill.visible) else "")
	return (host.t("move")+" ↖ ↑ ↗ ← → ↙ ↓ ↘ · "+host.pad.binding_name("jump")+" "+host.old("control_jump")
		+" · "+host.pad.binding_name("shoot")+" "+host.old("control_shoot")+" · "+host.pad.binding_name("duck")+" "+host.t("grenade")
		+" · "+host.pad.binding_name("boost")+" "+host.old("control_boost")+" · "+str(host.pad.NAMES[host.interact_binding()])+" "+context_label)

static func poll_pad(host: AionCampaignGame) -> void:
	host.pad_axis=Vector2.ZERO;host.pad_look=Vector2.ZERO
	if host.fade>=0. or host.world.state=="travel":return
	var pads:=Input.get_connected_joypads()
	if pads.is_empty():return
	var id: int=pads[0]
	if host.menu_kind!="":
		if host.menu_kind=="continue_offer":
			var horizontal:=Input.get_joy_axis(id,JOY_AXIS_LEFT_X)
			if absf(horizontal)>.55 and host.pad_menu_wait<=0.:
				host.page_continue_hero(1 if horizontal>0. else -1);host.pad_menu_wait=.3
			if absf(horizontal)<.2:host.pad_menu_wait=0.
			return
		var vertical:=Input.get_joy_axis(id,JOY_AXIS_LEFT_Y)
		if absf(vertical)>.55 and host.pad_menu_wait<=0.:menu_focus(host,1 if vertical>0. else -1);host.pad_menu_wait=.25
		if absf(vertical)<.2:host.pad_menu_wait=0.
		return
	var axis:=Input.get_joy_axis(id,JOY_AXIS_LEFT_X)
	if absf(axis)>host.pad.deadzone:host.pad_axis.x=signf(axis)*inverse_lerp(host.pad.deadzone,1.,absf(axis))
	if Input.is_joy_button_pressed(id,JOY_BUTTON_DPAD_LEFT):host.pad_axis.x=-1.
	if Input.is_joy_button_pressed(id,JOY_BUTTON_DPAD_RIGHT):host.pad_axis.x=1.
	var vertical: float=Input.get_joy_axis(id,JOY_AXIS_LEFT_Y)
	if absf(vertical)>host.pad.deadzone:host.pad_axis.y=signf(vertical)*inverse_lerp(host.pad.deadzone,1.,absf(vertical))
	if Input.is_joy_button_pressed(id,JOY_BUTTON_DPAD_UP):host.pad_axis.y=-1.
	if Input.is_joy_button_pressed(id,JOY_BUTTON_DPAD_DOWN):host.pad_axis.y=1.
	var look_x:float=Input.get_joy_axis(id,JOY_AXIS_RIGHT_X)
	var look_y:float=Input.get_joy_axis(id,JOY_AXIS_RIGHT_Y)
	if Vector2(look_x,look_y).length()>maxf(.25,host.pad.deadzone):host.pad_look=Vector2(look_x,look_y).normalized()
	if host.grenade_pad_neutral and host.pad_axis.length()<.2:host.grenade_pad_neutral=false
	if host.grenade_pad_neutral or (host.grenade_source.begins_with("pad") and CampaignGrenade.aiming(host.world)):host.pad_axis=Vector2.ZERO

static func can_assist_walk(host: AionCampaignGame) -> bool:
	if host.workshop!=null or not host.auto_walk or host.walk_assist_needs_step or not host.application_active or host.world.section=="arena" or CampaignRoutes.is_fork(host.world.section):
		return false
	if bool(host.world.mount.ridden) or host.world.entry_guard or host.world.rescue_time>0. or CampaignVehicles.stunned(host.world) or MissionHeroAbilities.compact(host.world):
		return false
	if not host.world.grounded() and not host.auto_walk_moving:
		return false
	var foot:=CampaignRoutes.foot(host.world)
	var ahead_x:=foot.x+75.
	if ahead_x>=host.world.length()-120. or CampaignRoutes.clamp_horizontal(host.world,foot.x,ahead_x)<ahead_x-.1:
		return false
	for object in host.world.objects:
		if str(object.kind)=="gate" and not bool(object.active) and absf(float(object.x)-ahead_x)<110.:
			return false
	for x in [foot.x+24.,ahead_x]:
		var next_floor:=CampaignVehicles.support_below(host.world,x,foot.y-14.)
		if not CampaignGround.has_floor(next_floor) or next_floor-foot.y>25. or next_floor-foot.y< -26.:
			return false
	for hazard in host.world.hazards:
		var x:=float(hazard.x)
		if x>=foot.x-14. and x<=ahead_x+24.:return false
	return true

static func update_arcade_aim(host: AionCampaignGame,dt: float=0.) -> void:
	# Left stick controls movement in X and 8-way aiming in XY. Right stick,
	# when active, overrides aiming without changing movement (twin-stick).
	var axis: float=float(host.right_down)-float(host.left_down)
	var vertical: float=float(host.down_down)-float(host.up_down)
	if host.grenade_source=="keyboard" and CampaignGrenade.aiming(host.world):
		axis=float(host.movement_keys.has(KEY_D))-float(host.movement_keys.has(KEY_A))
		vertical=float(host.movement_keys.has(KEY_S))-float(host.movement_keys.has(KEY_W))
	if absf(host.pad_axis.x)>.01:axis=host.pad_axis.x
	if absf(host.pad_axis.y)>.01:vertical=host.pad_axis.y
	if host.mouse_stick:
		axis=host.mouse_axis.x;vertical=host.mouse_axis.y
	if host.stick_touch>=0 and is_instance_valid(host.stick):
		axis=host.stick.axis.x;vertical=host.stick.axis.y
	var raw:=Vector2(axis,vertical)
	var analog: bool=host.stick_touch>=0 or host.mouse_stick or absf(host.pad_axis.x)>.01 or absf(host.pad_axis.y)>.01
	# A grounded Down press is a low firing stance, not accidental floor aim.
	if vertical>.55 and host.world.grounded() and not bool(host.world.mount.ridden):raw.y=0.
	if host.pad_look.length_squared()>.25:raw=host.pad_look;analog=true
	var move_y:=vertical
	if host.world.character=="armadillo" and analog and not host.down_down and vertical>0. and absf(axis)>=vertical:
		move_y=0.
	if absf(axis)>.25:host.walk_assist_needs_step=false
	var keyboard_direction_held: bool=host.left_down or host.right_down or host.up_down or host.down_down
	host.auto_walk_moving=not CampaignGrenade.aiming(host.world) and not keyboard_direction_held and absf(axis)<.05 and absf(move_y)<.1 and can_assist_walk(host)
	host.world.move_axis=Vector2(.66 if host.auto_walk_moving else axis,move_y)
	# Mouse aim: any angle toward the pointer, unless a stick, pad or W/S aim is in use.
	if host.mouse_aim and not analog and not host.up_down and (not host.down_down or host.world.grounded()) and is_instance_valid(host.view):
		var direction:=host.pointer_aim()
		if direction!=Vector2.ZERO:host.world.steer_aim(direction,0.);return
	if raw.length_squared()<.04:raw=Vector2(1 if host.auto_walk_moving else host.world.facing,0.)
	if not host.world.fire_held and absf(axis)>.25 and absf(raw.y)<.12 and host.pad_look==Vector2.ZERO:
		host.world.steer_aim(Vector2(signf(axis),0.),0.)
		return
	if analog and not bool(host.world.mount.ridden):
		# Sticks aim freely through 360 degrees; a nearly level push stays level.
		if absf(raw.y)<.12*raw.length():raw.y=0.
		host.world.steer_aim(raw.normalized(),dt);return
	var snapped:=Vector2(signf(raw.x) if absf(raw.x)>.25 else 0.,signf(raw.y) if absf(raw.y)>.25 else 0.)
	if snapped.length_squared()<.5:snapped=Vector2(host.world.facing,0.)
	host.world.steer_aim(raw.normalized() if bool(host.world.mount.ridden) else snapped.normalized(),dt)

static func pointer_aim(host: AionCampaignGame) -> Vector2:
	# Direction from the hand (or vehicle saddle) to the pointer, in screen space.
	var offset: Vector2=Vector2(0.,-42.) if bool(host.world.mount.ridden) else Vector2(M1CombatArt.placement(host.world).grip)
	var transform:=host.view.get_global_transform_with_canvas()
	# Between the two possible hand positions, a mirrored hand would cross
	# the pointer and reverse aim again next frame. Use the body centre there.
	var local_point:=transform.affine_inverse()*host.mouse_point
	if absf(local_point.x-host.view.at(host.world.player).x)<=absf(offset.x):offset.x=0.
	# During _draw the view already subtracts camera_y from its ground line.
	# Pointer events use the unshifted line, so project the same visible grip.
	var hand:=host.world.player+offset-Vector2(0.,host.view.camera_y)
	var toward:=host.mouse_point-transform*host.view.at(hand)
	return toward.normalized() if toward.length()>10. else Vector2.ZERO
