# Funções comuns dos corretores. Carregado com "source", não executado direto.
# Os corretores só leem o cluster: não alteram nem corrigem nada.

# Contexto fixo: nunca usa o contexto atual, que pode apontar para outro cluster.
CONTEXTO="${KUBE_CONTEXT:-kind-devops-lab}"
ESPERA="${ESPERA:-30}" # segundos que o rollout tem para terminar
PENDENCIAS=0

k() { kubectl --context "$CONTEXTO" -n "$NS" "$@"; }

# Lê um campo do Deployment: campo '{.spec.replicas}'
campo() { k get deployment devops-lab -o "jsonpath=$1" 2>/dev/null; }
do_container() { campo "{.spec.template.spec.containers[0]$1}"; }

ok() { echo "  [ok]    $1"; }
falta() {
  echo "  [falta] $1"
  [ -z "${2:-}" ] || echo "          Investigue: $2"
  PENDENCIAS=$((PENDENCIAS + 1))
}
parar() {
  echo "  [erro]  $1"
  exit 2
}

iniciar() {
  echo "$1"
  command -v kubectl >/dev/null || parar "kubectl não encontrado. Veja labs/kubernetes/README.md."
  k get --raw /readyz --request-timeout=5s >/dev/null 2>&1 ||
    parar "o cluster do contexto '$CONTEXTO' não responde. Ele foi criado?"
  k get deployment devops-lab >/dev/null 2>&1 ||
    parar "Deployment 'devops-lab' não existe no namespace '$NS'. Você aplicou o manifest?"
}

# "rollout status" só passa quando todos os pods são da versão mais recente.
# Contar pods prontos não basta: os antigos continuam de pé num rollout quebrado.
verificar_rollout() {
  local replicas
  replicas="$(campo '{.spec.replicas}')"
  if [ "${replicas:-0}" -lt 2 ]; then
    falta "o Deployment deve manter pelo menos 2 réplicas (agora: ${replicas:-0})"
  elif k rollout status deployment/devops-lab --timeout="${ESPERA}s" >/dev/null 2>&1; then
    ok "todos os $replicas pods estão prontos na versão mais recente"
  else
    falta "o rollout não terminou em ${ESPERA}s: há pods que não ficaram prontos" \
      "kubectl --context $CONTEXTO -n $NS get pods"
  fi
}

# Faz uma requisição pela API do Kubernetes, sem precisar de port-forward.
# Tenta 3 vezes, porque um pod recém-criado pode levar alguns segundos.
responde_ok() {
  local tentativa
  for tentativa in 1 2 3; do
    k get --raw "/api/v1/namespaces/$NS/$1" --request-timeout=5s 2>/dev/null |
      grep -q '"status":"ok"' && return 0
    [ "$tentativa" -eq 3 ] || sleep 2
  done
  return 1
}

verificar_http() {
  if responde_ok "services/devops-lab:http/proxy/health"; then
    ok "/health responde através do Service"
  else
    falta "/health não responde através do Service" \
      "kubectl --context $CONTEXTO -n $NS get endpointslices"
  fi
}

verificar_imagem() {
  local imagem
  imagem="$(do_container .image)"
  case "$imagem" in
    devops-lab:*) ok "o Deployment usa uma imagem deste projeto" ;;
    *) falta "o Deployment deve usar a imagem devops-lab, não '$imagem'" ;;
  esac
}

concluir() {
  echo
  if [ "$PENDENCIAS" -eq 0 ]; then
    echo "Resolvido!"
  else
    echo "Ainda falta: $PENDENCIAS item(ns)."
    exit 1
  fi
}
