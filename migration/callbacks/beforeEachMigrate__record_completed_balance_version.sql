-- 이미 보관한 버전은 수동 편집이 있더라도 덮어쓰지 않는다.
DO $capture$
DECLARE v text;
BEGIN
    IF to_regprocedure('balance_lab_capture_version(text)') IS NULL THEN RETURN; END IF;
    SELECT version INTO v FROM flyway_schema_history WHERE success AND version IS NOT NULL ORDER BY installed_rank DESC LIMIT 1;
    IF v IS NOT NULL THEN PERFORM balance_lab_capture_version(v); END IF;
END $capture$;
