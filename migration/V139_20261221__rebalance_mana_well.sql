-- no-tags: 기존 마나샘의 전투 수치만 조정한다.
DO $$
DECLARE
    target record;
    param_row_id parameter_values.id%TYPE;
    parameters_changed boolean := false;
BEGIN
    FOR target IN
        SELECT * FROM (VALUES
            ('mana_cost', 55),
            ('hp', 300),
            -- 서버는 hp * attack_interval / damage로 지속시간을 계산하므로 300 * 1 / 12 = 25초다.
            ('attack_interval', 1),
            ('damage', 12)
        ) AS v(parameter_name, desired_value)
    LOOP
        SELECT pv.id INTO STRICT param_row_id
        FROM parameter_values pv
        JOIN game_objects go ON go.id = pv.game_object_id
        JOIN parameters p ON p.id = pv.parameter_id
        WHERE go.name = 'mana_well' AND p.name = target.parameter_name
        FOR UPDATE OF pv;

        UPDATE parameter_values
        SET value = target.desired_value, updated_at = now()
        WHERE id = param_row_id AND value IS DISTINCT FROM target.desired_value;

        IF FOUND THEN
            parameters_changed := true;
        END IF;
    END LOOP;

    IF parameters_changed THEN
        UPDATE magics SET updated_at = now() WHERE name = 'mana_well';
    END IF;
END $$;

SELECT balance_lab_capture_version('139.20261221');
