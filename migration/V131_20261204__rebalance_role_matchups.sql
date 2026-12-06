-- no-tags: 기존 카드의 전투 파라미터를 조정한다.
-- 폭죽탑의 표시 반경과 포탄의 실제 피해 반경은 같은 값으로 유지한다.
DO $$
DECLARE
    target record;
    param_row_id parameter_values.id%TYPE;
    current_value parameter_values.value%TYPE;
    changed_cards text[] := ARRAY[]::text[];
BEGIN
    FOR target IN
        SELECT * FROM (VALUES
            ('electric_tower', 'attack_interval', 1, 1.35, 'electric_tower'),
            ('fire_spirit', 'hp', 350, 450, 'fire_spirit'),
            ('storm_rider', 'attack_interval', 0.7, 0.65, 'storm_rider'),
            ('storm_rider', 'speed', 3, 5, 'storm_rider'),
            ('zap_mouse', 'speed', 1.2, 1.7, 'zap_mouse'),
            ('firework_shell', 'damage', 30, 60, 'firework_tower'),
            ('firework_shell', 'radius', 1.5, 3.5, 'firework_tower'),
            ('firework_tower', 'attack_range', 1.5, 3.5, 'firework_tower'),
            ('ground_cannon', 'damage', 100, 120, 'cannon'),
            ('ground_cannon', 'hp', 450, 390, 'cannon'),
            ('stone_gargoyle', 'damage', 50, 100, 'stone_gargoyle'),
            ('stone_gargoyle', 'hp', 240, 365, 'stone_gargoyle'),
            ('storm_rider', 'damage', 30, 120, 'storm_rider'),
            ('storm_rider', 'hp', 220, 550, 'storm_rider'),
            ('wind_totem', 'push_range_z', 3, 6, 'wind_totem'),
            ('zap_mouse', 'hp', 70, 185, 'zap_mouse')
        ) AS v(object_name, parameter_name, previous_value, proposed_value, card_name)
    LOOP
        SELECT pv.id, pv.value INTO STRICT param_row_id, current_value
        FROM parameter_values pv
        JOIN game_objects go ON go.id = pv.game_object_id
        JOIN parameters p ON p.id = pv.parameter_id
        WHERE go.name = target.object_name AND p.name = target.parameter_name
        FOR UPDATE OF pv;

        IF current_value = target.proposed_value THEN
            CONTINUE;
        END IF;
        IF current_value IS DISTINCT FROM target.previous_value::double precision THEN
            RAISE EXCEPTION 'Unexpected %.%: % (expected % or %)',
                target.object_name, target.parameter_name, current_value,
                target.previous_value, target.proposed_value;
        END IF;

        UPDATE parameter_values SET value = target.proposed_value, updated_at = now()
        WHERE id = param_row_id;
        changed_cards := array_append(changed_cards, target.card_name);
    END LOOP;

    UPDATE magics SET updated_at = now() WHERE name = ANY(changed_cards);
END
$$;
