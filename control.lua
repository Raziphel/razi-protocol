local Events = require("__razi_lib__/runtime/events")
local voidcraft_variants = require("scripts.compatibility.Voidcraft.variants")
local target_priorities = require("scripts.compatibility.advanced_target_priorities.asteroids")
local entities = require("scripts.events.entities")
local damage = require("scripts.events.damage")

---@class RaziEventRegistry
---@field on_event fun(self: RaziEventRegistry, event_ids: defines.events|uint|string|(defines.events|uint|string)[], handler: function): RaziEventRegistry
---@field on_nth_tick fun(self: RaziEventRegistry, interval: uint, handler: function): RaziEventRegistry
---@field on_init fun(self: RaziEventRegistry, handler: function): RaziEventRegistry
---@field on_load fun(self: RaziEventRegistry, handler: function): RaziEventRegistry
---@field on_configuration_changed fun(self: RaziEventRegistry, handler: function): RaziEventRegistry
---@field include fun(self: RaziEventRegistry, module: table): RaziEventRegistry
---@field install fun(self: RaziEventRegistry, script_api: LuaBootstrap?): RaziEventRegistry

---@type RaziEventRegistry
local events = Events.new()

-- Handlers of one event run in the order they are registered, so the order of this list matters: the transceiver
-- poll comes before the Journal upkeep on the 600-tick timer, the cheat helper before the Journal on a player joining.
require("scripts.events.lifecycle").register(events)
entities.register(events)
damage.register(events)
require("scripts.events.cheat").register(events)
require("scripts.events.asteroids").register(events)
require("scripts.events.players").register(events)
require("scripts.events.journal").register(events)
require("scripts.events.convergence").register(events)
require("scripts.events.platforms").register(events)
require("scripts.events.forces").register(events)

require("scripts.events.commands").register()

-- Voidcraft 2.11.1 hands the unlock of its recipe variants to this interface instead of walking every recipe on each research.
voidcraft_variants.register()
require("scripts.convergence.remote").register()
-- Advanced Target Priorities offers every asteroid of the game, not only the four of Space Age.
target_priorities.register()

-- Keep the Smart Inserters panel handlers last among event registrations.
require("scripts.events.smart_inserters").register(events)

events:install()

entities.set_filters()
damage.set_filters()
