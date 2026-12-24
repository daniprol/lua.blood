-- A scene between two people. It reads as if `wait` stopped the world for some seconds. In fact the script
-- only pauses, and the game goes on.

function guard()
    say("Guard", "Halt! Who goes there?")
    wait(2)
    say("Guard", "Hello?")
    wait(1.5)
    say("Guard", "Must have been the wind.")
end

function thief()
    wait(1)
    for i = 1, 3 do
        say("Thief", "step " .. i)
        wait(1)
    end
end
