
#!/usr/bin/env bash
# Generate synthetic HTTP load against the Library API.
# Successful requests plus deliberate 404 errors for Prometheus/Grafana.
#
# Usage:
#   ./last-erzeugen.sh
#   ./last-erzeugen.sh http://localhost:8001
#   ./last-erzeugen.sh http://localhost:8001 200
#
# Stop early with Ctrl+C.

set -euo pipefail

BASE_URL="${1:-http://localhost:8001}"
ITERATIONS="${2:-200}"

echo "Generating Library API load against ${BASE_URL}"
echo "Iterations: ${ITERATIONS}"

for i in $(seq 1 "${ITERATIONS}"); do

  # Successful requests
  curl -s -o /dev/null "${BASE_URL}/api/books"
  curl -s -o /dev/null "${BASE_URL}/api/members"
  curl -s -o /dev/null "${BASE_URL}/health"
  curl -s -o /dev/null "${BASE_URL}/ready"

  # Create a book
  curl -s -o /dev/null -X POST \
    -H "Content-Type: application/json" \
    -d "{\"title\":\"Load Test Book ${i}\",\"author\":\"Monitoring Test\",\"isbn\":\"LOAD-${i}\"}" \
    "${BASE_URL}/api/books"

  # Create a member
  curl -s -o /dev/null -X POST \
    -H "Content-Type: application/json" \
    -d "{\"name\":\"Load Test Member ${i}\",\"email\":\"load${i}@example.com\"}" \
    "${BASE_URL}/api/members"

  # Every 5th iteration: deliberate 404
  if (( i % 5 == 0 )); then
    curl -s -o /dev/null "${BASE_URL}/api/books/999999"
  fi

  # Every 10th iteration: unknown route -> 404
  if (( i % 10 == 0 )); then
    curl -s -o /dev/null "${BASE_URL}/does-not-exist"
  fi

  # Spread requests over time
  sleep 0.1
done

echo "Load generation completed!"
echo "Wait 15-30 seconds for Prometheus to scrape the metrics."
