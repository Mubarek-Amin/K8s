<h1 style="text-align: center;">  K8s </h1>

### What is K8s?
- Container Orchestration tool used to manage containers and microservices on a large scale

### K8s Architecture -
- Controle Plane/Master Node
  - Kube API server
  - Scheduler
  - Cloud controller
- Worker Nodes
  - Replica sets
  - Pods
  - Namespaces

- Pods
  - Pod lifecyle - 

  - Container states - CrashLoopBackOff

  - Init containers - First container to start. Pulls secrets,Waits for DB defined under spec.initContainer

  - Sidecar pattern - Helper container that runs alongside the app in a pod with a specific purpose (collect logs, service mesh proxy)

  - Adapter pattern - Container that transforms data to and from the app. i.e. from JSON to plain text for metrics

  - Ephemeral containers - Temporary container used to debug containers you cant exec into.Defined under ephemeralContainers and is not part of the normal spec. Command -- `kubectl debug -it <pod-name> --image=busybox --target=(container-name)`

  - QOS classes - Guaranteed = , Burstable, Besteffort

  - Probes - Liveness -- Is the container alive. Readiness -- Is it ready to serve traffic. Startup -- Has the app started(disables other probes until it succeeds)

  - Resource Requests & Limits -- Requests - minimun allocated RAM and CPU container needs to serve. Limit - maximum allowed before its killed(CPU throttles). 500mi = 1/2 CPU. 128Mi = 128Mb

  - Limit Ranges -- Policy object that enforces per-container or pod resources within a namespace.

  - Resource Quota -- Enforces aggregate resource usage per namespace. e.g. Team B has total allocated 5CPU, 10Gi,. Also tracks pods and PVCs. Prevents Cluster resources being drained.

  - Static pods -- Manifest lives in etc/kubernetes/manifests, and are scheduled via kubelet when a control plane is bootstrapped. Useful for when an API server goes down. Registers a mirror pod in the Api.



- Replica Sets

#### Services -
 Connectors in the cluster that allow resources to communicate wether it be internally(pods) or externally (cloud).

 - Cluster-IP -- Service is only reachable within the cluster by giving the service a stable IP address(default service type). -- tmp shell to verify with curl.(1 DNS record)

 - Node Port -- Opens a port on each node in the cluster and forwards traffic to the service. Useful for exposing the service to resources outside the cluster without a load balancer

 - Load Balancer -- Distributes traffic amongst pods in the cluster. Auto-creates an external load balancer via CP to handle user facing traffic.

 - Headless Service - Disables Cluster IP and returns all pods A records mapped to their IP. Useful for debugging or for custom LB since it returns dns records.

 - ExternalName Service - allows pods to directly access an external domain. Maps the svc name to an ext name. Useful for consistent DNS names for external services. e.g. pods accessing a db at db-example.com

### Deployment Strategy

  - Rolling Updates - Roll out new updates per MaxSurge = How many extra replicas per replica set. e.g. 4 pods old image + 1 pod new image. MaxUnavailable = How many allowed to be unavailable at one time. Default for both is 25%

  - Recreate Strategy - Useful when old and new aps cant co-exist. Kills old spec and leaves a gap before the new spec is ready. e.g. DB migrations

  - Rollbacks - Rollback to a previous stable deployment. Old ReplicaSet is kept but scaled down to 0.
   `kubectl rollout history deployment <name>` to see the revision history of the deployment.
   `kubectl rollout undo deployment <name>` to rollback to previous version.
   `kubectl rollout undo deployment <name> --to-revision=$1` to pin a specific revision.

   - Problem with Deployments -- For stateless applications scaling pods is fine but for stateful applications where e.g. Nodes are dependent on Node 0 or for a DB cluster, pods can not be spun up at random as they need stable identity and storage.

   - Stateful Sets -- A controller that manages statful applications. Pods get predictable names and each pod gets its own PVC so when one dies it reattaches the same name to the volume.Also orders scaling and deployments in order.



### Manifests
 - Labels -- Key-Value pairs attached to objects. Useful for debugging e.g. finding all Prod pods with `kubectl get pod -l env=production` is an equality based selector. and the other type is set-based which specifies a set of values that has to pass (useful when you dont know the value but know the key).

 - Annotations -- Used for devs in metadata for documentation. Cant be scraped or used outside of it.
  

