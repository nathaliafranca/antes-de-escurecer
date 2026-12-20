#!/bin/sh
# Configura ESTE clone para só commitar/enviar com o e-mail pessoal do GitHub.
# Uso: sh tools/setup-git-guard.sh <email-pessoal> "<nome>" [regex-de-termos-proibidos]
# Os valores ficam só na config local (.git/config), não vão para o repositório.
set -e
[ $# -ge 2 ] || { echo "Uso: sh tools/setup-git-guard.sh <email-pessoal> \"<nome>\" [regex-proibida]"; exit 1; }
cd "$(git rev-parse --show-toplevel)"
git config --local user.email "$1"
git config --local user.name "$2"
git config --local antes.allowedEmail "$1"
[ -n "$3" ] && git config --local antes.blockedPatterns "$3"
git config --local core.hooksPath tools/git-hooks
echo "OK: identidade fixada neste clone e hooks ativados (core.hooksPath=tools/git-hooks)."
echo "Verifique: git config user.email"
