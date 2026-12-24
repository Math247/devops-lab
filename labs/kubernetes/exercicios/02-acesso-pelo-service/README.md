# Exercício 2: acesso pelo Service

Os 2 pods estão rodando e prontos, mas quem tenta usar a API pelo Service não recebe resposta.

**Objetivo:** `/health` responde através do Service.

## Pistas

- Os pods estão saudáveis, então o problema está no caminho até eles.
- Um Service não conhece pods pelo nome. Como ele descobre para quem enviar o tráfego?
- Quantos endereços aparecem em `kubectl get endpointslices`?

## Como fazer

Os comandos partem da pasta `labs/kubernetes`.

```bash
kubectl --context kind-devops-lab apply -f exercicios/02-acesso-pelo-service/manifest.yaml
kubectl --context kind-devops-lab -n lab-ex2 get pods
```

Investigue, corrija o `manifest.yaml`, aplique de novo e verifique:

```bash
./exercicios/02-acesso-pelo-service/verificar.sh
```

Ao terminar, limpe:

```bash
kubectl --context kind-devops-lab delete namespace lab-ex2
```
