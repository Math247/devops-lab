#!/usr/bin/env bash
set -uo pipefail
NS=lab-ex4
source "$(dirname "$0")/../lib.sh"

iniciar "Exercício 4: configuração"
verificar_imagem
verificar_rollout

esperado="$(k get configmap devops-lab-config -o 'jsonpath={.data.UVICORN_LOG_LEVEL}' 2>/dev/null)"
if [ "$esperado" = "warning" ]; then
  ok "o ConfigMap define o nível de log 'warning'"
else
  falta "o ConfigMap 'devops-lab-config' deve existir e manter UVICORN_LOG_LEVEL como 'warning'"
fi

referencias="$(do_container '.envFrom[*].configMapRef.name') $(do_container '.env[*].valueFrom.configMapKeyRef.name')"
if [[ " $referencias " == *" devops-lab-config "* ]]; then
  ok "o Deployment se refere ao ConfigMap"
else
  falta "nada no Deployment se refere ao ConfigMap" \
    "kubectl --context $CONTEXTO -n $NS describe deployment devops-lab"
fi

if [ -n "$(do_container '.env[?(@.name=="UVICORN_LOG_LEVEL")].value')" ]; then
  falta "o nível de log está escrito direto no Deployment; ele deve vir só do ConfigMap"
fi

atual="$(k exec deployment/devops-lab -- printenv UVICORN_LOG_LEVEL 2>/dev/null)"
if [ -n "$atual" ] && [ "$atual" = "$esperado" ]; then
  ok "o container recebeu o valor do ConfigMap"
else
  falta "dentro do container, UVICORN_LOG_LEVEL vale '${atual:-(vazio)}'" \
    "kubectl --context $CONTEXTO -n $NS exec deployment/devops-lab -- printenv"
fi

concluir
