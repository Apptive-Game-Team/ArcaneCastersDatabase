-- no-tags: 기존 불정령의 공격 사거리만 변경한다.
-- 분사 공격의 피해 반경은 공격 사거리의 절반이다.
DO $$
DECLARE
    range_row_id parameter_values.id%TYPE;
    current_range parameter_values.value%TYPE;
BEGIN
    SELECT pv.id, pv.value INTO STRICT range_row_id, current_range
    FROM parameter_values pv
    JOIN game_objects go ON go.id = pv.game_object_id
    JOIN parameters p ON p.id = pv.parameter_id
    WHERE go.name = 'fire_spirit' AND p.name = 'attack_range'
    FOR UPDATE OF pv;

    IF current_range = 3.75 THEN
        RETURN;
    END IF;
    IF current_range IS DISTINCT FROM 1.5 THEN
        RAISE EXCEPTION 'Unexpected fire_spirit.attack_range: % (expected 1.5 or 3.75)', current_range;
    END IF;

    UPDATE parameter_values SET value = 3.75, updated_at = now() WHERE id = range_row_id;
    UPDATE magics SET updated_at = now() WHERE name = 'fire_spirit';
END
$$;
