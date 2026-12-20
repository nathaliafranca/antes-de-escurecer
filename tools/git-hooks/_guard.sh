#!/bin/sh
# Funções comuns dos hooks. A lista de e-mails/padrões bloqueados fica SÓ na config local
# (git config --local), nunca neste arquivo: nada daqui nomeia empresas ou e-mails.

# Lê TODOS os e-mails permitidos (antes.allowedEmail pode ter vários valores), um por linha.
guard_allowed() {
	allowed=$(git config --get-all antes.allowedEmail | tr '[:upper:]' '[:lower:]')
	if [ -z "$allowed" ]; then
		echo "BLOQUEADO: identidade não configurada neste clone." >&2
		echo "Rode: sh tools/setup-git-guard.sh <email-pessoal-do-github> \"<nome>\" [padrao-bloqueado]" >&2
		exit 1
	fi
	echo "$allowed"
}

# Confere um e-mail contra a lista de permitidos. $1=rótulo $2=e-mail
guard_check_email() {
	got=$(echo "$2" | tr '[:upper:]' '[:lower:]')
	if ! echo "$ALLOWED" | grep -qxF "$got"; then
		echo "BLOQUEADO: $1 usa um e-mail que não é um dos pessoais permitidos: '$2'"
		echo "Regra absoluta: nada sobe com e-mail corporativo. Corrija com: git config --local user.email <email-pessoal>"
		exit 1
	fi
}

# Procura padrões proibidos (regex) em texto recebido no stdin; $1=rótulo.
# Devolve 1 se achar (use sempre: ... | guard_check_text "x" || exit 1, pois num pipe o
# "exit" só sairia do subshell).
guard_check_text() {
	patterns=$(git config --get antes.blockedPatterns)
	[ -z "$patterns" ] && return 0
	if grep -iE "$patterns" >/dev/null 2>&1; then
		echo "BLOQUEADO: $1 contém um termo proibido (padrão em antes.blockedPatterns)." >&2
		echo "Remova o trecho antes de continuar." >&2
		return 1
	fi
}
