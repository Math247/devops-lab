#!/usr/bin/env bash
set -uo pipefail
NS=lab-ex5
source "$(dirname "$0")/../lib.sh"

LIMITE_MAXIMO=$((256 * 1024 * 1024))

# Converte uma quantidade do Kubernetes (128Mi, 100M, 1Gi...) para bytes.
em_bytes() {
  local numero="${1%%[!0-9]*}"
  case "$1" in
    *Ki) echo $((numero * 1024)) ;;
    *Mi) echo $((numero * 1024 ** 2)) ;;
    *Gi) echo $((numero * 1024 ** 3)) ;;
    *k) echo $((numero * 1000)) ;;
    *M) echo $((numero * 1000 ** 2)) ;;
    *G) echo $((numero * 1000 ** 3)) ;;
    *) echo "$numero" ;;
  esac
}

iniciar "Exercício 5: recursos"
verificar_imagem

if [ -n "$(do_container .resources.requests.memory)" ]; then
  ok "o request de memória está definido"
else
  falta "defina um request de memória"
fi

limite="$(do_container .resources.limits.memory)"
if [ -z "$limite" ]; then
  falta "defina um limite de memória: sem ele, um pod pode consumir a memória do nó"
elif [ "$(em_bytes "$limite")" -gt "$LIMITE_MAXIMO" ]; then
  falta "o limite de memória ($limite) passa de 256Mi: meça quanto a API usa"
else
  ok "o limite de memória está definido e não passa de 256Mi"
fi

verificar_rollout

# Ignora pods que já estão sendo removidos: são da versão anterior.
motivos="$(k get pods -l app=devops-lab -o 'go-template={{range .items}}{{if not .metadata.deletionTimestamp}}{{range .status.containerStatuses}}{{with .lastState.terminated}}{{.reason}} {{end}}{{with .state.terminated}}{{.reason}} {{end}}{{end}}{{end}}{{end}}')"
if [ -z "${motivos// /}" ]; then
  ok "nenhum container foi encerrado"
else
  falta "há containers que foram encerrados e reiniciados" \
    "kubectl --context $CONTEXTO -n $NS describe pods"
fi

# Folga: o pico medido no container não deve passar de 80% do limite.
pico="$(k exec deployment/devops-lab -- cat /sys/fs/cgroup/memory.peak 2>/dev/null)"
if [ -n "$pico" ] && [ -n "$limite" ]; then
  if [ $((pico * 100)) -le $(($(em_bytes "$limite") * 80)) ]; then
    ok "o limite tem folga em relação ao pico medido"
  else
    falta "o pico de memória ($((pico / 1024 / 1024))Mi) está perto demais do limite ($limite)"
  fi
fi

verificar_http
concluir
