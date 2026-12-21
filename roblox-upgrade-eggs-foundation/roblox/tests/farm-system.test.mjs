// Structural test for the personal farm system. Run from the package root:
//   npm run test:farms
// It validates the shared scene builder (roblox/island.mjs) and the exported
// Roblox place (public/UpgradeEggs.rbxlx), then runs the pure Lua allocator
// spec when a Lua/Luau interpreter or Lupa is available.

import { readFileSync } from 'node:fs'
import { spawnSync } from 'node:child_process'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'
import { island } from '../island.mjs'

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..')
let failures = 0
function check(condition, message) {
  if (!condition) { failures++; console.error('FAIL:', message) }
}
function eq(actual, expected, message) {
  check(actual === expected, `${message} (got ${JSON.stringify(actual)}, want ${JSON.stringify(expected)})`)
}

const parts = []
island(p => parts.push(p))
const inFarm = (p, id) => p.group === `Farms/Farm0${id}` || p.group.startsWith(`Farms/Farm0${id}/`)
const byName = (id, name) => parts.filter(p => inFarm(p, id) && p.name === name)

// Expected farm layout from the original island: east farms are even ids.
const farmCenters = {}
for (const [j, z] of [45, 94, -59, -108].entries()) {
  farmCenters[j * 2 + 1] = { x: -46, z }
  farmCenters[j * 2 + 2] = { x: 46, z }
}
const zoneIds = ['Animal', 'Egg', 'Cannon', 'Upgrade', 'Defense', 'Storage']
const expectedColors = ['#ff4757', '#ff9f43', '#fbc531', '#2ed573', '#1e90ff', '#7d5fff', '#ff6b9d', '#00d2d3']

const expansionPads = []
for (let id = 1; id <= 8; id++) {
  const { x: fx, z: fz } = farmCenters[id]
  const side = Math.sign(fx)
  const tag = `Farm0${id}`

  const builds = byName(id, 'BuildArea')
  eq(builds.length, 1, `${tag} BuildArea count`)
  if (builds[0]) {
    eq(builds[0].x, fx, `${tag} BuildArea x`)
    eq(builds[0].z, fz, `${tag} BuildArea z`)
    eq(builds[0].w, 44, `${tag} BuildArea width (compat)`)
    eq(builds[0].d, 36, `${tag} BuildArea depth (compat)`)
  }

  // Six zone pads inside BuildArea, no overlaps between them.
  const pads = []
  for (const zoneId of zoneIds) {
    const modelName = zoneId === 'Cannon' ? 'PersonalCannonZone' : `${zoneId}Zone`
    const found = parts.filter(p => inFarm(p, id) && p.group === `Farms/Farm0${id}/Zones/${modelName}` && p.name === `${zoneId}Pad`)
    eq(found.length, 1, `${tag} ${zoneId}Pad count`)
    if (found[0]) {
      pads.push(found[0])
      const lx = found[0].x - fx, lz = found[0].z - fz
      check(Math.abs(lx) + found[0].w / 2 <= 22.01, `${tag} ${zoneId}Pad inside BuildArea X`)
      check(Math.abs(lz) + found[0].d / 2 <= 18.01, `${tag} ${zoneId}Pad inside BuildArea Z`)
    }
  }
  eq(pads.length, 6, `${tag} zone pad total`)
  for (let i = 0; i < pads.length; i++) for (let j = i + 1; j < pads.length; j++) {
    const a = pads[i], b = pads[j]
    const overlapX = Math.abs(a.x - b.x) < (a.w + b.w) / 2 - 0.001
    const overlapZ = Math.abs(a.z - b.z) < (a.d + b.d) / 2 - 0.001
    check(!(overlapX && overlapZ), `${tag} pads ${a.name}/${b.name} must not overlap`)
  }

  // Personal cannon: exactly one per farm, never shared.
  eq(byName(id, 'CannonBarrel').length, 1, `${tag} CannonBarrel count`)
  eq(byName(id, 'CannonBase').length, 1, `${tag} CannonBase count`)
  const muzzles = byName(id, 'MuzzleAnchor')
  eq(muzzles.length, 1, `${tag} MuzzleAnchor count`)
  if (muzzles[0]) {
    eq(muzzles[0].type, 'anchor', `${tag} MuzzleAnchor type`)
    const outward = (muzzles[0].x - fx) * side
    check(outward < -3, `${tag} muzzle points towards the island centre`)
  }

  // Per-farm spawn and owner visuals.
  const spawns = byName(id, 'FarmSpawn')
  eq(spawns.length, 1, `${tag} FarmSpawn count`)
  if (spawns[0]) eq(spawns[0].type, 'spawn', `${tag} FarmSpawn type`)
  eq(byName(id, 'OwnerSignAnchor').length, 1, `${tag} OwnerSignAnchor count`)
  eq(byName(id, 'BeaconLight').length, 4, `${tag} BeaconLight count`)
  const stripes = byName(id, 'OwnerStripe1').concat(byName(id, 'OwnerStripe2'), byName(id, 'OwnerStripe3'), byName(id, 'OwnerStripe4'))
  eq(stripes.length, 4, `${tag} OwnerStripe count`)
  check(stripes.every(p => p.color === expectedColors[id - 1]), `${tag} stripes use farm colour ${expectedColors[id - 1]}`)
  eq(byName(id, 'NestEgg1').length + byName(id, 'NestEgg2').length + byName(id, 'NestEgg3').length, 3, `${tag} nest eggs`)
  eq(byName(id, 'ShieldPanel1').length + byName(id, 'ShieldPanel2').length + byName(id, 'ShieldPanel3').length, 3, `${tag} shield panels`)

  // Expansion annexes: three strips outward, sequential, inside island bounds.
  for (let t = 1; t <= 3; t++) {
    const strip = byName(id, `ExpansionPad${t}`)
    eq(strip.length, 1, `${tag} ExpansionPad${t} count`)
    if (strip[0]) {
      expansionPads.push({ ...strip[0], farm: id })
      const outwardCenter = (strip[0].x - fx) * side
      eq(outwardCenter, 27 + (t - 1) * 6, `${tag} ExpansionPad${t} outward centre`)
      check(Math.abs(strip[0].z - fz) < 0.01, `${tag} ExpansionPad${t} aligned with plot`)
      check(Math.max(Math.abs(strip[0].x - fx), 0) + 0 <= 42.01, `${tag} ExpansionPad${t} reaches at most outer edge 42`)
    }
    check(byName(id, `ExpansionBarrier${t}`).length >= 1, `${tag} ExpansionBarrier${t} present`)
  }
  eq(byName(id, 'ExpansionBarrier1').length, 3, `${tag} ExpansionBarrier1 parts (gate in outer fence)`)
}

