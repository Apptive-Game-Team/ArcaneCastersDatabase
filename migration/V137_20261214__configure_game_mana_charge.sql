-- no-tags: only adds parameters to the existing game object.
-- Mana per tick and seconds between ticks. Preserve any existing balance overrides.
DO $$
DECLARE
    game_id game_objects.id%TYPE;
BEGIN
    SELECT id INTO STRICT game_id FROM game_objects WHERE name = 'game';

    INSERT INTO parameters (name)
    VALUES ('mana_charge_value'), ('mana_charge_interval')
    ON CONFLICT (name) DO NOTHING;

    INSERT INTO parameter_values (game_object_id, parameter_id, value)
    SELECT game_id, p.id, defaults.value
    FROM (VALUES
        ('mana_charge_value', 1.0),
        ('mana_charge_interval', 0.25)
    ) AS defaults(name, value)
    JOIN parameters p ON p.name = defaults.name
    WHERE true
    ON CONFLICT (parameter_id, game_object_id) DO NOTHING;
END $$;
