-- Change this file while the example runs. The function is replaced, but `state` stays, because of the `or`:
-- the first time there is no `state` yet, and later the old one is kept.
state = state or { count = 0 }

function tick()
    state.count = state.count + 1
    print("tick number " .. state.count)
end
