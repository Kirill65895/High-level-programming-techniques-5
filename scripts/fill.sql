PRAGMA foreign_keys = ON;

INSERT OR IGNORE INTO users (username, salt, password_hash) VALUES
    ('alice', 's4lt_alice', 'e723c99012295153f1d2fc5f95e22a674900f0ce4c9f288253e4bcbcb7fe9c9a'),
    ('bob',   'b0b_s4lt',   '7ec1d3b142fdc59c5821a0215bf24d75242e8f5b7820776802d9c3ff0566eca9');

INSERT OR IGNORE INTO resources (path, max_volume) VALUES
    ('A', 100),
    ('A.B', 50),
    ('A.B.C', 20),
    ('A.D', 80),
    ('X', 10),
    ('X.Y', 5);

INSERT OR IGNORE INTO permissions (user_id, resource_id, action)
SELECT u.id, r.id, p.action
FROM (
    SELECT 'alice' AS username, 'A'     AS path, 'read'    AS action UNION ALL
    SELECT 'alice' AS username, 'A'     AS path, 'write'   AS action UNION ALL
    SELECT 'alice' AS username, 'A.B.C' AS path, 'execute' AS action UNION ALL
    SELECT 'alice' AS username, 'X'     AS path, 'read'    AS action UNION ALL
    SELECT 'bob'   AS username, 'A.D'   AS path, 'read'    AS action UNION ALL
    SELECT 'bob'   AS username, 'X.Y'   AS path, 'read'    AS action UNION ALL
    SELECT 'bob'   AS username, 'X.Y'   AS path, 'write'   AS action UNION ALL
    SELECT 'bob'   AS username, 'X.Y'   AS path, 'execute' AS action
) AS p
JOIN users u ON u.username = p.username
JOIN resources r ON r.path = p.path;
