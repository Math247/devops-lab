# Exercício 5: recursos

A imagem está certa, a configuração também, mas os pods reiniciam sem parar.

**Objetivo:** 2 pods estáveis, com requests e limits de memória definidos. O limite deve ter folga, mas não passar de 256Mi.

## Pistas

- `kubectl describe pod` mostra o `Last State` do container. Qual foi o motivo e o código de saída?
- Os logs podem não ajudar: o processo não teve chance de se despedir.
- Para escolher um valor, meça. Num pod saudável, por exemplo o dos manifests base, o pico de memória em bytes está em `/sys/fs/cgroup/memory.peak`.

## Como fazer

Os comandos partem da pasta `labs/kubernetes`.

```bash
kubectl --context kind-devops-lab apply -f exercicios/05-recursos/manifest.yaml
kubectl --context kind-devops-lab -n lab-ex5 get pods
```

Investigue, corrija o `manifest.yaml`, aplique de novo e verifique:

```bash
./exercicios/05-recursos/verificar.sh
```

Ao terminar, limpe:

```bash
kubectl --context kind-devops-lab delete namespace lab-ex5
```
