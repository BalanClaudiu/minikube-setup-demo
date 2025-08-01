#!/bin/bash
set -e

echo ">>> Stopping Minikube if running..."
minikube stop || true
minikube delete || true

echo ">>> Removing Minikube binary..."
sudo rm -f /usr/local/bin/minikube

echo ">>> Removing kubectl binary..."
sudo rm -f /usr/local/bin/kubectl

echo ">>> Removing Helm binary..."
sudo rm -f /usr/local/bin/helm

echo ">>> Removing Kubernetes config and cache..."
rm -rf ~/.kube ~/.minikube ~/.helm

echo ">>> Stopping Docker service..."
sudo systemctl stop docker || true

echo ">>> Uninstalling Docker packages..."
sudo apt-get purge -y docker-ce docker-ce-cli containerd.io

echo ">>> Removing Docker related files..."
sudo rm -rf /var/lib/docker /var/lib/containerd /etc/docker /etc/systemd/system/docker.service.d

echo ">>> Removing Apache..."
sudo systemctl stop apache2 || true
sudo apt-get purge -y apache2
sudo rm -rf /var/www/html/*

echo ">>> Cleaning apt cache..."
sudo apt-get autoremove -y
sudo apt-get clean

echo "Cleanup done."

