
#!/bin/bash

set -e

# MODULE 1: Install Containerd on Ubuntu
install_ubuntu() {

    echo "Checking existing containerd installation..."

    apt-get update

    echo "Installing containerd..."

    apt-get install -y containerd

    echo "Containerd installed successfully"

    configure_contd
}

# MODULE 2: Install Containerd on Amazon Linux / CentOS
install_centos() {

    echo "Installing containerd dependencies..."

    yum install -y yum-utils

    yum-config-manager --add-repo \
    https://download.docker.com/linux/centos/docker-ce.repo

    yum install -y containerd.io

    echo "Containerd installed successfully"

    configure_contd
}

# MODULE 3: Configure Kernel Modules and Network Settings
configure_contd() {

    echo "Configuring kernel modules..."

    cat <<EOF > /etc/modules-load.d/containerd.conf
overlay
br_netfilter
EOF

    modprobe overlay
    modprobe br_netfilter

    echo "Configuring network settings..."

    cat <<EOF > /etc/sysctl.d/99-kubernetes-cri.conf
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward = 1
EOF

    sysctl --system

    echo "Generating containerd configuration..."

    mkdir -p /etc/containerd

    containerd config default > /etc/containerd/config.toml

    sed -i 's/SystemdCgroup = false/SystemdCgroup = true/g' \
    /etc/containerd/config.toml

    echo "Enabling containerd service..."

    systemctl enable containerd
    systemctl restart containerd

    echo "Containerd configuration completed"
}

# MODULE 4: Main
main() {

    if [ "$EUID" -ne 0 ]; then
        echo "Please execute this script as root"
        exit 1
    fi

    if [ ! -f /etc/os-release ]; then
        echo "Cannot identify operating system"
        exit 1
    fi

    source /etc/os-release

    echo "Detected OS: $ID"

    case "$ID" in

        ubuntu)
            install_ubuntu
            ;;

        amzn|centos|rhel)
            install_centos
            ;;

        *)
            echo "Unsupported operating system: $ID"
            exit 1
            ;;
    esac

    echo "===================================="
    echo "Containerd installation completed"
    echo "===================================="

    systemctl status containerd --no-pager

}

# EXECUTION
main