### Networking

 - Pods - Flat model -- All pods can communicate with all pods in a cluster.Each pod IP is accessible anywhere in the cluster

 - Service Meshes -- Moves service-to-service communication management out the apps and in the infrastructure. Sidecar proxy in each pod intercepts traffic. Data plane pushes policies, certs and routes to proxies. Prevents duplicated logic, security drift and hard debugging due to network code leaking into every microservice.

 - Ingress vs Service Mesh -- Ingress lives on the cluster edge and handles traffic from users, TLS termination and routing. Service meshes live in pods and handles comms between services, mTLS and policies.

 - Network Policies - Ties down which resources can communicate with which. Two main ones being Ingress and Egress. 

 - Ingress Controller - Ingress controller enforces ingress rules from the resources and makes sure traffic is routed correctly to the services. e.g. nginx controller creates an nginx conf in a pod and manages it.

 - CNI - Kubernetes doesnt actually handle networking, the Controller Network Interface does. The kubelet calls the CNI plugin and that assigns ip addresses, sets up network interface and configures routing. Flannel, Cilio.

 - EndpointSlice - When a a new pod is spun up, k8s needs to update the object endpoint. This is fine for small quantity ednpoints but when there are thousands of pods autoscaling, it takes a toll on memory and the kube proxy and api server. So EndpointSlicing groups pods in to a portion of an endpoint and only the changed endpoint gets updated.

 - North-South vs East-West -- N-S refers to traffic flowing in and out the cluster whereas E-W refrs to in cluster traffic e.g. pod to pod.

    #### DNS
      -  

 ### Storage

 - Pods are ephemeral meaning they are destroyed and brought back frequently. Persisten storage ensures even if the pod goes down the data is held and a new pod can pick it up. Useful for stateful applications(DBs or queues).

 - Persistent Volumes (PV) -- Created by Cluster admins. Piece of storage set aside for applications. Abstracts the underlying storage details(doesnt worry if its from the cloud or local disk).

 - Ephemeral Volumes (EV) -- Storage that exists for the lifetime of the pod. Empty dirs tht can hold files such as secrets,caches and useful for sharing data between containers in a pod. Only for temp, short-lived data.

 - Persistent Volume Claim (PVC) -- A way for applications to request storage from a PV. Binds to PV.

 - Container storage Interface (CSI) -- API that lets Kubernetes talk to any storage backend. Vendors(AWS) ship plugins that integrate into K8s.
    - Controller plugin - Provisions volumes
    - Node plugin - Mounts volumes to pods on a node
    - Driver - talks to backend (EBS)

 - Pre-Dynamic Provisioning -- When a resource requests storage the cluster admin manually creates a PV in a CP. The problem lies in scaling, multiple requests, thousands of volumes = long wait times for a PV.



   #### Dynamic Provisioning Flow -
    - Define storage classes which tells developers how to create volumes and devs request storage and Kubernetes creates it automatically.

    - Storage Class - defines how the storage gets provisioned. e.g. driver(aws ebs),paramaters(disk type,encryption),reclaim policy(on death what to do).

    - PVC -- StorageClass is defined and Kubernetes auto creates the PVs for you to bind to. e.g.(10Gi on gp2). Different type of mode access.(1 rw, many r, many rw) `kubectl get pv` or `pvc`, shows bound.

    - Pod Mounts -- Pod mounts the PVC at /data. Uses volumeMounts to access the data in the PV.


### Secrets
- Config Maps -- Way for K8s to store non-confidential data that apps may need (envs , file paths). Stored on containers as volumes in `/etc/config`.

- Secrets -- Base64 encoded and can be mounted as volumes in a pod or exposed as env variables.`/etc/secret-volume`. Data is not encrypted, KMS is needed for encryption as well as RBAC hardening.

- External Secrets Operator(ESO) -- Syncs secrets from External Secrets Manager to your cluster. ESM --> ESO --> K8s secret mounted in Pod. 

- Sealed Secrets -- Local encryption of secrets for teams(using kubeseal) that use GitOps but dont have ESM and cant commit to git due to lack of encryption. Local encryption(public key) --> Applied to cluster --> SS controller decrypts(private key) --> mounted on pod.

