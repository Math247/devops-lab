# Laboratório de Kubernetes

> **Material de estudo.** Estou começando a aprender Kubernetes. Nada aqui representa experiência de produção, e os manifests não foram feitos para uso em produção. Todos os valores são fictícios.

O laboratório roda a API deste repositório num cluster local e traz cinco exercícios, cada um com um manifest quebrado de propósito.

| Caminho | Conteúdo |
|---|---|
| [manifests/](manifests/) | Versão que funciona, para usar como referência |
| [exercicios/](exercicios/) | Cinco problemas para investigar e corrigir |
| [conceitos.md](conceitos.md) | Explicação curta de cada conceito, com comandos |

## Antes de começar

Você precisa de Docker, Make e destas duas ferramentas:

- **kubectl**, para conversar com o cluster: [como instalar](https://kubernetes.io/docs/tasks/tools/)
- **kind**, que cria um cluster dentro do Docker: [como instalar](https://kind.sigs.k8s.io/docs/user/quick-start/#installation)

Testado com kubectl v1.38.0, kind v0.33.0 e Kubernetes v1.37.0.

## Subir o cluster

Execute tudo a partir da pasta `labs/kubernetes`.

1. Crie o cluster:

   ```bash
   kind create cluster --name devops-lab --wait 90s
   ```

2. Construa a imagem da API e carregue-a no cluster. O cluster não enxerga as imagens do seu Docker, por isso o segundo comando é necessário:

   ```bash
   make -C ../.. build
   kind load docker-image devops-lab:local --name devops-lab
   ```

3. Aplique os manifests e espere os pods ficarem prontos:

   ```bash
   kubectl --context kind-devops-lab apply -f manifests/
   kubectl --context kind-devops-lab -n devops-lab rollout status deployment/devops-lab
   ```

4. Abra um caminho até a API. O comando ocupa o terminal até você apertar Ctrl+C:

   ```bash
   kubectl --context kind-devops-lab -n devops-lab port-forward service/devops-lab 8080:80
   ```

5. Em outro terminal, teste:

   ```bash
   curl localhost:8080/health
   ```

> **Por que `--context` em todo comando?** O kubectl age sobre o cluster do contexto atual, que pode não ser o que você imagina. Informar o contexto evita aplicar um exercício no cluster errado. Os corretores também fazem isso.

## Exercícios

Siga a ordem: cada exercício supõe que você entendeu o anterior.

| # | Exercício | O que ensina |
|---|---|---|
| 1 | [Primeiro deploy](exercicios/01-primeiro-deploy/README.md) | Ler o status e os eventos de um pod; de onde vem a imagem |
| 2 | [Acesso pelo Service](exercicios/02-acesso-pelo-service/README.md) | Como um Service encontra os pods |
| 3 | [Pods prontos](exercicios/03-pods-prontos/README.md) | A diferença entre rodando e pronto; o papel das probes |
| 4 | [Configuração](exercicios/04-configuracao/README.md) | Levar um ConfigMap até o container; achar um erro silencioso |
| 5 | [Recursos](exercicios/05-recursos/README.md) | Requests e limits; o que acontece quando falta memória |

Em cada exercício:

1. Leia o enunciado e aplique o `manifest.yaml`.
2. Investigue com o `kubectl` antes de abrir o arquivo. Num problema real, você começa pelo sintoma.
3. Corrija o `manifest.yaml` e aplique de novo.
4. Rode o `verificar.sh`. Ele mostra o que ainda falta e onde investigar, mas não diz a resposta.

O corretor só lê o cluster e devolve 0 (resolvido), 1 (ainda falta algo) ou 2 (cluster ou exercício não encontrado). Ele espera até 30 segundos pelos pods; para mudar, use `ESPERA=60 ./exercicios/.../verificar.sh`.

Tente resolver sem comparar com `manifests/`, que contém a versão correta. Para refazer um exercício já commitado, recupere o original com `git restore`.

## Limpar

```bash
kind delete cluster --name devops-lab
```

## Usando minikube

Não testei este caminho. Em princípio, mudam a criação do cluster, o carregamento da imagem e o nome do contexto:

```bash
minikube start -p devops-lab
minikube -p devops-lab image load devops-lab:local
```

Nos comandos `kubectl`, troque `kind-devops-lab` por `devops-lab`. Nos corretores, informe o contexto: `KUBE_CONTEXT=devops-lab ./exercicios/.../verificar.sh`.
