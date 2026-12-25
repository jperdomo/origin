#!/bin/bash
set -e

# Docker Group + User
sudo groupadd -f docker
sudo usermod -aG docker "$USER"

# Test with the new group active (log out and back in to use it everywhere)
sg docker -c "docker run hello-world"
