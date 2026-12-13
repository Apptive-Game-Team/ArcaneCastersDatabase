-- no-tags: 기존 건물의 전투 수치만 조정한다.
DO $$
DECLARE
    target record;
    param_row_id parameter_values.id%TYPE;
    changed_cards text[] := ARRAY[]::text[];
BEGIN
    FOR target IN
        SELECT * FROM (VALUES
            ('bubble_generator', 'mana_cost', 30),
            ('seed_nest', 'attack_interval', 4),
            ('life_tree', 'mana_cost', 30),
            ('life_tree', 'duration', 60),
            ('life_tree', 'attack_interval', 1),
            ('life_tree', 'damage', -100),
            ('healing_totem', 'duration', 60),
            ('healing_totem', 'attack_interval', 1),
            ('healing_totem', 'damage', -100)
        ) AS v(object_name, parameter_name, desired_value)
    LOOP
        SELECT pv.id INTO STRICT param_row_id
        FROM parameter_values pv
        JOIN game_objects go ON go.id = pv.game_object_id
        JOIN parameters p ON p.id = pv.parameter_id
        WHERE go.name = target.object_name AND p.name = target.parameter_name
        FOR UPDATE OF pv;

        UPDATE parameter_values
        SET value = target.desired_value, updated_at = now()
        WHERE id = param_row_id AND value IS DISTINCT FROM target.desired_value;

        IF FOUND THEN
            changed_cards := array_append(changed_cards, target.object_name);
        END IF;
    END LOOP;

    INSERT INTO parameters(name)
    VALUES ('battery_capacity'), ('battery_initial_percent'), ('battery_charge_per_second')
    ON CONFLICT (name) DO NOTHING;

    -- 관리자가 건물별로 조정한 배터리 수치는 유지한다.
    WITH defaults(parameter_name, initial_value) AS (
        VALUES ('battery_capacity', 600),
               ('battery_initial_percent', 30),
               ('battery_charge_per_second', 50)
    ), added AS (
        INSERT INTO parameter_values(game_object_id, parameter_id, value, updated_at)
        SELECT go.id, p.id, d.initial_value, now()
        FROM defaults d
        JOIN parameters p ON p.name = d.parameter_name
        CROSS JOIN game_objects go
        WHERE go.name IN ('life_tree', 'healing_totem')
        ON CONFLICT (parameter_id, game_object_id) DO NOTHING
        RETURNING game_object_id
    )
    UPDATE magics SET updated_at = now()
    WHERE name = ANY(changed_cards)
       OR name IN (SELECT go.name FROM added JOIN game_objects go ON go.id = added.game_object_id);
END
$$;

SELECT balance_lab_capture_version('134.20261213');
