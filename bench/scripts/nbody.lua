-- Planets that pull each other: arithmetic on the fields of tables.
local sqrt = math.sqrt
local YEAR = 365.24
local SOLAR_MASS = 4 * math.pi ^ 2

local bodies = {
  { x = 0, y = 0, z = 0, vx = 0, vy = 0, vz = 0, mass = SOLAR_MASS },
  { x = 4.84143144246472090, y = -1.16032004402742839, z = -0.103622044471123109,
    vx = 0.00166007664274403694 * YEAR, vy = 0.00769901118419740425 * YEAR, vz = -0.0000690460016972063023 * YEAR,
    mass = 0.000954791938424326609 * SOLAR_MASS },
  { x = 8.34336671824457987, y = 4.12479856412430479, z = -0.403523417114321381,
    vx = -0.00276742510726411831 * YEAR, vy = 0.00499852801234917238 * YEAR, vz = 0.0000230417297573763929 * YEAR,
    mass = 0.000285885980666130812 * SOLAR_MASS },
  { x = 12.8943695621391310, y = -15.1111514016986312, z = -0.223307578892655734,
    vx = 0.00296460137564761618 * YEAR, vy = 0.00237847173959480950 * YEAR, vz = -0.0000296589568540237556 * YEAR,
    mass = 0.0000436624404335156298 * SOLAR_MASS },
  { x = 15.3796971148509165, y = -25.9193146099879641, z = 0.179258772950371181,
    vx = 0.00268067772490389322 * YEAR, vy = 0.00162824170038242295 * YEAR, vz = -0.0000951592254519715870 * YEAR,
    mass = 0.0000515138902046611451 * SOLAR_MASS },
}

local function advance(dt)
  for i = 1, #bodies do
    local a = bodies[i]
    for j = i + 1, #bodies do
      local b = bodies[j]
      local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
      local square = dx * dx + dy * dy + dz * dz
      local pull = dt / (square * sqrt(square))
      a.vx = a.vx - dx * b.mass * pull
      a.vy = a.vy - dy * b.mass * pull
      a.vz = a.vz - dz * b.mass * pull
      b.vx = b.vx + dx * a.mass * pull
      b.vy = b.vy + dy * a.mass * pull
      b.vz = b.vz + dz * a.mass * pull
    end
  end
  for i = 1, #bodies do
    local body = bodies[i]
    body.x = body.x + dt * body.vx
    body.y = body.y + dt * body.vy
    body.z = body.z + dt * body.vz
  end
end

for step = 1, 100000 do advance(0.01) end
print(("%.9f"):format(bodies[1].x))
