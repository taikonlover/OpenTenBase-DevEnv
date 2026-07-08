#!/bin/bash
# ==============================================================================
# OpenTenBase End-to-End Build, Deploy, Align & Verify Orchestrator Script
# ==============================================================================
set -e

# Working directory must be the project root
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR"

echo "=== [1/7] Cleaning up existing containers and resources ==="
./otb-dev.sh down || true
docker compose -f docker-compose.build.yml down 2>/dev/null || true
rm -f docker-compose.build.yml

echo "=== [2/7] Rebuilding clean CentOS base and database images ==="
./otb-dev.sh build

echo "=== [3/7] Starting the OpenTenBase Cluster ==="
./otb-dev.sh up

echo "=== [4/7] Waiting for cluster initialization script to complete successfully ==="
until docker logs otb-cn 2>&1 | grep -q "Cluster initialized successfully"; do
    echo "Waiting for 'Cluster initialized successfully' in CN container logs..."
    sleep 3
done
echo "Cluster initialized successfully."

echo "=== [5/7] Executing Catalog Alignment (ALTER NODE) ==="
echo "1. Aligning Coordinator and Datanode mappings on CN..."
docker exec otb-cn su - opentenbase -c "psql -p 11000 -d postgres -c \"
    ALTER NODE cn0001 WITH (HOST='172.38.0.3', PORT=11000, FORWARD=11002);
    ALTER NODE dn0001 WITH (HOST='172.38.0.4', PORT=11000);
    ALTER NODE dn0002 WITH (HOST='172.38.0.5', PORT=11000);
    SELECT pgxc_pool_reload();
\""

echo "2. Aligning Coordinator and local DataNode mapping on DN01..."
docker exec otb-cn su - opentenbase -c "psql -h otb-dn01 -p 11000 -d postgres -c \"
    ALTER NODE cn0001 WITH (HOST='172.38.0.3', PORT=11000, FORWARD=11002);
    ALTER NODE dn0001 WITH (HOST='172.38.0.4', PORT=11000);
    SELECT pgxc_pool_reload();
\""

echo "3. Aligning Coordinator and local DataNode mapping on DN02..."
docker exec otb-cn su - opentenbase -c "psql -h otb-dn02 -p 11000 -d postgres -c \"
    ALTER NODE cn0001 WITH (HOST='172.38.0.3', PORT=11000, FORWARD=11002);
    ALTER NODE dn0002 WITH (HOST='172.38.0.5', PORT=11000);
    SELECT pgxc_pool_reload();
\""

echo "=== [6/7] Rolling Restart of Database Nodes to Apply Catalog ==="
echo "Restarting DN01 datanode process..."
docker exec otb-dn01 su - opentenbase -c 'pg_ctl -Z datanode -D /data/opentenbase/run/instance/test_cluster01/dn0001/data restart -m fast'

echo "Restarting DN02 datanode process..."
docker exec otb-dn02 su - opentenbase -c 'pg_ctl -Z datanode -D /data/opentenbase/run/instance/test_cluster01/dn0002/data restart -m fast'

echo "Restarting CN coordinator process..."
docker exec otb-cn su - opentenbase -c 'pg_ctl -Z coordinator -D run/instance/test_cluster01/cn0001/data restart -m fast'

echo "Waiting 5 seconds for database nodes to restart..."
sleep 5

echo "=== [7/7] Running E2E Distributed Query Verification ==="
docker exec -i otb-cn su - opentenbase -c "psql -p 11000 -d postgres" <<EOF
SELECT pgxc_pool_reload();

CREATE TABLE test_verify (id INT, val TEXT) DISTRIBUTE BY SHARD (id);
INSERT INTO test_verify VALUES (1, 'Hello'), (2, 'Distributed'), (3, 'OpenTenBase'), (4, 'World');

SELECT * FROM test_verify ORDER BY id;
SELECT count(*) FROM test_verify;

DROP TABLE test_verify;
EOF

echo "=============================================================================="
echo "SUCCESS: OpenTenBase distributed deployment and E2E verification complete!"
echo "=============================================================================="
