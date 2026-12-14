-- no-tags: 기존 마법의 전투 수치와 덱 편성 범위만 조정한다.
DO $$
DECLARE
    target record;
    parameter_id_to_update parameter_values.id%TYPE;
    crater_id magics.id%TYPE;
    changed_cards text[] := ARRAY[]::text[];
BEGIN
    FOR target IN
        SELECT * FROM (VALUES
            ('rock_turret', 'range', 12, 'rock_turret'),
            ('rock_turret', 'mana_cost', 25, 'rock_turret'),
            ('electric_tower', 'attack_range', 4, 'electric_tower'),
            ('electric_tower', 'chain_radius', 1.75, 'electric_tower'),
            ('firework_tower', 'attack_offset', 5, 'firework_tower'),
            ('cannon', 'mana_cost', 50, 'cannon'),
            ('wind_spirit', 'damage', 200, 'wind_spirit'),
            ('crater', 'mana_cost', 10, 'crater'),
            ('vine_colony', 'mana_cost', 35, 'vine_colony'),
            ('vine_colony', 'hp', 400, 'vine_colony'),
            ('vine_colony', 'damage', 90, 'vine_colony'),
            ('titan_remnant', 'mana_cost', 60, 'titan_remnant'),
            ('titan_remnant', 'hp', 400, 'titan_remnant'),
            ('titan_fist', 'damage', 120, 'titan_remnant')
        ) AS v(object_name, parameter_name, desired_value, card_name)
    LOOP
        SELECT pv.id INTO STRICT parameter_id_to_update
        FROM parameter_values pv
        JOIN game_objects go ON go.id = pv.game_object_id
        JOIN parameters p ON p.id = pv.parameter_id
        WHERE go.name = target.object_name AND p.name = target.parameter_name
        FOR UPDATE OF pv;

        UPDATE parameter_values
        SET value = target.desired_value, updated_at = now()
        WHERE id = parameter_id_to_update AND value IS DISTINCT FROM target.desired_value;

        IF FOUND THEN
            changed_cards := array_append(changed_cards, target.card_name);
        END IF;
    END LOOP;

    UPDATE magics SET cast_kind = 'Drop', updated_at = now()
    WHERE name = 'rock_turret' AND cast_kind IS DISTINCT FROM 'Drop';

    SELECT id INTO STRICT crater_id FROM magics WHERE name = 'crater';
    UPDATE magics SET purpose = 'PVE', access_type = 'NONE', updated_at = now()
    WHERE id = crater_id AND (purpose IS DISTINCT FROM 'PVE' OR access_type IS DISTINCT FROM 'NONE');

    -- 봇 덱은 분화구를 교체하고 기존 덱 크기와 마법당 3장 제한을 지킨다.
    WITH replacements AS (
        INSERT INTO deck_cards (deck_id, magic_id, count)
        SELECT card.deck_id, replacement.id, card.count
        FROM deck_cards card
        JOIN decks deck ON deck.id = card.deck_id
        JOIN bot_personas bot ON bot.user_id = deck.user_id
        CROSS JOIN LATERAL (
            SELECT candidate.id
            FROM magics candidate
            LEFT JOIN deck_cards existing
                ON existing.deck_id = card.deck_id AND existing.magic_id = candidate.id
            WHERE candidate.purpose = 'PLAYER'
              AND COALESCE(existing.count, 0) + card.count <= 3
            ORDER BY (candidate.name = 'firework_tower') DESC,
                     (candidate.name = 'dragon_tower') DESC,
                     (candidate.element = 'Fire') DESC,
                     candidate.id
            LIMIT 1
        ) replacement
        WHERE card.magic_id = crater_id
        ON CONFLICT (magic_id, deck_id) DO UPDATE
        SET count = deck_cards.count + EXCLUDED.count
        RETURNING deck_id, magic_id
    )
    INSERT INTO user_magics (user_id, magic_id, count)
    SELECT DISTINCT deck.user_id, replacements.magic_id, 3
    FROM replacements
    JOIN decks deck ON deck.id = replacements.deck_id
    ON CONFLICT (user_id, magic_id) DO UPDATE
    SET count = GREATEST(user_magics.count, EXCLUDED.count);

    DELETE FROM deck_cards WHERE magic_id = crater_id;
    DELETE FROM user_magics WHERE magic_id = crater_id;

    UPDATE magics SET updated_at = now() WHERE name = ANY(changed_cards);
END
$$;

SELECT balance_lab_capture_version('135.20261213');
