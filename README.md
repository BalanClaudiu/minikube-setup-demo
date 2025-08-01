# Kubernetes Minikube Setup and Demo

This repository contains scripts and necessary files to install and configure a local Kubernetes environment using Minikube on Ubuntu 20.04 or 24.04. It deploys a simple demo pod and installs MariaDB and WordPress using Helm charts.

Folder structure:
- setup1proj.sh    # Main setup and deployment script
- cleanup.sh       # Optional cleanup script to remove deployed resources and stop services
- hello-pod.yaml   # Kubernetes manifest for demo pod
- README.md        # This documentation

Prerequisites:
- Ubuntu 20.04 or 24.04
- Internet connection
- sudo privileges

Usage:

1. Clone or download this repository:
   git clone <repo-url>
   cd <repo-folder>

2. Make the scripts executable:
   chmod +x setup1proj.sh cleanup.sh

3. Run the setup script to install and deploy:
   ./setup1proj.sh

4. (Optional) When you want to clean up the environment:
   ./cleanup.sh

This will install Docker, kubectl, Helm, Minikube, start services, deploy a demo pod, and install MariaDB & WordPress via Helm.

Access:
- Open http://localhost in your browser to see the landing page
- The page shows hello-pod status and WordPress service URL inside Minikube

Notes:
- WordPress pod may take a few minutes to become ready
- Check Kubernetes resources manually using:
   sudo -u userkube kubectl get pods
   sudo -u userkube kubectl get svc
   sudo -u userkube minikube ip

Feel free to update manifests and redeploy resources as needed.

