#!/bin/bash


transactional-update pkg install nfs-client open-iscsi cryptsetup device-mapper

sudo tee /etc/modules-load.d/k8s-storage.conf <<EOF
nfs
iscsi_tcp
dm_crypt
EOF

reboot

systemctl enable iscsid && systemctl start iscsid
