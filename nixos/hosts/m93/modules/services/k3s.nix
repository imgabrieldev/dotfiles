{ ... }:

{
  services.k3s = {
    enable = true;
    role = "server";
    extraFlags = toString [
      # No CIDR overrides on purpose: the cluster runs on k3s's defaults (pods
      # 10.42.0.0/16, services 10.43.0.0/16, DNS 10.43.0.10). CIDRs cannot be
      # changed in place -- changing one means wiping the datastore.

      # So kubectl from other machines on the tailnet trusts the API certificate.
      "--tls-san=m93"
      "--tls-san=100.127.168.81"

      "--write-kubeconfig-mode=0600"

      # servicelb would bind LoadBalancer ports (traefik's 80 and 443) on every
      # host interface, past the firewall.
      "--disable=servicelb"
    ];
  };

  # traefik stays deployed as a ClusterIP: with servicelb gone its LoadBalancer
  # kept the node's address and kube-proxy kept forwarding the LAN's port 80.
  services.k3s.manifests.traefik-config.content = {
    apiVersion = "helm.cattle.io/v1";
    kind = "HelmChartConfig";
    metadata = {
      name = "traefik";
      namespace = "kube-system";
    };
    spec.valuesContent = builtins.toJSON {
      service.spec.type = "ClusterIP";
    };
  };

  # k9s, helm and the like read the cluster from here; kubectl is k3s itself and already knows.
  environment.variables.KUBECONFIG = "/etc/rancher/k3s/k3s.yaml";

  # The Kubernetes API.
  networking.firewall.allowedTCPPorts = [ 6443 ];
}