// Expansion pads of different farms must never claim the same ground.
for (let i = 0; i < expansionPads.length; i++) for (let j = i + 1; j < expansionPads.length; j++) {
  const a = expansionPads[i], b = expansionPads[j]
  if (a.farm === b.farm) continue
  const overlapX = Math.abs(a.x - b.x) < (a.w + b.w) / 2 - 0.001
  const overlapZ = Math.abs(a.z - b.z) < (a.d + b.d) / 2 - 0.001
  check(!(overlapX && overlapZ), `expansion pads of Farm0${a.farm} and Farm0${b.farm} overlap`)
}
eq(new Set(parts.filter(p => p.name === 'CannonBarrel').map(p => `${p.x},${p.z}`)).size, 8, 'eight distinct cannon positions')
eq(parts.filter(p => p.name === 'FarmSpawn').length, 8, 'eight farm spawns')

// Palette parity between the scene builder and IslandConfig.luau.
const configSource = readFileSync(join(root, 'roblox/IslandConfig.luau'), 'utf8')
const configColors = [...configSource.matchAll(/Color3\.fromRGB\((\d+),\s*(\d+),\s*(\d+)\)/g)]
  .map(m => '#' + [m[1], m[2], m[3]].map(v => Number(v).toString(16).padStart(2, '0')).join(''))
eq(JSON.stringify(configColors), JSON.stringify(expectedColors), 'IslandConfig FarmColors match island.mjs FARM_COLORS')
for (const key of ['Capacity = 8', 'PlotPrefix', 'SpawnName', 'ZoneIds', 'Expansion', 'CoreOuterEdge'])
  check(configSource.includes(key), `IslandConfig contains ${key}`)

// Exported place: hierarchy, remotes and embedded sources.
const place = readFileSync(join(root, 'public/UpgradeEggs.rbxlx'), 'utf8')
for (let id = 1; id <= 8; id++) check(place.includes(`<string name="Name">Farm0${id}</string>`), `rbxlx contains Farm0${id}`)
for (const name of ['AnimalPad', 'EggPad', 'CannonPad', 'UpgradePad', 'DefensePad', 'StoragePad', 'CannonBarrel', 'MuzzleAnchor', 'FarmSpawn', 'ExpansionPad1', 'ExpansionPad3', 'OwnerSignAnchor', 'PersonalCannonZone'])
  check(place.includes(`<string name="Name">${name}</string>`), `rbxlx contains ${name}`)
eq((place.match(/class="RemoteEvent"/g) || []).length, 2, 'rbxlx RemoteEvent count (FarmUpdated, FarmToast)')
eq((place.match(/class="RemoteFunction"/g) || []).length, 1, 'rbxlx RemoteFunction count (RequestExpansion)')
for (const name of ['FarmAllocator', 'ProtectionService', 'ExpansionService', 'CannonService', 'FarmService'])
  check(place.includes(`<string name="Name">${name}</string>`), `rbxlx embeds ${name} module`)
check(place.includes('<string name="Name">FarmClient</string>'), 'rbxlx embeds FarmClient LocalScript')
for (const needle of ['OwnerUserId', 'PlayerRemoving', 'CanInteract', 'TryExpand', 'TryFire', 'RespawnLocation', 'RequestExpansion'])
  check(place.includes(needle), `embedded Luau contains ${needle}`)

// Pure allocator spec: run it when a Lua interpreter is available.
let allocatorRan = false
for (const bin of ['luau', 'lua', 'lua5.4', 'lua5.1', 'luajit']) {
  const res = spawnSync(bin, ['roblox/tests/FarmAllocatorSpec.luau'], { cwd: root, encoding: 'utf8' })
  if (res.error && res.error.code === 'ENOENT') continue
  allocatorRan = true
  if (res.status !== 0) { failures++; console.error(`FAIL: allocator spec via ${bin}:\n${res.stdout}${res.stderr}`) }
  else console.log(res.stdout.trim())
  break
}
if (!allocatorRan) {
  const res = spawnSync('python3', ['roblox/tests/run-allocator-spec.py'], { cwd: root, encoding: 'utf8' })
  if (!res.error && res.status === 0) {
    console.log(res.stdout.trim())
    if (!res.stdout.includes('SKIP')) allocatorRan = true
  }
}
if (!allocatorRan) console.log('FarmAllocatorSpec: SKIP (no lua/luau/lupa found; see roblox/tests/FarmAllocatorSpec.luau)')

if (failures > 0) { console.error(`farm-system.test: ${failures} failure(s)`); process.exit(1) }
console.log('farm-system.test: PASS')
