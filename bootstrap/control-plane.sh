#!/bin/bash
yum update -y

swapoff -a
sed -i '/swap/d' /etc/fstab

cat <<EOT | tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOT

modprobe overlay
modprobe br_netfilter

cat <<EOT | tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOT

sysctl --system

yum install -y containerd
mkdir -p /etc/containerd
containerd config default > /etc/containerd/config.toml
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
systemctl restart containerd
systemctl enable containerd

cat <<EOT | tee /etc/yum.repos.d/kubernetes.repo
[kubernetes]
name=Kubernetes
baseurl=https://pkgs.k8s.io/core:/stable:/v1.28/rpm/
enabled=1
gpgcheck=1
gpgkey=https://pkgs.k8s.io/core:/stable:/v1.28/rpm/repodata/repomd.xml.key
EOT

yum install -y kubelet kubeadm
systemctl enable kubelet

# Wait until control plane is ready
sleep 120

# Replace with your control plane private IP
CONTROL_PLANE_IP="<PRIVATE_IP>"

# Fetch join command
JOIN_CMD=$(ssh -o StrictHostKeyChecking=no ec2-user@$CONTROL_PLANE_IP "sudo cat /join.sh")

# Join cluster
sudo $JOIN_CMD
