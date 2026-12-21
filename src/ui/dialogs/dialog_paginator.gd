class_name DialogPaginator
extends RefCounted
## Quebra o texto em linhas por palavra e junta as linhas em páginas (lógica pura).
## `measure` recebe um texto e devolve a largura em pixels; assim dá para testar sem fonte.

## Largura medida com uma fonte e um tamanho.
static func font_measure(font: Font, font_size: int) -> Callable:
	return func(text: String) -> float:
		return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

## Linhas que cabem em `width`. Quebra nas palavras; uma palavra maior que a largura é partida.
## "\n" força uma nova linha.
static func wrap_lines(text: String, measure: Callable, width: float) -> Array[String]:
	var lines: Array[String] = []
	for paragraph in text.split("\n"):
		var current := ""
		for word in paragraph.split(" ", false):
			var candidate := word if current == "" else current + " " + word
			if measure.call(candidate) <= width:
				current = candidate
				continue
			if current != "":
				lines.append(current)
				current = ""
			# palavra sozinha maior que a largura: parte em pedaços
			while measure.call(word) > width and word.length() > 1:
				var cut := word.length() - 1
				while cut > 1 and measure.call(word.substr(0, cut)) > width:
					cut -= 1
				lines.append(word.substr(0, cut))
				word = word.substr(cut)
			current = word
		lines.append(current)
	return lines

## Páginas com até `max_lines` linhas cada (linhas unidas por "\n"). Texto vazio = 1 página vazia.
static func paginate(text: String, measure: Callable, width: float, max_lines: int = 2) -> Array[String]:
	var lines := wrap_lines(text, measure, width)
	var pages: Array[String] = []
	var i := 0
	while i < lines.size():
		pages.append("\n".join(lines.slice(i, i + max_lines)))
		i += max_lines
	if pages.is_empty():
		pages.append("")
	return pages
