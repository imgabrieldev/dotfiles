{ ... }:

{
  environment.shellAliases = {
    k = "kubectl";
    kgp = "kubectl get pods -A";
    kgn = "kubectl get nodes";
    kd = "kubectl describe";
    kl = "kubectl logs";
    kex = "kubectl exec -it";
    kaf = "kubectl apply -f";
    kns = "kubectl config set-context --current --namespace"; # usage: kns kube-system
  };

  programs.bash.completion.enable = true;

  # BOTH lines are required for `k get po<TAB>` to complete: the first loads
  # kubectl's completion, the second teaches bash that `k` is the same thing.
  # Aliases do not inherit completion.
  programs.bash.interactiveShellInit = ''
    source <(kubectl completion bash)
    complete -o default -F __start_kubectl k
  '';
}
