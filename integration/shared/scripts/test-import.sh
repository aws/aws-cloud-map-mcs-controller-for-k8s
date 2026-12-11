#!/usr/bin/env bash

# Test service imports were created during e2e test

set -e

expected_endpoint_count=$1
endpoints=$2
echo "checking service imports..."

import_count=0
poll_count=0
while ((import_count < expected_endpoint_count))
do
  sleep 1
  if ((poll_count++ > 30)) ; then
    echo "timed out polling for import endpoints"
    exit 1
  fi

  # Scope to the service under test; a namespace-wide match also picks up a
  # previous scenario's leftover derived objects.
  imports=$($KUBECTL_BIN get endpointslices -o json --namespace "$NAMESPACE" \
    -l "multicluster.kubernetes.io/service-name=$SERVICE" | \
    jq '.items[] | select(.metadata.ownerReferences[].name | startswith("imported")) | .endpoints[].addresses[0]')
  echo "import endpoint list from kubectl:"
  echo "$imports"

  import_count=$(echo "$imports" | wc -l | xargs)
done

while read -r import; do
  echo "checking import: $import"
  # Whole-address match: unanchored, 10.244.0.1 matches 10.244.0.12.
  if ! echo "$endpoints" | tr ',' '\n' | grep -qxF "$import" ; then
    echo "exported endpoint not found: $import"
    exit 1
  fi
done <<< "$(echo "$imports" | tr -d '"')"

echo "matched all imports to exported endpoints"
exit 0
