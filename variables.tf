variable "kubeconfig_path" {
  type        = string
  description = "Path to kubeconfig"
  default     = "~/.kube/config"
}

variable "kube_context" {
  type        = string
  description = "Kubeconfig context to use; if null the current context from the kubeconfig will be used"
  default     = null
}

variable "namespace" {
  type        = string
  description = "Namespace to deploy resources into"
  default     = "test-nginx"
}

variable "ingress_host" {
  type        = string
  description = "Host for Ingress rule. Use something like test.local or nginx.127.0.0.1.nip.io"
  default     = "test.local"
}
