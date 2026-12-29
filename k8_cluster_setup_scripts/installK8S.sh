
#!/bin/bash
set -Eeuo pipefail

# Kubernetes version - keep consistent across all cluster nodes
K8S_VERSION="v1.32"

# MODULE 1: Check Root Privileges and Operating System
check_system() {
    if [ "$EUID" -ne 0 ]; then
        echo "ERROR: Please execute this script as root"
        exit 1
    fi

    if [ ! -f /etc/os-release ]; then
        echo "ERROR: Cannot identify operating system"
        exit 1
    fi

    source /etc/os-release

    if [ "$ID" != "ubuntu" ]; then
        echo "ERROR: This script currently supports Ubuntu only"
        echo "Detected OS: $ID"
        exit 1
    fi

    echo "Detected OS: $PRETTY_NAME"
}

# MODULE 2: Install Required Packages
install_dependencies() {
    echo "Updating package lists..."

    apt-get update

    echo "Installing required dependencies..."

    apt-get install -y \
        ca-certificates \
        curl \
        gpg
}

# MODULE 3: Configure Kubernetes Repository
configure_k8s_repository() {
    echo "Configuring Kubernetes $K8S_VERSION repository..."

    mkdir -p -m 755 /etc/apt/keyrings

    # Download and install the correct repository signing key
    curl -fsSL \
        "https://pkgs.k8s.io/core:/stable:/${K8S_VERSION}/deb/Release.key" \
        | gpg --dearmor --yes \
        -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

    chmod 644 /etc/apt/keyrings/kubernetes-apt-keyring.gpg

    # Remove old Kubernetes repository entries
    rm -f /etc/apt/sources.list.d/kubernetes.list

    # Add only the required Kubernetes repository
    cat > /etc/apt/sources.list.d/kubernetes.list <<EOF
deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/${K8S_VERSION}/deb/ /
EOF

    echo "Kubernetes repository configured successfully"
}

# MODULE 4: Install Kubernetes Components
install_k8s_components() {
    echo "Updating package lists..."

    apt-get update

    echo "Installing kubelet, kubeadm and kubectl..."

    apt-get install -y kubelet kubeadm kubectl

    echo "Holding Kubernetes packages..."

    apt-mark hold kubelet kubeadm kubectl

    echo "Kubernetes components installed successfully"
}

# MODULE 5: Enable Kubelet Service
enable_kubelet() {
    echo "Enabling kubelet service..."

    systemctl enable kubelet

    echo "Kubelet service enabled"
}

# MODULE 6: Main
main() {
    echo "===================================="
    echo " Kubernetes Installation Started"
    echo "===================================="

    check_system
    install_dependencies
    configure_k8s_repository
    install_k8s_components
    enable_kubelet

    echo "===================================="
    echo " Kubernetes Installation Completed"
    echo "===================================="

    echo "Installed versions:"
    kubelet --version
    kubeadm version -o short
    kubectl version --client
}

main

