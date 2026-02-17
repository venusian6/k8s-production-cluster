#!/bin/bash
set -e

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

systemctl enable containerd
systemctl start containerd

until systemctl is-active --quiet containerd; do sleep 5; done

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
systemctl start kubelet

sleep 60

kubeadm join ${control_plane_ip}:6443 \
  --token ${join_token} \
  --discovery-token-ca-cert-hash sha256:${ca_hash} \
  --cri-socket unix:///run/containerd/containerd.sock
