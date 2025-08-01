#!/bin/bash
set -e

### ── 0. OS CHECK ──
. /etc/os-release
if [[ "$VERSION_ID" != "20.04" && "$VERSION_ID" != "24.04" ]]; then
  echo " Unsupported OS: $PRETTY_NAME"
  echo "   This script requires Ubuntu 20.04 or 24.04."
  exit 1
fi

### ── 0b. Create userkube and add to docker group ──
if ! id -u userkube > /dev/null 2>&1; then
  echo ">>> Creating user 'userkube'..."
  sudo adduser --disabled-password --gecos "" userkube
fi

echo ">>> Adding 'userkube' to docker group..."
sudo usermod -aG docker userkube

### ── 1. Install prerequisites ──
echo ">>> Installing base apt packages..."
sudo apt-get update
sudo apt-get install -y \
  apache2 \
  curl apt-transport-https \
  gnupg2 ca-certificates lsb-release software-properties-common jq \
  xdg-utils  # for xdg-open

### ── 1b. Install Docker-CE ──
echo ">>> Installing Docker-CE..."

# Remove any conflicting containerd package
sudo apt-get remove --purge -y containerd

# Install Docker’s prerequisites
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg lsb-release

# Add Docker’s GPG key and repo
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
  | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg

echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
  | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Install Docker CE
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io

### ── 2. Install kubectl ──
echo ">>> Installing kubectl..."

K8S_VER=$(curl -sSL https://dl.k8s.io/release/stable.txt | tr -d '\r\n')
if [ -z "$K8S_VER" ]; then
  echo " Could not determine latest kubectl version"
  exit 1
fi

KUBECTL_URL="https://dl.k8s.io/release/${K8S_VER}/bin/linux/amd64/kubectl"
echo ">>> Downloading kubectl from $KUBECTL_URL"
curl -sSL -o kubectl "$KUBECTL_URL"
chmod +x kubectl
sudo mv kubectl /usr/local/bin/kubectl

### ── 3. Install Helm ──
echo ">>> Installing Helm..."
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

### ── 4. Install Minikube ──
echo ">>> Installing Minikube..."
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
chmod +x minikube-linux-amd64
sudo mv minikube-linux-amd64 /usr/local/bin/minikube

### ── 5. Start services ──
echo ">>> Starting Docker & Apache..."
sudo systemctl enable --now docker
sudo systemctl enable --now apache2

echo ">>> Setting Minikube driver to Docker in config..."
sudo -u userkube minikube config set driver docker

### Start Minikube
echo ">>> Starting Minikube as userkube..."
sudo -u userkube minikube start --cpus=2 --memory=4096

echo ">>> Waiting for Kubernetes to be ready as userkube..."
until sudo -u userkube kubectl get nodes >/dev/null 2>&1; do
  echo " ... waiting for Kubernetes API server"
  sleep 5
done

### <-- FIXED: Wait for default service account as userkube
until sudo -u userkube kubectl get serviceaccount default >/dev/null 2>&1; do
  echo " ... waiting for default service account to be created"
  sleep 3
done

### ── 7. Prepare and Deploy Hello Pod as userkube ──
echo ">>> Preparing hello-pod.yaml for userkube..."
sudo cp hello-pod.yaml /home/userkube/
sudo chown userkube:userkube /home/userkube/hello-pod.yaml

echo ">>> Deploying hello-pod as userkube..."
sudo -u userkube kubectl apply -f /home/userkube/hello-pod.yaml

### ── 8. Install MariaDB & WordPress via Helm as userkube ──
echo ">>> Adding Bitnami repo as userkube..."
sudo -u userkube helm repo add bitnami https://charts.bitnami.com/bitnami
sudo -u userkube helm repo update

echo ">>> Installing MariaDB as userkube..."
sudo -u userkube helm install my-mariadb bitnami/mariadb

echo ">>> Installing WordPress as userkube..."
sudo -u userkube helm install my-wordpress bitnami/wordpress

echo ">>> Waiting for WordPress to be ready as userkube..."
sudo -u userkube kubectl wait --for=condition=ready pod \
  -l app.kubernetes.io/name=wordpress --timeout=180s

### ── 9. Serve a landing page (as sudo, since it writes to /var/www) ──

# Run kubectl/minikube as userkube and capture output
HELLO_POD_OUTPUT=$(sudo -u userkube kubectl get pods hello-pod)
MINIKUBE_IP=$(sudo -u userkube minikube ip)
WORDPRESS_PORT=$(sudo -u userkube kubectl get svc my-wordpress -o=jsonpath='{.spec.ports[0].nodePort}')

# Create HTML with actual values
cat <<EOF | sudo tee /var/www/html/index.html
<html>
  <body>
    <h1>Setup Complete!</h1>
    <p>Your Hello-pod is:</p>
    <pre>$HELLO_POD_OUTPUT</pre>
    <p>Access WordPress via:</p>
    <a href="http://$MINIKUBE_IP:$WORDPRESS_PORT">
      http://$MINIKUBE_IP:$WORDPRESS_PORT
    </a>
  </body>
</html>
EOF

### ── 10. Open Browser (Linux xdg-open) ──
echo ">>> Launching browser..."
xdg-open "http://localhost" || echo "Could not launch browser."

echo "All done!"

### <-- FIXED: prevent terminal from auto-closing
read -p ">>> Script complete. Press Enter to exit..."

