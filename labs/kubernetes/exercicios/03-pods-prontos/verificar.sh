#!/usr/bin/env bash
set -uo pipefail
NS=lab-ex3
source "$(dirname "$0")/../lib.sh"

iniciar "Exercício 3: pods prontos"
verificar_imagem
verificar_rollout

# Consulta o pod mais novo direto: o Service só tem endereços quando há pods prontos.
pod="$(k get pods -l app=devops-lab --sort-by=.metadata.creationTimestamp \
  -o 'jsonpath={.items[-1:].metadata.name}' 2>/dev/null)"

for probe in readinessProbe livenessProbe; do
  caminho="$(do_container ".$probe.httpGet.path")"
  if [ -z "$caminho" ]; then
    falta "a $probe por HTTP não existe: remover a verificação esconde o problema"
  elif responde_ok "pods/$pod:8000/proxy$caminho"; then
    ok "a $probe consulta uma rota de saúde da API"
  else
    falta "a $probe não recebe a resposta de saúde esperada" \
      "kubectl --context $CONTEXTO -n $NS describe pods"
  fi
done

verificar_http
concluir
