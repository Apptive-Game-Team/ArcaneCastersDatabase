-- no-tags: 기존 전투 파라미터의 수동 변경만 반영한다.
DO $balance$
DECLARE
    r record;
    existing parameter_values%ROWTYPE;
BEGIN
    FOR r IN SELECT * FROM (VALUES
        ('ember_spirit_swarm', 'mana_cost', 15::float8, 10::float8),
        ('fire_tadpole', 'damage', 30::float8, 50::float8),
        ('fire_tadpole', 'hp', 30::float8, 150::float8),
        ('lightning_tadpole', 'damage', 30::float8, 50::float8),
        ('lightning_tadpole', 'hp', 30::float8, 150::float8),
        ('seed_nest', 'mana_cost', 15::float8, 10::float8)
    ) AS changes(obj, param, previous_value, target_value) LOOP
        SELECT pv.* INTO STRICT existing FROM parameter_values pv
        JOIN game_objects g ON g.id = pv.game_object_id
        JOIN parameters p ON p.id = pv.parameter_id
        WHERE g.name = r.obj AND p.name = r.param FOR UPDATE OF pv;
        IF existing.value IS NOT DISTINCT FROM r.target_value THEN CONTINUE; END IF;
        IF existing.value IS DISTINCT FROM r.previous_value THEN
            RAISE EXCEPTION 'Unexpected %.%: %', r.obj, r.param, existing.value;
        END IF;
        UPDATE parameter_values SET value = r.target_value, updated_at = now()
        WHERE id = existing.id;
        UPDATE magics SET updated_at = now()
        WHERE name = r.obj OR name IN (
            SELECT magic_name FROM magic_game_object_aliases WHERE game_object_name = r.obj
        );
    END LOOP;
END $balance$;

SELECT balance_lab_capture_version('143.20261221');
