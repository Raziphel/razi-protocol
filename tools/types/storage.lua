---@meta _
-- Types of the fields razi keeps in `storage`, for emmylua_check only: the game never loads this file
-- and the release zip leaves tools/ out. Without them emmylua infers the type of a field from whichever
-- assignment it reads first, files are read in parallel, and the result changes from run to run.
-- A new field in storage needs a line here.

---@class RaziJournalSearchEntry
---@field stamp string locale and writer mode the names were translated for
---@field names table<string, string> folded translated names by quest id
---@field pending table<integer, string> quest id by translation request id

---@class RaziSkybridgeState
---@field from string? saved departure planet
---@field to string? saved destination planet
---@field delivered boolean? whether the consignment was delivered
---@field complete boolean? whether the project is complete

---@class RaziGreatProjectsRecord
---@field belts table<string, boolean>
---@field pending table<integer, table>
---@field skybridge RaziSkybridgeState
---@field archive_recovered integer?
---@field ark boolean?
---@field ark_name string?

---@class RaziWriterMode
---@field on boolean?
---@field keys boolean?
---@field records boolean?

---@alias RaziNauvisSavedEntries {entity?: table, control?: table, control_managed?: boolean}
---@alias RaziNauvisSavedState boolean|RaziNauvisSavedEntries
---@class RaziNauvisResourceRecord
---@field nauvis RaziNauvisSavedState?
---@field to boolean?

---@class RaziRuntimeMergeMigrationState
---@field to string target item for this migration
---@field chain string? ordered visible owners for this migration
---@field version integer migration algorithm version
---@field failures integer consecutive configuration changes with refused operations
---@field status string? done or done_with_leftover; nil means retry on the next configuration change

---@class RaziStorage
---@field castra_expansion_nests_cleared boolean? whether the Castra expansion nest cleanup has run
---@field razi_archive_relay_refresh_pending boolean
---@field razi_cargo_orders table<integer, table> cargo order drafts by player index
---@field razi_chapter_completion_times table<integer, table> first-clear times by force index
---@field razi_cheat_jobs table<string, table> /razi-cheat research jobs by force name
---@field razi_cheat_last_warning table<integer, integer> tick of the last warning by player index
---@field razi_cheat_tip_seen table<integer, boolean> by player index
---@field razi_convergence table<integer, table> Convergence deliveries and victory by force index
---@field razi_convergence_pending table<integer, boolean> by force index
---@field razi_convergence_witness table<integer, table> witness status cache by force index
---@field razi_crushed_coal table<string, RaziRuntimeMergeMigrationState>? legacy migration state by source item
---@field razi_runtime_merges table<string, RaziRuntimeMergeMigrationState> migration state by kind and source item
---@field razi_deep_space_visits table<integer, table> visited destinations by force index
---@field razi_dyson_status table<integer|string, table> receiver status cache by force index
---@field razi_expedition_journal table<integer, table> Journal state by player index
---@field razi_great_projects table<integer, RaziGreatProjectsRecord> by force index
---@field razi_journal_pending_forces table<string, table|boolean> deferred Journal refreshes by force name
---@field razi_journal_search_names table<integer, RaziJournalSearchEntry> by player index
---@field razi_nauvis_resources table<string, RaziNauvisResourceRecord> resources marked by surface name
---@field razi_prepare_3 table state saved by /razi-prepare-3 in a 2.x save
---@field razi_project_milestones table<integer, table> platform milestones by force index
---@field razi_rubia_spoiler_pending table<integer, integer> due tick by force index
---@field razi_spoiler_technologies table
---@field razi_spoil_time_modifier_applied number? last spoilage modifier written by Razi for this save
---@field razi_spoil_time_modifier_last_configured number? last configured modifier used to avoid repeating mismatch notices
---@field razi_story_pending table<integer, table> story messages waiting to be sent by force index
---@field razi_story_sent table<integer, table> sent story ids by force index
---@field razi_victory_guard table
---@field razi_welcome table
---@field razi_writer table<integer, RaziWriterMode> writer mode by player index

---@type RaziStorage
storage = {}
