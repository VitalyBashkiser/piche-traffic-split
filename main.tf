terraform {
  required_version = ">= 1.5.0"
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.25.0"
    }
  }
}

provider "kubernetes" {
  config_path    = var.kubeconfig_path
  config_context = var.kube_context
}

locals {
  red_html = <<-HTML
  <!doctype html>
  <html>
    <head>
      <meta charset="utf-8" />
      <title>RED NGINX</title>
      <style>
        html, body { height: 100%; margin: 0; }
        body {
          display: flex;
          align-items: center;
          justify-content: center;
          background: #e53935;
          color: white;
          font-family: Arial, sans-serif;
          font-size: 48px;
          font-weight: 700;
        }
      </style>
    </head>
    <body>RED NGINX</body>
  </html>
  HTML

  blue_html = <<-HTML
  <!doctype html>
  <html>
    <head>
      <meta charset="utf-8" />
      <title>BLUE NGINX</title>
      <style>
        html, body { height: 100%; margin: 0; }
        body {
          display: flex;
          align-items: center;
          justify-content: center;
          background: #1e88e5;
          color: white;
          font-family: Arial, sans-serif;
          font-size: 48px;
          font-weight: 700;
        }
      </style>
    </head>
    <body>BLUE NGINX</body>
  </html>
  HTML
}

resource "kubernetes_namespace_v1" "ns" {
  metadata {
    name = var.namespace
  }
}

resource "kubernetes_config_map_v1" "red_html" {
  metadata {
    name      = "red-nginx-html"
    namespace = kubernetes_namespace_v1.ns.metadata[0].name
  }

  data = {
    "index.html" = local.red_html
  }
}

resource "kubernetes_config_map_v1" "blue_html" {
  metadata {
    name      = "blue-nginx-html"
    namespace = kubernetes_namespace_v1.ns.metadata[0].name
  }

  data = {
    "index.html" = local.blue_html
  }
}

resource "kubernetes_deployment_v1" "red" {
  metadata {
    name      = "red-nginx"
    namespace = kubernetes_namespace_v1.ns.metadata[0].name
    labels = {
      app = "red-nginx"
    }
  }

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "red-nginx"
      }
    }

    template {
      metadata {
        labels = {
          app = "red-nginx"
        }
      }

      spec {
        container {
          name  = "nginx"
          image = "nginx:stable"

          port {
            container_port = 80
          }

          volume_mount {
            name       = "html"
            mount_path = "/usr/share/nginx/html/index.html"
            sub_path   = "index.html"
            read_only  = true
          }
        }

        volume {
          name = "html"
          config_map {
            name = kubernetes_config_map_v1.red_html.metadata[0].name
          }
        }
      }
    }
  }
}

resource "kubernetes_deployment_v1" "blue" {
  metadata {
    name      = "blue-nginx"
    namespace = kubernetes_namespace_v1.ns.metadata[0].name
    labels = {
      app = "blue-nginx"
    }
  }

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "blue-nginx"
      }
    }

    template {
      metadata {
        labels = {
          app = "blue-nginx"
        }
      }

      spec {
        container {
          name  = "nginx"
          image = "nginx:stable"

          port {
            container_port = 80
          }

          volume_mount {
            name       = "html"
            mount_path = "/usr/share/nginx/html/index.html"
            sub_path   = "index.html"
            read_only  = true
          }
        }

        volume {
          name = "html"
          config_map {
            name = kubernetes_config_map_v1.blue_html.metadata[0].name
          }
        }
      }
    }
  }
}

resource "kubernetes_service_v1" "red_svc" {
  metadata {
    name      = "red-nginx-svc"
    namespace = kubernetes_namespace_v1.ns.metadata[0].name
  }

  spec {
    selector = {
      app = "red-nginx"
    }

    port {
      port        = 80
      target_port = 80
    }

    type = "ClusterIP"
  }
}

resource "kubernetes_service_v1" "blue_svc" {
  metadata {
    name      = "blue-nginx-svc"
    namespace = kubernetes_namespace_v1.ns.metadata[0].name
  }

  spec {
    selector = {
      app = "blue-nginx"
    }

    port {
      port        = 80
      target_port = 80
    }

    type = "ClusterIP"
  }
}

resource "kubernetes_ingress_v1" "nginx_primary" {
  metadata {
    name      = "nginx-split"
    namespace = kubernetes_namespace_v1.ns.metadata[0].name
    annotations = {
      "nginx.ingress.kubernetes.io/load-balance" = "round_robin"
    }
  }

  spec {
    ingress_class_name = "nginx"

    rule {
      host = var.ingress_host
      http {
        path {
          path      = "/"
          path_type = "Prefix"

          backend {
            service {
              name = kubernetes_service_v1.red_svc.metadata[0].name
              port {
                number = 80
              }
            }
          }
        }
      }
    }
  }
}

resource "kubernetes_ingress_v1" "nginx_canary" {
  metadata {
    name      = "nginx-split-canary"
    namespace = kubernetes_namespace_v1.ns.metadata[0].name
    annotations = {
      "nginx.ingress.kubernetes.io/load-balance"   = "round_robin"
      "nginx.ingress.kubernetes.io/canary"         = "true"
      "nginx.ingress.kubernetes.io/canary-weight"  = "50"
    }
  }

  spec {
    ingress_class_name = "nginx"

    rule {
      host = var.ingress_host
      http {
        path {
          path      = "/"
          path_type = "Prefix"

          backend {
            service {
              name = kubernetes_service_v1.blue_svc.metadata[0].name
              port {
                number = 80
              }
            }
          }
        }
      }
    }
  }
}
