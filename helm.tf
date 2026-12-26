resource "helm_release" "traefik_ingress" {
  name             = "traefik-ingress-controller"
  repository       = "https://traefik.github.io/charts"
  chart            = "traefik"
  namespace        = "traefik"
  create_namespace = true

  values = [
    file("${path.module}/helm-values/traefik.yml")
  ]



}
resource "helm_release" "cert_manager" {
  name             = "cert-manager"
  repository       = "https://charts.jetstack.io"
  chart            = "cert-manager"
  namespace        = "cert-manager"
  create_namespace = true



  values = [
    file("${path.module}/helm-values/cert-manager.yml")
  ]
}

resource "helm_release" "external_dns" {
  name             = "external-dns"
  repository       = "https://kubernetes-sigs.github.io/external-dns/"
  chart            = "external-dns"
  namespace        = "external-dns"
  create_namespace = true



  values = [
    file("${path.module}/helm-values/external-dns.yml")
  ]
}

resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = "10.20.13"
  timeout          = 600
  namespace        = "argocd"
  create_namespace = true

  values = [
    file("${path.module}/helm-values/argocd.yml")
  ]


}