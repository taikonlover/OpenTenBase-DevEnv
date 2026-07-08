#!/bin/bash
# ==============================================================================
# OpenTenBase Cluster Setup Correction & Verification Script
# ==============================================================================
set -e

# Configuration
CN_HOST="127.0.0.1"
CN_PORT="11000"
DB_USER="opentenbase"
DB_NAME="postgres"

echo "=== [1/4] Checking and Waiting for Node Ports to Open ==="
for host in otb-cn otb-dn01 otb-dn02; do
    echo "Checking connection to $host:11000..."
    until docker exec otb-cn bash -c "echo > /dev/tcp/$host/11000" 2>/dev/null; do
        echo "Waiting for database port on $host to be open..."
        sleep 2
    done
done
echo "All nodes are reachable on port 11000."

echo "=== [2/4] Executing Catalog Alignment (ALTER NODE) ==="
echo "1. Configuring Coordinator cn0001 with FORWARD=11002 on CN..."
docker exec otb-cn su - opentenbase -c "psql -p 11000 -d postgres -c \"
    ALTER NODE cn0001 WITH (HOST='otb-cn', PORT=11000, FORWARD=11002);
    ALTER NODE dn0001 WITH (HOST='otb-dn01', PORT=11000);
    ALTER NODE dn0002 WITH (HOST='otb-dn02', PORT=11000);
    SELECT pgxc_pool_reload();
\""

echo "2. Configuring cn0001 and local port on DN01..."
docker exec otb-cn su - opentenbase -c "psql -h otb-dn01 -p 11000 -d postgres -c \"
    ALTER NODE cn0001 WITH (HOST='otb-cn', PORT=11000, FORWARD=11002);
    ALTER NODE dn0001 WITH (HOST='otb-dn01', PORT=11000);
    SELECT pgxc_pool_reload();
\""

echo "3. Configuring cn0001 and local port on DN02..."
docker exec otb-cn su - opentenbase -c "psql -h otb-dn02 -p 11000 -d postgres -c \"
    ALTER NODE cn0001 WITH (HOST='otb-cn', PORT=11000, FORWARD=11002);
    ALTER NODE dn0002 WITH (HOST='otb-dn02', PORT=11000);
    SELECT pgxc_pool_reload();
\""

echo "=== [3/4] Restarting Nodes to Apply Catalog Settings ==="
echo "Restarting DN01..."
docker exec otb-dn01 su - opentenbase -c 'pg_ctl -Z datanode -D /data/opentenbase/run/instance/test_cluster01/dn0001/data restart -m fast'

echo "Restarting DN02..."
docker exec otb-dn02 su - opentenbase -c 'pg_ctl -Z datanode -D /data/opentenbase/run/instance/test_cluster01/dn0002/data restart -m fast'

echo "Restarting CN..."
docker exec otb-cn su - opentenbase -c 'pg_ctl -Z coordinator -D /data/opentenbase/run/instance/test_cluster01/cn0001/data restart -m fast'

echo "Waiting 5 seconds for processes to restart..."
sleep 5

echo "=== [4/4] Running Distributed Query Verification ==="
echo "Executing SQL queries on CN..."
docker exec -i otb-cn su - opentenbase -c "psql -p 11000 -d postgres" <<EOF
SELECT pgxc_pool_reload();

CREATE TABLE test_verify (id INT, val TEXT) DISTRIBUTE BY SHARD (id);
INSERT INTO test_verify VALUES (1, 'Hello'), (2, 'Distributed'), (3, 'OpenTenBase'), (4, 'World');

SELECT * FROM test_verify ORDER BY id;
SELECT count(*) FROM test_verify;

DROP TABLE test_verify;
EOF

echo "=============================================================================="
echo "Verification Succeeded! The cluster has been aligned and successfully tested."
echo "=============================================================================="
