-- no-tags: 기존 마법의 전투 수치만 조정한다.
DO $$
DECLARE
    target record;
    param_row_id parameter_values.id%TYPE;
    changed_cards text[] := ARRAY[]::text[];
BEGIN
    FOR target IN
        SELECT * FROM (VALUES
            ('life_tree', 'hp', 300, 'life_tree'),
            ('life_tree', 'effect_radius', 6, 'life_tree'),
            ('healing_totem', 'battery_capacity', 600, 'healing_totem'),
            ('healing_totem', 'battery_charge_per_second', 50, 'healing_totem'),
            ('healing_totem', 'attack_interval', 1, 'healing_totem'),
            ('healing_totem', 'damage', -50, 'healing_totem'),
            -- 발사 거리는 attack_offset으로 정한다. 폭발과 조준 원은 같은 반경을 쓴다.
            ('firework_shell', 'radius', 1.5, 'firework_tower'),
            ('firework_tower', 'attack_range', 1.5, 'firework_tower'),
            ('will_o_wisp', 'range', 6, 'will_o_wisp')
        ) AS v(object_name, parameter_name, desired_value, card_name)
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
            changed_cards := array_append(changed_cards, target.card_name);
        END IF;
    END LOOP;

    UPDATE magics SET updated_at = now() WHERE name = ANY(changed_cards);
END
$$;

SELECT balance_lab_capture_version('136.20261214');
