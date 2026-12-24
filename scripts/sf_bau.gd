class_name SfBau
extends RefCounted
## Baú numa ilha, carga caindo do céu ou destroço de navio.

var id := 0
var pos := Vector3.ZERO
var grau := 1          ## 3 = raro
var tipo := "ilha"     ## ilha, carga, destroco
var itens: Array = []
var sucata := 0
var kit := false
var chega := 0.0       ## segundos até pousar (carga)
var aberto := false
