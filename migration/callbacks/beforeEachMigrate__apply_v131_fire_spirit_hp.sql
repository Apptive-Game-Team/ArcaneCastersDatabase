-- V131 적용 전에 불의 정령 체력을 목표값 450으로 맞춘다.
DO $bridge$
BEGIN
    IF to_regclass('flyway_schema_history') IS NULL THEN RETURN; END IF;
    IF (SELECT version FROM flyway_schema_history WHERE success AND version IS NOT NULL
        ORDER BY installed_rank DESC LIMIT 1) IS DISTINCT FROM '130.20261204' THEN RETURN; END IF;
    UPDATE parameter_values v SET value=450, updated_at=now()
      FROM game_objects g, parameters p WHERE g.id=v.game_object_id AND p.id=v.parameter_id
      AND g.name='fire_spirit' AND p.name='hp' AND v.value IS DISTINCT FROM 450;
    IF FOUND THEN UPDATE magics SET updated_at=now() WHERE name='fire_spirit'; END IF;
END $bridge$;
