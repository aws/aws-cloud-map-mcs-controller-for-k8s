#!/usr/bin/env bash

# If the IP Type env var is not set, default it to IPv4
if [[ -z "${ADDRESS_TYPE}" ]]; then
  ADDRESS_TYPE="IPv4"
fi

# Helper function to verify DNS results
checkDNS() {
    # Count non-empty lines; `wc -l` reports 1 for an empty dig result.
    dns_addresses_count=$(echo "$1" | grep -c . || true)

    if [ "$SERVICE_TYPE" = "Headless" ]; then
        if [ "$dns_addresses_count" -ne "$expected_endpoint_count" ]; then
            echo "ERROR: Found $dns_addresses_count endpoints, expected $expected_endpoint_count endpoints"
            exit 1
        fi
    fi

    if [ "$SERVICE_TYPE" = "ClusterSetIP" ]; then
        if [ "$dns_addresses_count" -ne 1 ]; then
            echo "ERROR: Found $dns_addresses_count endpoints, expected 1 endpoint"
            exit 1
        fi
    fi
}

# Testing service consumption with dnsutils pod

echo "verifying dns resolution..."

expected_endpoint_count=$1

# Install dnsutils pod
$KUBECTL_BIN apply -f "$KIND_CONFIGS/dnsutils-pod.yaml"
$KUBECTL_BIN wait --for=condition=ready pod/dnsutils # wait until pod is deployed

# Fully qualified, so resolution does not depend on the pod's search list.
FQDN="$SERVICE.$NAMESPACE.svc.clusterset.local."

# Perform a dig to cluster-local CoreDNS
# TODO: parse dig outputs for more precise verification - check specifics IPs?
if [[ $ADDRESS_TYPE == "IPv4" ]]; then
    echo "performing dig for A records for IPv4..."
    addresses=$($KUBECTL_BIN exec dnsutils -- dig +all +ans "$FQDN" +short)
    exit_code=$?
    echo "$addresses"
elif [[ $ADDRESS_TYPE == "IPv6" ]]; then
    echo "performing dig for AAAA records for IPv6..."
    addresses=$($KUBECTL_BIN exec dnsutils -- dig AAAA +all +ans "$FQDN" +short)
    exit_code=$?
    echo "$addresses"
else
    echo "ADDRESS_TYPE invalid"
    exit 1
fi

if [ "$exit_code" -ne 0 ]; then
    echo "ERROR: Unable to dig service $FQDN"
    exit $exit_code
fi

# verify DNS results
checkDNS "$addresses"

echo "performing dig for SRV records..."
addresses=$($KUBECTL_BIN exec dnsutils -- dig +all +ans "$FQDN" SRV +short)
exit_code=$?
echo "$addresses"

if [ "$exit_code" -ne 0 ]; then
    echo "ERROR: Unable to dig service $FQDN"
    exit $exit_code
fi

# verify DNS results
checkDNS "$addresses"

echo "confirmed dns resolution"
exit 0
