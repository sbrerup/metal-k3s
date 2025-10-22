#!/bin/bash

curl -sfL https://get.k3s.io | K3S_TOKEN=5af51b57e28b40138aaa7450f9eb4938 sh -s - server --cluster-init --disable=traefik --tls-san=10.13.37.10


