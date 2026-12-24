extends SceneTree
## Testes: grava um perfil com o nome pedido. -- ARQUIVO NOME
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var f := FileAccess.open("user://%s.json" % a[0], FileAccess.WRITE)
	f.store_string(JSON.stringify({"nome": a[1]}))
	f.close()
	quit()
