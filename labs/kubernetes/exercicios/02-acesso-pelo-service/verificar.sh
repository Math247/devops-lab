#!/usr/bin/env bash
set -uo pipefail
NS=lab-ex2
source "$(dirname "$0")/../lib.sh"

iniciar "Exercício 2: acesso pelo Service"
verificar_imagem
verificar_rollout

prontos="$(k get endpointslices -l kubernetes.io/service-name=devops-lab \
  -o 'jsonpath={.items[*].endpoints[*].conditions.ready}' 2>/dev/null | grep -ow true | wc -l)"
if [ "$prontos" -ge 2 ]; then
  ok "o Service encontrou $prontos pods"
else
  falta "o Service encontrou $prontos pod(s); deveriam ser pelo menos 2" \
    "kubectl --context $CONTEXTO -n $NS describe service devops-lab"
fi

verificar_http
concluir
