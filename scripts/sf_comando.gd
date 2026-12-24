class_name SfComando
extends RefCounted
## Um passo de ordens. Jogador e bot usam o mesmo.

var frente := 0.0
var giro := 0.0        ## + = estibordo
var subir := 0.0
var fogo := false      ## segurar carrega, soltar dispara
var alvo: Variant = null      ## quem o jogador escolheu na tela
var trocar_alvo := false
var h1 := false
var h2 := false
var h3 := false         ## especial
var kit := false
var pegar := false
var recusar := false
var melhorar := ""
