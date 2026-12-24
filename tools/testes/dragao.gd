extends SceneTree
## Filma o dragão voando: uma tira de quadros (--saida=pasta) e o maior salto de ângulo da asa entre quadros. Precisa de janela.
## godot --rendering-method mobile --path . -s res://tools/testes/dragao.gd -- --auto --semente=8 --foto=x --em=999 --saida=pasta
func _initialize() -> void:
	await process_frame
	await process_frame
	var j: Node = load("res://scenes/jogo.tscn").instantiate()
	root.add_child(j)
	await create_timer(3.0).timeout
	var pasta := "."
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="):
			pasta = a.substr(8)
	var v: Node3D
	for f: Node3D in j.feras:
		if f.f.tipo == "dragao":
			v = f
	j.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.far = 9000.0
	root.add_child(cam)
	cam.make_current()
	var ant := Quaternion.IDENTITY
	var pior := 0.0
	var passo := 0.0
	var k := 0
	var t := 0.0
	var relogio := Time.get_ticks_usec()
	while k < 12:
		await process_frame
		var dt := (Time.get_ticks_usec() - relogio) / 1e6
		relogio = Time.get_ticks_usec()
		t += dt
		var fr := Vector3(cos(v.f.rumo), 0, -sin(v.f.rumo))
		var lado := Vector3(sin(v.f.rumo), 0, cos(v.f.rumo))
		cam.global_position = v.position + (lado * 0.8 + fr * 0.55).normalized() * 52.0 + Vector3(0, 12, 0)
		cam.look_at(v.position)
		var q: Quaternion = v._rig._wings[0].get_bone_pose_rotation(0)
		if t > 0.3 and dt < 0.05:
			pior = maxf(pior, ant.angle_to(q) / dt)
		ant = q
		if t > 2.0 and t - passo > 0.32:
			passo = t
			root.get_texture().get_image().save_png("%s/dr_%02d.png" % [pasta, k])
			k += 1
			relogio = Time.get_ticks_usec()
			print("TESTE %.1f s: rola %.2f arfa %.2f esforço %.2f altura %.0f" % [t, v._rola, v._arfa, v._esforco, v.position.y])
		if k == 6 and v.f.alvo == null:      # da metade em diante, atacando: não pode dar tranco
			v.f.alvo = j.eu
			j.eu.pos = v.f.pos + fr * 55.0 - Vector3(0, 12, 0)
	print("TESTE asa: maior velocidade angular %.1f rad/s" % pior)
	quit()
