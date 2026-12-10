-- V130에서 수동으로 적용한 체력 300은 V131의 이전값 가드에 걸린다.
-- 확인된 개발 DB 상태만 V131의 최종값으로 이행한다. 이미 적용한 파일의 체크섬은 유지한다.
DO $bridge$
BEGIN
    IF to_regclass('flyway_schema_history') IS NULL THEN RETURN; END IF;
    IF (SELECT version FROM flyway_schema_history WHERE success AND version IS NOT NULL
        ORDER BY installed_rank DESC LIMIT 1) IS DISTINCT FROM '130.20261204' THEN RETURN; END IF;
    UPDATE parameter_values v SET value=450, updated_at=now()
      FROM game_objects g, parameters p WHERE g.id=v.game_object_id AND p.id=v.parameter_id
      AND g.name='fire_spirit' AND p.name='hp' AND v.value=300;
    IF FOUND THEN UPDATE magics SET updated_at=now() WHERE name='fire_spirit'; END IF;
END $bridge$;
