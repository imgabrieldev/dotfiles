{ pkgs, ... }:

# Headlamp, the cluster's web UI, published only to the tailnet.
let
  # A fixed address inside the service range, so tailscale serve always finds it.
  # Must stay inside --service-cidr (k3s default, 10.43.0.0/16); `tailscale
  # serve` proxies to this address, so changing it means re-running the serve
  # command too.
  clusterIP = "10.43.0.80";
in
{
  services.k3s.manifests.headlamp.content = [
    {
      apiVersion = "helm.cattle.io/v1";
      kind = "HelmChart";
      metadata = {
        name = "headlamp";
        namespace = "kube-system";
      };
      spec = {
        repo = "https://kubernetes-sigs.github.io/headlamp/";
        chart = "headlamp";
        version = "0.46.0";
        targetNamespace = "headlamp";
        createNamespace = true;
        valuesContent = builtins.toJSON {
          service = {
            type = "ClusterIP";
            inherit clusterIP;
          };
          # The pod itself needs no rights: each person signs in with their own token.
          clusterRoleBinding.create = false;
        };
      };
    }

    # The account to sign in with: cluster-admin, and a token that doesn't expire.
    # Read it with: kubectl -n headlamp get secret headlamp-admin -o jsonpath='{.data.token}' | base64 -d
    {
      apiVersion = "v1";
      kind = "Namespace";
      metadata.name = "headlamp";
    }
    {
      apiVersion = "v1";
      kind = "ServiceAccount";
      metadata = {
        name = "headlamp-admin";
        namespace = "headlamp";
      };
    }
    {
      apiVersion = "rbac.authorization.k8s.io/v1";
      kind = "ClusterRoleBinding";
      metadata.name = "headlamp-admin";
      roleRef = {
        apiGroup = "rbac.authorization.k8s.io";
        kind = "ClusterRole";
        name = "cluster-admin";
      };
      subjects = [
        {
          kind = "ServiceAccount";
          name = "headlamp-admin";
          namespace = "headlamp";
        }
      ];
    }
    {
      apiVersion = "v1";
      kind = "Secret";
      type = "kubernetes.io/service-account-token";
      metadata = {
        name = "headlamp-admin";
        namespace = "headlamp";
        annotations."kubernetes.io/service-account.name" = "headlamp-admin";
      };
    }
  ];

  # Served on the tailnet only, over HTTPS with the tailnet's own certificate.
  # No plain HTTP: tailscale serve 1.104 can't redirect it, so it isn't served at all.
  systemd.services.headlamp-tailscale-serve = {
    description = "Publish Headlamp on the tailnet";
    wantedBy = [ "multi-user.target" ];
    after = [ "tailscaled.service" ];
    wants = [ "tailscaled.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.tailscale}/bin/tailscale serve --bg --https=443 http://${clusterIP}:80";
      ExecStop = "${pkgs.tailscale}/bin/tailscale serve --https=443 off";
      # tailscaled may not be signed in yet right after boot.
      Restart = "on-failure";
      RestartSec = 10;
    };
  };
}