### Ingress & External Access
 - Cert Manager - a K8s controller that automates certificate issuing,renewal and is integrated with ingressand Lets Encrypt. Cluster issuer points at Lets encrypt and defines how to get the certificate. Cert resource gets it and and the cert manager generates a cert signing request and completes the challenge with lets encrypt and proves you own the domain by serving a token via DNS-01 or HTTP. Once validated by LE, its signed and stored as a K8s secret. Ingress then refercenes it for TLS.

 - ExternalDNS - Instead of manually adding records pointing to the ingress controller when a new hostname is created, ExternalDNS runs in the cluster and watches for ingress resources with hostname rules and auto creates DNS records in your provider. Works well with Cert manager.

 - Gateway API - the successor to the Ingress API (Ingress is now frozen). **ingress-nginx hit EOL Mar 2026** (no more patches) and its planned replacement InGate was scrapped, so the K8s project points everyone here. Splits responsibilities: GatewayClass (who implements it) → Gateway (the listener/LB) → HTTPRoute (routing rules), so app teams own routes without touching the LB. Implemented by Traefik, Envoy Gateway, Istio. On EKS the controller options are Traefik (keeps cert-manager + external-dns) or AWS Load Balancer Controller (real ALBs + ACM).

 - Finding charts - use **Artifact Hub** (artifacthub.io) to discover + verify (Official/Verified Publisher badge), then install from the **project's OWN official repo**, never a third-party repackage. Bitnami's free charts/images died Aug 2025 → their charts no longer pull. cert-manager = charts.jetstack.io (set `crds.enabled=true` or Certificate/Issuer resources fail "no matches for kind").

### Helm & installing it via Terraform

- **Helm** = the package manager for K8s (apt/brew/npm, for clusters). A **chart** = a pre-built bundle of all the k8s objects an app needs (Deployments, CRDs, RBAC, SA). One install creates them all. **helm_release** = Terraform calling `helm install`.
- **repo + chart decoder** — never invent them. A tutorial's CLI maps 1:1 onto helm_release:
  - `helm repo add jetstack https://charts.jetstack.io` → **repository** = that URL
  - `helm install cert-manager jetstack/cert-manager` → **name** = release name (1st arg), **chart** = the bit AFTER the slash
  - Find them on the project's OWN docs install page (or Artifact Hub → Install tab). Never a third-party repackage.
