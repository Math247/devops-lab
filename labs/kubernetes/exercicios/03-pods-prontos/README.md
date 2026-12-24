# Exercício 3: pods prontos

Os pods aparecem como `Running` e não reiniciam, mas ficam em `0/1` na coluna `READY` e o rollout nunca termina.

**Objetivo:** 2 pods prontos, com as duas verificações de saúde (readiness e liveness) ativas e feitas por HTTP.

## Pistas

- `Running` e `Ready` são coisas diferentes. Quem decide se um pod está pronto?
- Os eventos do pod dizem qual verificação falha e com qual resposta.
- Os logs da API mostram o que ela recebe e o que responde.
- Apagar a verificação faz o sintoma sumir, mas não resolve o problema.

## Como fazer

Os comandos partem da pasta `labs/kubernetes`.

```bash
kubectl --context kind-devops-lab apply -f exercicios/03-pods-prontos/manifest.yaml
kubectl --context kind-devops-lab -n lab-ex3 get pods
```

Investigue, corrija o `manifest.yaml`, aplique de novo e verifique:

```bash
./exercicios/03-pods-prontos/verificar.sh
```

Ao terminar, limpe:

```bash
kubectl --context kind-devops-lab delete namespace lab-ex3
```
