-- psql -v version=133.20261207 -v previous=130.20261204 -f scripts/manual/balance_label_report.sql
WITH counts AS (
    SELECT s.id,s.definition->>'title' AS title,s.goal,s.revision,s.labeled_at,v.version,
           count(r.seed) AS games,count(*) FILTER (WHERE r.result->>'winner'=s.goal) AS hits
    FROM balance_lab_scenarios s
    CROSS JOIN (SELECT DISTINCT unnest(ARRAY[:'version',:'previous']) AS version) v
    LEFT JOIN balance_lab_results r ON r.scenario_id=s.id AND r.version=v.version AND r.engine='977a13b-wasm-2'
    WHERE s.goal IN ('left','right','draw')
    GROUP BY s.id,v.version
)
SELECT n.id,n.title,n.goal,n.revision,n.labeled_at,p.hits AS previous_hits,n.hits,n.games,
       CASE WHEN n.games<>10 THEN '미검증' WHEN n.hits=10 THEN '일치' ELSE '불일치' END AS status,
       CASE WHEN p.games=10 AND n.games=10 THEN n.hits-p.hits END AS change
FROM counts n JOIN counts p ON n.id=p.id AND p.version=:'previous' WHERE n.version=:'version'
ORDER BY (n.games=10 AND n.hits=10),n.id;
