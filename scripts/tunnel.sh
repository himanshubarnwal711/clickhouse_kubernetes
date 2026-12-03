#!/usr/bin/env bash
# Opens an SSM port-forward from your machine to the internal ClickHouse NLB,
# using a system node as the jump host (no SSH keys, no open ports).
#
# Usage: ./scripts/tunnel.sh [remote_port] [local_port]
#   ./scripts/tunnel.sh          -> localhost:18123 -> NLB:8123 (HTTP, for DBeaver)
#   ./scripts/tunnel.sh 9000     -> localhost:19000 -> NLB:9000 (native protocol)
set -euo pipefail

REGION="${REGION:-ap-south-1}"
NAMESPACE="${NAMESPACE:-clickhouse}"
REMOTE_PORT="${1:-8123}"
LOCAL_PORT="${2:-1${REMOTE_PORT}}"

NLB="$(kubectl -n "$NAMESPACE" get svc clickhouse-nlb -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')"
[[ -n "$NLB" ]] || { echo "The NLB has no address yet. Check: kubectl -n $NAMESPACE get svc clickhouse-nlb" >&2; exit 1; }

NODE="$(kubectl get nodes -l role=system -o jsonpath='{.items[0].spec.providerID}' | awk -F/ '{print $NF}')"

echo "Tunnel: localhost:${LOCAL_PORT} -> ${NLB}:${REMOTE_PORT} via ${NODE}"
echo "Press Ctrl+C to close."

aws ssm start-session --region "$REGION" --target "$NODE" \
  --document-name AWS-StartPortForwardingSessionToRemoteHost \
  --parameters "{\"host\":[\"${NLB}\"],\"portNumber\":[\"${REMOTE_PORT}\"],\"localPortNumber\":[\"${LOCAL_PORT}\"]}"
