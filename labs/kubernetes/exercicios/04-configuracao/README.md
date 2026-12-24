# Exercício 4: configuração

O ConfigMap define que a API deve registrar só avisos (`warning`). Tudo está rodando, sem nenhum erro, mas os logs continuam cheios de linhas de acesso.

**Objetivo:** os pods usam o nível de log definido no ConfigMap, sem repetir o valor no Deployment.

## Pistas

- Este é o tipo de erro que não gera alerta: olhe o que acontece dentro do container, não só o status.
- Quais variáveis de ambiente o container tem? Experimente `printenv` com `kubectl exec`.
- Criar um ConfigMap basta para um pod usá-lo?

## Como fazer

Os comandos partem da pasta `labs/kubernetes`.

```bash
kubectl --context kind-devops-lab apply -f exercicios/04-configuracao/manifest.yaml
kubectl --context kind-devops-lab -n lab-ex4 get pods
```

Investigue, corrija o `manifest.yaml`, aplique de novo e verifique:

```bash
./exercicios/04-configuracao/verificar.sh
```

Ao terminar, limpe:

```bash
kubectl --context kind-devops-lab delete namespace lab-ex4
```
