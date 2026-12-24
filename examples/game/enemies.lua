-- How enemies behave. The game calls `on_turn` for each of them, every turn.
-- `enemy` and `hero` are objects of the game, which is written in Blood.

local moods = {}

-- `behaviour.orc` is called for orcs, and so on.
behaviour = {}

function behaviour.orc(enemy, hero)
    if enemy:hp() < 10 then
        if moods[enemy] ~= "afraid" then
            moods[enemy] = "afraid"
            say(enemy, "Enough! I go home.")
        end
        enemy:move(2)
    elseif enemy:distance(hero) > 1 then
        enemy:move(-1)
    else
        hero:hurt(4)
        say(enemy, "Smash!")
    end
end

function behaviour.archer(enemy, hero)
    if enemy:distance(hero) < 3 then
        enemy:move(1)
    else
        hero:hurt(2)
    end
end

function on_turn(kind, enemy, hero)
    behaviour[kind](enemy, hero)
end

-- A script can also set the scene.
spawn("orc", 3)
spawn("archer", 4)