- **Values** = overrides, nothing more. **Default-first**: install with none; most charts just work. Only set a value when a requirement needs it. The project docs name the few that matter; `helm show values <repo/chart>` is the full reference manual. **Never type a value name you haven't seen there** — inventing keys (IngressShim, wait-for, installCRDS) just gets ignored.
- **Two layers, don't confuse them**: (1) **Helm values** = how the app is INSTALLED. (2) the app's own **CRDs** (cert-manager's ClusterIssuer/Certificate) = how it's CONFIGURED — separate manifests applied AFTER install, NOT values.
- **Static file vs yamlencode**: `values = [file("x.yml")]` for fixed values; `values = [yamlencode({...})]` (or `set`) when a value is a **Terraform reference** (e.g. an IRSA role ARN) — a static .yml can't hold a TF reference. (`values` wants a list of STRINGS; `file()` already returns one → `[file(...)]`, not `[[file(...)]]`.)
- **The helm provider = the bridge** into the cluster: needs host + CA + an `aws eks get-token` exec block, or helm_release has nowhere to deploy. Declaring `required_providers { helm }` is NOT enough — you need a `provider "helm"` block.
- **401 vs 403** (classic EKS confusion):
  - 401 "server has asked the client to provide credentials" = NOT authenticated → your IAM principal isn't mapped in the cluster. In EKS your IAM identity is a nobody until an **access entry** maps it.
  - 403 "forbidden / cannot create X" = authenticated but NOT authorized → the access entry has no admin policy, OR RBAC hasn't propagated yet (grant-and-use in the same apply = a race → just re-apply).
  - Lab: `enable_cluster_creator_admin_permissions = true` (admin to whoever applies). Prod: set it false + explicit `access_entries` (named roles → scoped policies) = least-privilege + auditable.
- **Prod reality**: many teams DON'T use the Terraform helm provider at all — Terraform does infra, **GitOps (ArgoCD/Flux)** installs apps from YAML in git. Avoids exactly these ordering/propagation races.

### IRSA (giving a pod an AWS role)
- SA annotation `eks.amazonaws.com/role-arn: <arn>` → the pod assumes that role via OIDC (`AssumeRoleWithWebIdentity`). The role's trust is scoped to `system:serviceaccount:<ns>:<sa>` + the cluster's OIDC provider.
- `AssumeRoleWithWebIdentity 403 AccessDenied` = the role doesn't exist, or its trust doesn't match the pod's namespace:SA.
- The `iam-role-for-service-accounts` module adds a **random suffix** to the role name (`use_name_prefix = true` default → safe create-before-destroy). So **reference `module.X.arn`**, never a hardcoded name. To pin an exact name instead: `use_name_prefix = false`.

### cert-manager & external-dns (installed in this lab)
- cert-manager Helm value: `crds.enabled: true` (else Certificate/Issuer resources fail "no matches for kind"). The **ACME challenge** (proving domain ownership to Let's Encrypt) lives in a **ClusterIssuer** CRD, not values: HTTP-01 (serve a token via ingress :80) vs **DNS-01** (a TXT record in Route53 — needs the cert-manager IRSA role).
- external-dns values: `provider: aws`, `policy: upsert-only` (create/update, NEVER delete — `sync` can prune and needs a `txtOwnerId` for ownership), `domainFilters`, and the SA annotation with its OWN `external_dns` role (not cert-manager's).

### Security In K8s
- Security chain - Authentication, Authorisation, Admission Control, Audit Logging 

- Authentication - Verifies who is making the request to the the api server. User accounts are stored in external providers via certificates, oidc tokens and such. System components like scheduler and kubelet are authenticated using client certificates which are set up at the boot. The API tries every form of auth before returning a 401.

- RBAC - Defines what a user can do. Default 0 policies only add what oyu need. Role is namspace scoped while Cluster role is cluster wide. Role-binding and cluster binding bind the roles to the users.

- Service Accounts - Service accounts are native identities that pods and resouces use and live inside the cluster (every namespaces gets a default SA) . The token is mounted at the specicic file path and are short lived. 


### Scheduling and Node management 
- Scheduler - Decides which node each unready pod gets assigned to. Two phases are filtering (eliminates unusable nodes) and scoring (ranks remaining nodes). Then the pod is assigned to a node that is suited best (binding)

- Node conditions - Evaluation of a nodes healthiness. Ready , NotReady, Memory,Disk and PID pressure (memory,disk low and processes exceeding cpu reosurces) and NetworkUnavailable. Ideally metrics on Node conditions in prod.

- Taints and toleration - Nodes with taints wont accept pods unless they have tolerations. Three types of taints are NoSchedule(Scheduler avoids tainted nodes), PreferNoSchedule(trys to avoid tainted nodes), NoExecute(avoids tainted nodes and evicts non tolerated pods)

- Node Selector - Match Pods to nodes via nodeSelector key value pair.

- Node affinity - Same as node selector but more expressive as you can specify in more than one labels using operators. Only applied during scheduling not execution so pods already scheduled and the nodes label has changed it wont be evicted.

- Pod anti-affinity - Pods with label matches will not be deployed on the same node. Useful for high AV.

- Topology Spread constraints - More resilient and efficient way of scheduling for high AV and across regions. MaxSkew sets the max amount of extra reps a node can have more than others.

- Priority and Pre-emption - Higher priority pods evict lower priority pods if scheduler finds no space. Risk is cascading which means a knock on effect by priority.

- Pod Disruption budgets - Specifies max unavailable or min available pods when a scheduled disruption occurs.

- DaemonSets - Ensures a copy of a pod runs on every node. Useful for Node monitoring, Log collection and security scanning.

- Jobs/ Cron Jobs - Tasks run and exit or CJs run on a schedule. Concurrency policy = forbid skips the new task until the old one is finished, allow allows tasks to overlap, Replace means old task is killed and new one takes its place.

- Managing Nodes - When a node needs upgrading it follows a process. First it needs to be Cordoned = Marks a node as unscheduled, Drain = gracefully removes existing pods excluding daemon pods and respects PDBs, Uncordon = Marks node as schedulable again.

### Observality

- O11y - The ability to understand whats happening in a system by analysing data it produces e.g. logs(event data), metrics(numeric data over time) and traces(end to end request paths). Proactive and for unkown problems.

- Monitoring - Detects when somethings wrong by setting up alerts. Metrics include cpu usage and memory. Its reactive and for known problems.

- Metrics server - Collects metrics from containers and exposes it to the api.

- Logging architecture - App writes to std out and the container runtime writes it to var/log/containers then the kubelet exposes it to the log collector which saves it to a central store.

- Essential debugging - `kubectl top <pods or nodes>` (Shows live resource usage) `kubectl logs -f <pod name> ( <-c container-name> )` `-p for prevois container instance` (Streams logs from a running container) and `kubectl describe` shows events

### Troubleshooting — lab war stories

**EKS node group fails: `NodeCreationFailure: Unhealthy nodes` (23 Dec 2026)**
- What it means: the EC2 nodes booted but never went **Ready**, so EKS failed the node group. "Unhealthy" = never became Ready, NOT "instance didn't launch".
- Debug method (generalises to any cluster): node unhealthy → did it even go Ready? → why not? → a node CANNOT be Ready without a CNI → is kube-system actually populated? → `kubectl get ds -n kube-system`.
- My cause: kube-system was **EMPTY** — no aws-node/kube-proxy/coredns. The eks module **v21 renamed `cluster_addons` → `addons`** and does NOT bootstrap self-managed addons, so I'd installed none → no CNI → nodes never Ready.
- Fix: add an `addons` block (vpc-cni, kube-proxy, coredns, eks-pod-identity-agent). Put **`before_compute = true`** on vpc-cni so the CNI installs BEFORE the node group — else deadlock: NG waits for Ready nodes → nodes wait for the CNI → CNI waits for the NG.
- Dead ends I ruled out first (and how): NAT egress (private route table had `0.0.0.0/0 → nat-…`), node authz (access entry for the node role existed), serial console (clean through nodeadm — and remember the console does NOT show kubelet/CNI post-boot logs, those live in journald).
- Side lesson: my own IAM principal had no access entry → kubectl 401 ("server asked the client to provide credentials"). In EKS your IAM principal is a nobody until mapped via an **access entry**. Quick fix `aws eks create-access-entry` + `associate-access-policy` (AmazonEKSClusterAdminPolicy); proper fix is in Terraform (`enable_cluster_creator_admin_permissions`).
- Addon names (coredns/kube-proxy/vpc-cni) are **AWS EKS names, not Terraform** — list valid ones with `aws eks describe-addon-versions --kubernetes-version <v>`.

**Drill:** spin a fresh EKS cluster with NO addons block → confirm the node group fails + kube-system empty → add the `addons` block with `before_compute` on vpc-cni → watch it go ACTIVE. Predict the kube-system pod counts first (DaemonSet = one per node, Deployment = fixed replicas).

**Ingress / TLS / DNS / ArgoCD war stories (26 Dec 2026)** — getting an app reachable with auto DNS + TLS behind Traefik, via ArgoCD. The method throughout: work the chain BACKWARDS from the symptom and verify each link against the LIVE object.
- **Chart values are per-VERSION.** The argo-cd chart uses `server.ingress.hostname` (string) + `tls: true` (bool) — NOT `hosts:` (list) + `tls:` (list). Using an old tutorial's shape → chart silently uses its default host (argocd.example.com). Always `helm show values <chart> --version <v>`.
- **ingressClassName must match the actual IngressClass**, which the chart names after the helm RELEASE. My class was `traefik-ingress-controller` (release name), not `traefik`. Mismatch → the controller ignores the ingress entirely → no status/address set → "no logs about it" was the tell.
- **external-dns needs a target = the ingress ADDRESS**, which the controller only writes if told to publish it: `providers.kubernetesIngress.publishedService.enabled: true` (auto-detects its own Service). No address → no record.
- **helm-provider auth:** 401 "server asked for credentials" = IAM principal not mapped (needs an access entry; `enable_cluster_creator_admin_permissions = true` for the applier). 403 right after = authorized but RBAC not propagated yet → re-apply. (Check `can-i` with `--subresource=status`, not `ingresses/status`.)
- **ArgoCD behind a TLS-terminating ingress:** run it insecure via `configs.params."server.insecure": true` — a TOP-LEVEL `configs` key, NOT under `server:`. Setting the raw `--insecure` extraArg makes the server HTTP but leaves the ingress backend pointing at the 443 (https) port → Traefik TLS→plaintext = **502**; wrong nesting = param ignored → stays https → **500**. The chart value wires BOTH the server and the ingress backend; the raw flag does only half.
- **ACME challenge** lives in the ClusterIssuer, not helm values: HTTP-01 (token via ingress :80) vs DNS-01 (TXT in Route53, needs the IRSA role). Start on Let's Encrypt **staging** (test the flow without burning rate limits) → browser shows "not secure" because the staging CA is untrusted (EXPECTED) → switch to prod issuer for a trusted padlock (new ClusterIssuer + point the annotation at it + delete the old secret to force re-issue).
- **24h negative DNS cache:** querying a name BEFORE it exists makes your resolver cache NXDOMAIN for the zone's SOA minimum TTL (Route53 default 86400 = 24h). Record resolves on 8.8.8.8/1.1.1.1 but "not found" on your laptop = your resolver's stale negative entry. Fix: flush / use 8.8.8.8 / wait it out. Lesson: don't dig a name before you create it.
- **Teardown order:** delete LoadBalancer Services (e.g. traefik) BEFORE `terraform destroy` — their cloud LB/ENIs are created in-cluster, not by TF, and orphaned ENIs block VPC deletion. `kubectl delete svc <lb> -n <ns>` blocks until the LB is gone (cloud finalizer). external-dns `upsert-only` leaves orphaned Route53 records to clean up after.

