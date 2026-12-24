# Exercício 1: primeiro deploy

A API deveria estar rodando com 2 réplicas, usando a imagem que você construiu e carregou no cluster. Os pods foram criados, mas nenhum chega a rodar.

**Objetivo:** 2 pods prontos, com a imagem deste projeto.

## Pistas

- Em que estado os pods estão? `kubectl get pods` mostra uma palavra importante na coluna `STATUS`.
- O fim da saída de `kubectl describe pod` lista os eventos. O que o cluster tentou fazer?
- Compare com o que existe na sua máquina: `docker image ls devops-lab`.

## Como fazer

Os comandos partem da pasta `labs/kubernetes`.

```bash
kubectl --context kind-devops-lab apply -f exercicios/01-primeiro-deploy/manifest.yaml
kubectl --context kind-devops-lab -n lab-ex1 get pods
```

Investigue, corrija o `manifest.yaml`, aplique de novo e verifique:

```bash
./exercicios/01-primeiro-deploy/verificar.sh
```

Ao terminar, limpe:

```bash
kubectl --context kind-devops-lab delete namespace lab-ex1
```
