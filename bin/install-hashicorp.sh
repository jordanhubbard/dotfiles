#!/bin/bash
set -euo pipefail

# Install HashiCorp tools from official repository
# Requires: Ubuntu/Debian system with sudo access

if ! command -v lsb_release >/dev/null 2>&1; then
    echo "Error: lsb_release not found. Please install lsb-release package." >&2
    exit 1
fi

# Pre-requisites
echo "Installing prerequisites..."
sudo apt-get update
sudo apt-get install -y gnupg software-properties-common curl

# Grab the hashicorp common key and add their repo
echo "Adding HashiCorp repository..."
if ! curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo apt-key add - 2>/dev/null; then
    # Try alternative method for newer systems
    curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
    echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
else
    sudo apt-add-repository "deb [arch=amd64] https://apt.releases.hashicorp.com $(lsb_release -cs) main"
fi

# Now install the things
echo "Installing HashiCorp tools..."
sudo apt-get update
sudo apt-get install -y nomad terraform vault consul packer

echo "Installation complete!"
