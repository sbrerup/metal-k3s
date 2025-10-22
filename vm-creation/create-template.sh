#!/bin/bash

storage="local-zfs"
cores="2"
cpu="host"
memory="2048"

scsihw="virtio-scsi-single"
net0="virtio,bridge=vmbr1,firewall=1"

iso_path="https://download.opensuse.org/tumbleweed/appliances/openSUSE-MicroOS.x86_64-ContainerHost-OpenStack-Cloud.qcow2"

usage() {
    echo ""
    echo "$0 -i <vm_id> -n <vm_name>"
    echo ""
    echo "Required Arguments:"
    echo "  -i  New VM ID (e.g., 100)"
    echo "  -n  New VM Name (e.g., k3s-server-1)"
    echo ""
    echo "Optional Arguments:"
    echo "  -s  Storage type (default: ${storage})"
    echo "  -c  Number of CPU cores (default: ${cores})"
    echo "  -t  CPU Type (default: ${cpu})"
    echo "  -m  Memory in MiB (default: ${memory})"
    echo "  -h  Display this help message"
    echo ""
    exit 1
}

while getopts ":i:n:s:c:t:m:h" opt; do
    case $opt in
	i) vm_id="$OPTARG" ;;
	n) vm_name="$OPTARG" ;;
	s) storage="$OPTARG" ;;
	c) cores="$OPTARG" ;;
	t) cpu="$OPTARG" ;;
	m) memory="$OPTARG" ;;
	h) usage ;;
	\?) echo "Invalid option: -$OPTARG" >&2; usage ;;
	:) echo "Option -$OPTARG requires an argument." >&2; usage ;;
    esac
done

if [ -z "$vm_id" ] || [ -z "$vm_name" ]; then
    echo "Error: Missing one or more required arguments"
    usage
fi

if ! [ -f /tmp/openSUSE-MicroOS.x86_64-ContainerHost-OpenStack-Cloud.qcow2 ]; then
    echo "openSUSE-MicroOS.x86_64 cloudinit image does not exist."
    mkdir -p /tmp/
    wget $iso_path -O /tmp/openSUSE-MicroOS.x86_64-ContainerHost-OpenStack-Cloud.qcow2
fi

qm create "$vm_id" \
    --name "$vm_name" \
    --cores "$cores" \
    --cpu "$cpu" \
    --memory "$memory" \
    --scsihw "$scsihw" \
    --net0 "$net0" \
    --ide2 "$storage:cloudinit"

qm disk import $vm_id /tmp/openSUSE-MicroOS.x86_64-ContainerHost-OpenStack-Cloud.qcow2 $storage

qm set $vm_id --scsi0 $storage:vm-$vm_id-disk-0,discard=on,iothread=on
qm set $vm_id --boot order=scsi0

qm template $vm_id 
