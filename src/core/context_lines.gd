class_name ContextLines
extends RefCounted
## Falas que dependem do estado real da criança (só quando a condição ocorreu) e que não se repetem:
## cada fala é dita uma vez por ocorrência.

const AVO_SHOE := "Arrastando o pé desse jeito também, né?"
const MAE_SOFA := "Tira esse pé sujo do sofá!"

static var _avo_shoe_said := false

## A vó comenta o chinelo quebrado, uma vez por vez que ele quebra. "" se não se aplica.
static func take_avo_shoe(chinelo: ChineloQuest) -> String:
	if chinelo.state != ChineloQuest.BROKEN:
		_avo_shoe_said = false
		return ""
	if _avo_shoe_said:
		return ""
	_avo_shoe_said = true
	return AVO_SHOE

static func reset() -> void:
	_avo_shoe_said = false
