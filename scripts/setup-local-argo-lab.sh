!#/bin.sh

# 1. VM + k3s
multipass launch 24.04 --name argo-lab --cpus 2 --memory 4G --disk 20G
multipass exec argo-lab -- bash -c 'curl -sfL https://get.k3s.io | sh -'

# 2. kubeconfig dédié (ne touche pas ~/.kube/config)
IP=$(multipass info argo-lab | awk '/IPv4/{print $2}')
multipass exec argo-lab -- sudo cat /etc/rancher/k3s/k3s.yaml | sed "s/127.0.0.1/$IP/" > ~/.kube/argo-lab.yaml
chmod 600 ~/.kube/argo-lab.yaml
export KUBECONFIG=~/.kube/argo-lab.yaml
kubectl get nodes

# 3. Argo CD (doc getting_started ; --server-side car le CRD ApplicationSet dépasse 262 KB)
kubectl create namespace argocd
kubectl apply -n argocd --server-side --force-conflicts \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
brew install argocd
