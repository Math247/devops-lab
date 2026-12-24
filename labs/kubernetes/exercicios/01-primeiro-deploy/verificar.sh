#!/usr/bin/env bash
set -uo pipefail
NS=lab-ex1
source "$(dirname "$0")/../lib.sh"

iniciar "Exercício 1: primeiro deploy"
verificar_imagem
verificar_rollout
verificar_http
concluir
