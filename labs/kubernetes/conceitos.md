# Conceitos

> **Material de estudo**, escrito por quem está começando. Para a definição completa, consulte a [documentação oficial](https://kubernetes.io/pt-br/docs/concepts/).

A ideia central do Kubernetes: você **declara** o estado que quer ("2 cópias desta API") e o cluster trabalha para chegar nele e mantê-lo.

Os exemplos usam os [manifests](manifests/) deste laboratório. Para encurtar os comandos, crie este atalho no terminal:

```bash
alias kl='kubectl --context kind-devops-lab -n devops-lab'
```

## Deployment

Um **pod** é a menor unidade que o Kubernetes executa: um ou mais containers que rodam juntos. Você raramente cria pods direto. O **Deployment** cria os pods, repõe os que morrem e troca a versão aos poucos.

Ele reconhece seus pods pelas **labels**: `spec.selector.matchLabels` precisa casar com `spec.template.metadata.labels`.

```bash
kl describe deployment devops-lab
```

**Experimente:** apague um pod com `kl delete pod <nome>` e veja outro surgir com `kl get pods`.

**Erros comuns**
- Editar ou apagar o pod para corrigir algo. O Deployment recria o pod com o defeito; corrija o Deployment.
- Ver `ErrImagePull` ou `ImagePullBackOff` e culpar a aplicação. Ela nem começou: o nó não conseguiu a imagem.
- Construir a imagem e esquecer de carregá-la no kind.
- Reusar a mesma tag e esperar que os pods mudem. Para o Deployment, nada mudou; é preciso `kl rollout restart deployment/devops-lab`.

## Service

Pods são trocados o tempo todo, e o IP muda junto. O **Service** oferece um endereço estável e distribui as conexões entre os pods **prontos** cujas labels casam com o seu `selector`.

São duas portas: `port` é a do Service, e `targetPort` é a do container.

```bash
kl get endpointslices -l kubernetes.io/service-name=devops-lab
```

Essa lista mostra os pods que o Service encontrou. Se estiver vazia, o problema está no selector ou os pods não estão prontos.

**Erros comuns**
- Um selector que não casa com as labels. O Kubernetes aceita sem reclamar, e o Service fica sem destino.
- Confundir `port` com `targetPort`.
- Tentar abrir um Service `ClusterIP` no navegador. Ele só existe dentro do cluster; no laboratório, use `port-forward`.

## Probes

São verificações que o Kubernetes faz no container de tempos em tempos.

| Probe | Pergunta | Se falhar |
|---|---|---|
| **readiness** | Pode receber tráfego? | O pod sai do Service, mas não reinicia |
| **liveness** | Está travado? | O container é reiniciado |

No `kl get pods`, `Running` diz que o container está rodando. A coluna `READY` diz se ele passou na readiness.

```bash
kl describe pods -l app=devops-lab
```

As falhas aparecem no fim, em `Events`, como `Readiness probe failed`.

**Erros comuns**
- Apontar para um caminho ou porta que não existe.
- Uma liveness apressada demais, que reinicia a aplicação antes de ela terminar de subir.
- Fazer a liveness depender do banco de dados. Se o banco cair, todos os pods reiniciam sem necessidade.
- Remover a probe para o erro sumir.

## ConfigMap

Guarda configuração **não sensível** fora da imagem, para que a mesma imagem sirva em ambientes diferentes. Criar o ConfigMap não basta: o Deployment precisa se ligar a ele, como variáveis de ambiente (`envFrom`, `env`) ou como arquivos (`volumes`).

```bash
kl get configmap devops-lab-config -o yaml
```

Para ver o que chegou de fato ao container:

```bash
kl exec deployment/devops-lab -- printenv UVICORN_LOG_LEVEL
```

**Erros comuns**
- Criar o ConfigMap e não ligá-lo ao Deployment. Nada falha, e a configuração é ignorada.
- Alterar o ConfigMap e esperar que o pod perceba. Variáveis de ambiente são lidas só na criação do container; use `kl rollout restart deployment/devops-lab`.
- Citar um ConfigMap que não existe: o pod para em `CreateContainerConfigError`.

## Secret

Funciona como o ConfigMap, mas para dados sensíveis, e permite controlar o acesso separadamente.

**Base64 não é criptografia.** Quem consegue ler o Secret consegue ler o valor. Por padrão, o cluster também não o criptografa ao gravar.

```bash
kl describe secret devops-lab-secret-exemplo
```

O `describe` mostra só o tamanho. Para ver como é fácil ler o valor, que aqui é fictício:

```bash
kl get secret devops-lab-secret-exemplo -o jsonpath='{.data.EXEMPLO_TOKEN}' | base64 -d
```

**Erros comuns**
- Commitar um Secret real achando que base64 protege. O deste laboratório só está no Git por ser um exemplo fictício.
- Pôr texto puro em `data`, que exige base64. Para texto puro, use `stringData`.
- Imprimir o valor nos logs da aplicação.

## Requests e limits

- **Request** é o que o pod reserva. O Kubernetes usa esse número para escolher um nó com espaço.
- **Limit** é o teto. Passar dele tem efeitos diferentes:

| Recurso | Ao passar do limite |
|---|---|
| CPU | O container fica mais lento, mas continua rodando |
| Memória | O container é encerrado: `OOMKilled`, código 137 |

Unidades: `500m` de CPU é meio núcleo; `128Mi` são 128 mebibytes.

```bash
kl describe pods -l app=devops-lab
```

Procure por `Limits`, `Requests` e, se houve reinício, `Last State`. Para medir o pico de memória do container, em bytes:

```bash
kl exec deployment/devops-lab -- cat /sys/fs/cgroup/memory.peak
```

Neste laboratório, a API recém-iniciada chegou a cerca de 45 MiB. Por isso os manifests pedem 64Mi e limitam em 128Mi. Sob carga, o número pode ser maior.

**Erros comuns**
- Chutar os valores em vez de medir.
- Escrever `128m` de memória. O `m` significa milésimos: isso é menos de 1 byte.
- Pedir mais do que qualquer nó oferece: o pod fica em `Pending`.
- Usar `kubectl top` no kind e receber erro. Ele depende do metrics-server, que não vem instalado.

## securityContext

Define com que permissões o container roda. Nos manifests base, ele não pode ser root, ganhar privilégios nem gravar no próprio disco.

```bash
kl get deployment devops-lab -o jsonpath='{.spec.template.spec.containers[0].securityContext}'
```

Para ver o efeito, tente gravar um arquivo. O erro `Read-only file system` é o esperado:

```bash
kl exec deployment/devops-lab -- touch /tmp/teste
```

Os exercícios não usam `securityContext`, para manter cada manifest focado no problema a resolver.

**Erros comuns**
- Usar `runAsNonRoot: true` com uma imagem que roda como root. O pod para em `CreateContainerConfigError`.
- Ativar `readOnlyRootFilesystem` numa aplicação que grava arquivos temporários. Ela precisa de um volume para isso.

## Roteiro para investigar

1. `kl get pods`: qual é o status? Está pronto? Reiniciou?
2. `kl describe pod <nome>`: o que dizem os eventos?
3. `kl logs <nome>`: o que a aplicação disse? Se reiniciou, acrescente `--previous`.
4. `kl get endpointslices`: o Service encontrou os pods?
