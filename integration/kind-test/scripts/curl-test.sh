#!/usr/bin/env bash

# Testing service consumption with dnsutils pod

deployment=$1

# Fully qualified, so resolution does not depend on the pod's search list.
FQDN="$SERVICE.$NAMESPACE.svc.clusterset.local."

echo "performing curl to $FQDN"
http_code=$($KUBECTL_BIN exec deployment/$deployment --namespace "$NAMESPACE" -- curl -s -o /dev/null -w "%{http_code}" "http://$FQDN")
exit_code=$?

if [ "$exit_code" -ne 0 ]; then
    echo "ERROR: Unable to curl $FQDN"
    exit $exit_code
fi

if [ "$http_code" -ne "200" ]; then
    echo "ERROR: curl $FQDN failed with $http_code"
    exit 1
fi

exit 0
