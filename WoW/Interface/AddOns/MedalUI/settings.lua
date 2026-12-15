-- The addon's settings: saved per account in MedalUIDB, shown in
-- MedalUI's own window (options/), opened by /medalui; the game's
-- Options > AddOns > MedalUI is a page about it with a way in. Every option starts from
-- the chosen console profile, and only the player's own choices are saved,
-- on top of it: the console's per profile, the rest shared (see PROFILES below).
--
-- Two kinds of option. The Action bar and Rows options move Blizzard's
-- secure buttons, which cannot be handed back mid-session, so they are read
-- once at login and a change waits for a reload, as do Bare icons and the
-- Chat and Side panels. The rest are drawing only (art colour, visibility, drawer,
-- the beam's cast bars) and apply at once: modules hear about a change through ns.OnSetting.
local addonName, ns = ...
local Tr = ns.L

local DEFAULTS = {
    actionBar = true,       -- the bar on the console, holding action bar 1
    rows = 1,               -- 2 and 3 stack action bars 2 and 3 above it
    bareIcons = false,      -- WeakAuras-style icons instead of Blizzard's button art
    artColor = "ffffffff",  -- AARRGGBB, as the colour swatch stores it; white leaves the art as drawn
    hideEmpty = true,       -- hide empty buttons on extra bars (action bars 2 and 3)
    -- (2026-11-27) Unbound's bars, each on its own (bars/free.lua): shown,
    -- its slots and rows, its buttons' size and the gap between them
    bar1On = true, bar2On = true, bar3On = true, bar4On = false, bar5On = false, bar6On = false, bar7On = false,
    bar8On = false,
    -- the bar's lower row, under the cast bar (bars/lowrow.lua): "resource"
    -- (the class's), "swing" (the swing timer, Forever only) or "mana"
    barLowRow = "resource",
    -- (2026-12-07) while you cast: "cover" (the cast over the class resource)
    -- or "both" (its segments over the cast, tinted by it: bars/power.lua)
    barCastOver = "cover",
    -- (2026-12-07) its tints in percent: the lit points toward the cast's
    -- colour, the empty ones
    barCastTint = 25, barCastSpent = 55,
    -- (2026-12-07) the buffs whose stacks count as the class resource
    -- (bars/power.lua's STACKS): false, the built-in ones; else a table of
    -- each one's pick; the player's own (custom), its name or spell id and
    -- its most stacks. (2026-12-09) barStackCustom a list of the player's
    -- own, { id, name, max } each, added on the Cooldown Manager's tray
    -- (bars/power.lua's ns.StackOwns): a string, kept before, is read as a
    -- list of that one with barStackCustomMax its segments
    barStackBuffs = false, barStackCustom = "", barStackCustomMax = 5,
    barStackMuted = false,      -- (2026-12-11) { [buff id] = true }: its sounds muted (bars/power.lua)
    -- (2026-12-07) the swing timer under the class resource (Forever: bars/lowrow.lua)
    barSwingUnder = false,
    -- (2026-12-07, the user's: "keep resource in instances (on by default)")
    -- in a dungeon, raid, battleground or arena the class resource keeps the
    -- row out of combat too, the spare row's things not taking it
    barKeepInInstance = true,
    barEmptySweep = true,       -- (2026-12-10) a light sweeps the empty row (bars/power.lua)
    barStackHideCdm = true,     -- (2026-12-11) the bar's buff's Cooldown Manager icon out of sight
    -- (2026-12-07, the user's: "Make the cast bars section of Console apply
    -- to all profiles, with a opt-in over-ride checkbox") this profile keeps
    -- its own Cast Bars options (CAST_KEYS) rather than every profile's
    castOwn = false,
    -- (2026-12-05) what the row shows while it is free (bars/spare.lua), each
    -- on its own: eating or drinking, a timed quest, a flight, a weapon's
    -- enchant running out, a hunter's pet and quiver
    barSpareFood = true, barSpareQuest = true, barSpareFlight = true, barSpareWeapon = true, barSparePet = true,
    barSpareAmmo = true,
    -- the bar's buttons' text and cooldowns (bars/buttons.lua); a size is a
    -- scale of what the button draws on its own, so 1 leaves it as it was
    hotkeySize = 1,         -- keybind text; 0 hides it
    -- cooldown numbers: "auto" (bare icons show them, Blizzard's art asks the game), "show", "hide"
    cooldownText = "auto",
    cooldownTextSize = 1,   -- cooldown numbers
    cooldownSwipe = true,   -- the dark sweep over a cooling-down icon
    -- (2026-12-13, the user's) how it sweeps: "line" (across, going down, as
    -- the auras' Horizontal) or "radial" (round, the game's own)
    cooldownSweep = "line",
    cooldownEdge = false,   -- the bright line on the sweep's edge
    cooldownBling = true,   -- the flash when a cooldown ends
    -- where each console sits and how big (movers.lua): a scale of the size it
    -- is drawn at, and an offset from where it is drawn, in the console's own
    -- units (a 1080-high screen), so a place survives a resolution change
    consoleScale = 1, consoleX = 0, consoleY = 0,
    overheadScale = 1.1, overheadX = 0, overheadY = 0,
    -- (2026-12-12, the user's) the screen edge it stands on: "bottom", its
    -- decks mirrored upward, the top left to enemy nameplates; or "top"
    overheadEdge = "bottom",
    -- (2026-12-06) Blizzard's toasts: in the iron (window/toasts.lua), and their place
    toastSkin = true, toastsScale = 1, toastsX = 0, toastsY = 0,
    -- the minimap's corner (console/minimap.lua): its size and place, as
    -- the consoles' are (movers.lua)
    minimapScale = 1, minimapX = 0, minimapY = 0,
    -- Unbound's free pieces (console/unbound.lua): each placed and scaled
    -- on its own, from where the profile draws it (movers.lua)
    playerScale = 1, playerX = 0, playerY = 0, targetScale = 1, targetX = 0, targetY = 0,
    castScale = 1, castX = 0, castY = 0, powerScale = 1, powerX = 0, powerY = 0, xpScale = 1, xpX = 0, xpY = 0,
    -- seconds the area shows over the hovered minimap before it fades; 0
    -- keeps it until the pointer leaves (console/minimap.lua)
    minimapAreaTime = 3,
    -- the corner minimap's grip only while the pointer is over it, as the
    -- group frames' movers (groups/box.lua)
    minimapMoverHover = false,
    -- fading (console/fade.lua): the console fades while idle, which is what
    -- is ticked here not being so; its opacity shown and faded, and how long a
    -- fade takes each way, in seconds. The overhead shows whenever it holds
    -- anything, so it has only an opacity and its fade times.
    consoleFade = false,
    consoleShowCombat = true, consoleShowTarget = true, consoleShowHurt = true,
    consoleShowGroup = false, consoleShowMouse = true,
    consoleAlpha = 1, consoleFadedAlpha = 0, consoleFadeIn = 0.2, consoleFadeOut = 0.6,
    overheadAlpha = 1, overheadFadeIn = 0.2, overheadFadeOut = 0.2,
    -- the overhead's bottom row (stances, pet bar, totems) and its deck: as an
    -- action bar's visibility (ns.VISIBILITY), its faded opacity, its fade's length.
    -- (2026-11-21) in combat or on mouseover, faded to 45%, for every profile
    overheadRowVis = 4, overheadRowFaded = 0.45, overheadRowFadeTime = 0.25,
    -- Minimal OoC Mode (the Reticule): out of combat the console at Rest, the
    -- player and target at Units; combat, and what is ticked, bring it back
    consoleMinimal = false, consoleMinimalUnits = 0.2, consoleMinimalRest = 0, consoleMinimalRegen = 0,
    consoleMinimalTarget = false, consoleMinimalHurt = false, consoleMinimalGroup = false, consoleMinimalMouse = true,
    deadColor = "ff40424a", -- a dead friend's frame (dead.lua), every frame and profile
    -- (2026-11-29, the user's) on every health bar (console/predict.lua): the
    -- heals on their way and the overheal glow; shields and heal absorbs
    healPrediction = true, absorbPrediction = true,
    visibility = 1,         -- Bar 1 visibility: see VISIBILITY
    -- (2026-12-07, the user's) bar 1 faded part way rather than away: on,
    -- to barFadeAlpha (0..1)
    barFade = false, barFadeAlpha = 0.3,
    extraVisibility = 1,    -- Extra bar(s) visibility (action bars 2 and 3): see VISIBILITY
    drawer = 1,             -- which way the minimap button drawer opens: see DRAWER
    chat = true,            -- the chat in a box on the left strip, the quest tracker over it
    chatClassColors = true, -- a speaker's name in the chat in their class's colour (strips/chat.lua)
    chatLevels = true,      -- and their level before it, "[60:Name]", when it is known
    chatHistory = 500,      -- the lines of each chat window kept for the next session, per character (0: none)
    chatCopy = true,        -- Alt over a chat window: its lines as text to select and copy (strips/chatcopy.lua)
    side = true,            -- the chat panel's mirror on the right strip: the meter, the loot, the auras
    sideAuras = true,       -- its Auras tab
    sideMeter = true,       -- its Meter tab
    sideLoot = true,        -- its Loot tab
    sideZone = true,        -- its Zone tab: the minimap and this zone's quests
    zoneSort = "log",       -- the Zone tab's quests: "log" (the quest log's order), "distance" or "guide"
                            -- (its button too)
    zoneGuideWaypoint = true, -- the Guide's waypoint follows the head of its list (quests/guide.lua)
    zoneWidePriority = 10,  -- the Guide's wide work: quests with at most this many counts left go first (0: off)
    zoneGuidePicks = true,  -- the Guide lists quests to take near you, not only the log's (its control too)
    zoneRouteScale = 1,     -- the route map's icons (its stops, your arrow), 0.6 to 1.8 of their size
    gatherYards = 100,      -- dual gathering: Find Herbs and Find Minerals switched every this many yards
                            -- (strips/gather.lua; on or off is the character's, MedalUICharDB.gatherDual)
    zoneRoute = "well",     -- the zone's map: in the tab's well, or "wide" over the list ("off" was the minimap)
    zoneRouteMarks = true,  -- the Guide's route on it: its stops and line (the list's badges stay)
                            -- (over the list too; strips/zoneroute.lua, its buttons)
    -- Extensions > F1 Forever (window/f1skin.lua): its /f1 window in the iron
    f1Skin = true,
    f1SkinSeen = false,     -- F1's version at the last dress (window/f1skin.lua's notes)
    -- (2026-12-14) its lookups (quests/f1comments.lua): Alt+click on a quest
    -- (tracker, log, Zone tab, map) and on an item (bags, bank)
    f1AltQuests = true,
    f1AltItems = true,
    -- Extensions > QuestieDB (quests/available.lua): quests to take on the world map
    mapQuests = true,       -- a "!" at each giver of a quest you can take now
    mapQuestsZones = "all", -- every zone's ("all"), or only the zone you are in's ("here")
    mapQuestsLevels = "near", -- their levels, by the game's colours: "near" (green, yellow) or "all" (grey too)
    mapQuestsHigh = true,   -- and the orange and red ones you can take already, to take early (their own marker)
    mapQuestsRepeatable = true, -- and the repeatable ones, in blue
    mapQuestsWithQuestie = false, -- drawn while Questie draws its own too
    mapQuestsSize = 18,     -- a marker's size on the screen
    zoneCoords = true,      -- where you stand after the Zone tab's subzone (its control too)
    zoneFontSize = 11,      -- the Zone tab's list text, in points, 9 to 14 (its controls too)
    zoneControls = false,   -- the Zone tab's controls drawer left open (not on the page: its button)
    sideTab = "meter",      -- the tab last shown (not on the page: the tabs set it)
    sideClosed = false,     -- closed to its tab row (not on the page: a click on the lit tab)
    sideHeight = 0,         -- its box's height before each tab had its own; 0 the chat's (not on the page)
    -- sideHeights: { [tab] = its box's height, dragged by its top edge; 0 the chat's }, made as first dragged
    -- Immersion (Shared > Visibility & fading): the chat bare when idle, its
    -- box back on use (strips/chat.lua); the side panel faded when idle,
    -- whole again on what is ticked (strips/side.lua)
    chatImmersion = false, chatBareCombat = false, chatBareDelay = 4, chatBands = 0.45,
    sideImmersion = false, sideFadedAlpha = 0.5, sideShowCombat = true, sideShowTarget = true,
    sideShowHurt = false, sideShowGroup = false, sideShowMouse = true, sideFadeIn = 0.2, sideFadeOut = 0.6,
    -- (2026-12-01) left alone sideHideAfter seconds, the panel gone but the current tab's glyph
    sideAutoHide = true, sideHideAfter = 10,
    sideHideAlpha = 0,      -- (2026-12-02, the user's) how much of it shows, faded: 0 the tab's glyph alone
    sideHideExclude = false, -- the tabs it never fades on, by key (a table once one is): zone, meter, auras, loot
    -- the corner strips as drawers (strips/drawer.lua): information resting
    -- on the row, the menu keys unrolled over it by the chevron beside the medallion
    stripDrawerLeft = true, stripDrawerRight = true,
    stripAmmoFull = 2000,   -- the left drawer's ammo gauge: this many is a full one (strips/infocells.lua)
    -- (2026-12-05) what each drawer shows, in order: { left = { ids }, right = { ids } }, an element in
    -- neither off; false is the default (strips/infocells.lua's STRIP_DEFAULT)
    stripCells = false,
    meterColumns = 1,       -- 2 shows a second list beside the first
    meterLeft = "damage",   -- what the first list shows: see METER_METRICS
    meterRight = "healing", -- what the second list shows
    meterSession = 1,       -- see METER_SESSION
    meterRate = true,       -- damage and healing per second instead of totals
    meterFit = true,        -- the rows grow to fill the panel when the list is short
    meterRowMin = 16,       -- a row's least height (and its height without meterFit)
    meterRowMax = 28,       -- a row's most height, fitted
    meterAutoReset = false, -- the meter emptied on entering an instance (and logging in inside one)
    meterStyle = "gilded",  -- the rows' look: "gilded" (full shaded bars) or "steps" (two lines, a thin bar)
    meterWindowPlace = false, -- the meter's detail window's place and size (strips/meterwindow.lua)
    lootWho = 1,            -- see LOOT_WHO
    lootQuality = 2,        -- the least item quality shown (2 = uncommon)
    lootMoney = true,       -- money and currencies in the loot log
    aurasTimeless = false,  -- list the auras that never run out too (they are over the portrait already)
    tooltips = true,        -- the tooltips reskinned (tooltips/), after a reload
    bags = true,            -- MedalUI's bags window instead of Blizzard's bags
    bagsView = "grid",      -- "bags": each bag under its name; "grid": every slot, bag by bag; "groups": fixed groups
    bagsColumns = 10,       -- slots across the window (not on the page: the window's corner sets it, 8 to 24)
    bagsItemLevel = true,   -- item levels on weapons and armour
    bagsFadedAlpha = 0.35,  -- (2026-12-04, the user's) the window's opacity while the pointer is off it: 1 never fades
    bagsPoint = false,      -- where the window was dragged to: { point, relativePoint, x, y } (not on the page)
    bank = true,            -- MedalUI's bank window instead of Blizzard's (Forever)
    bankView = "grid",      -- as bagsView, for the bank
    bankPlace = false,      -- detached: { detached, point, relative, x, y, w, h, scale } (not on the page)
    altPlace = false,       -- an alt's window (professions/alts.lua): { point, relative, x, y, w, h, scale }
    altItemsView = "list",  -- an alt's Items page: "list" or "grid"
    altItemsFilter = "all", -- and its filter: "all", "equipment", "consumable", "trade", "quest", "other", "junk"
    altRecipesSort = "name", -- its Professions page's recipes: "name", "quality" or "newest"
    altRecipesFolded = false, -- and the professions folded there: { [profession] = true } (not on the page)
    altRecipesHide = false, -- and the recipes hidden there: { grey = true, level = true } (its Hide menu)
    chatLogPlace = false,   -- the chat log's box: { point, relative, x, y, w, h, scale } (not on the page)
    rollFrame = true,       -- the roll cards (strips/rollcards.lua) instead of the game's roll frames
    rollsPlace = false,     -- their place: { point, relative, x, y } (not on the page)
    rollsScale = 1,         -- the cards' scale
    rollsTextSize = 1.15,   -- their texts' size, a share of their own (Normal)
    rollsSoundOpen = true,  -- a sound when a roll pops it up
    rollsSoundLate = true,  -- a clock ticking when a roll not chosen runs short of time
    rollsSoundChannel = "Master",   -- (2026-11-29, the user's) the channel both play on: Master, so
                                    -- the Sound Effects slider does not quieten them
    skillUpSound = true,    -- (2026-11-30, the user's) a sound as a profession's skill rises
    skillUpSoundChannel = "Master", -- and the channel it plays on, as the Roll window's
    -- (2026-11-30, the user's) each sound's file, chosen (sounds.lua)
    skillUpSoundFile = "skill-up", rollsSoundOpenFile = "rolls-drop", rollsSoundLateFile = "rolls-tick",
    -- (2026-12-02, the user's) a quest's objectives: a sound as one counts
    -- up, as one is done, as all are (quests/questsounds.lua)
    questSound = true,      -- as one is done, and as all are
    questSoundProgress = true,      -- and as one counts up
    questSoundChannel = "Master",
    questSoundProgressFile = "quest-progress", questSoundObjectiveFile = "quest-objective",
    questSoundCompleteFile = "quest-complete",
    -- (2026-12-07, the user's) the class resource's sounds (bars/power.lua):
    -- off until chosen; as a point is gained, and as it is full
    resourceSound = false, resourceSoundGain = true, resourceSoundChannel = "Master",
    resourceSoundGainFile = "resource-gain", resourceSoundMaxFile = "resource-max",
    -- (2026-12-07, the user's: "add a sound effect for resource deplete as
    -- well") and as it empties
    resourceSoundEmpty = true, resourceSoundEmptyFile = "resource-empty-sweep",
    -- (2026-12-10, the user's) the empty sound again with the sweep's next
    -- passes, at most REPEATS in all, while the count is known to be 0;
    -- on by default (the user's, after the trace showed it only off)
    resourceSoundEmptyRepeat = true,
    -- (2026-12-11) the resource sounds only in a fight or an instance
    resourceSoundBusy = true,
    character = true,       -- MedalUI's character window instead of Blizzard's
    -- (2026-12-11) its stats folded to the ribbon, the chat shown under it
    -- (the item level's medallion: character/stats.lua)
    characterFold = false,
    inspect = true,         -- MedalUI's inspect window instead of Blizzard's
    spellbook = true,       -- MedalUI's spellbook instead of Blizzard's (Forever)
    spellbookMissing = true, -- a red edge on a spell on no action bar (nor in a macro on one)
    spellbookUpRank = "marked", -- spells kept on their highest rank on the bars: "all", "marked" (Shift+Right-click
                                -- in the book, MedalUICharDB.upRank) or "none"
    spellbookClickCast = true, -- click-cast bindings marked on their spells, and the book binding while /cc is open
    talents = true,         -- MedalUI's talents instead of Blizzard's (Forever)
    professions = true,     -- MedalUI's professions instead of Blizzard's (Forever)
    quests = true,          -- MedalUI's quest tracker on the left; its full view stands in the chat box
    questsSort = "level",   -- "level", "zone" or "distance" (the tracker's button sets it too)
    questsFolded = false,   -- the zone headings folded: { [zone] = true } (not on the page)
    questsMinimised = false, -- the tracker folded to its heading (not on the page: a click on its heading)
    questsView = "full",    -- "full": the screen's height at its left; "minimal": a box to move and size
    questsPlace = false,    -- the minimal view's place, size and scale: { point, relative, x, y, w, h, scale }
    questsFullMouseover = false, questsFullCombat = false,       -- each view hidden until the pointer is
    questsMinimalMouseover = false, questsMinimalCombat = false, -- over it, and in combat
    questsNavigation = true, -- the game's marker in the world (showInGameNavigation, quests/waypoint.lua)
    questsTree = false,     -- objectives on a tree's branches, the finished risen to the top; bulleted otherwise
    questsHidden = false,   -- hidden by the tray's tab (strips/tray.lua), until shown again (not on the page)
    questLog = true,        -- MedalUI's quest log, a window on the right strip, instead of Blizzard's
    questLogFolded = false, -- its zones folded: { [zone] = true } (not on the page)
    questLogSort = false,   -- its sort, by a heading: { key = "lvl"/"title"/"xp"/"item"/"coin", dir = "up"/"down" }
    questLogOrder = false,  -- its zones' order (its sort button): false (the log's), "level", "zone" (not on the page)
    questDropPlace = false, -- the Drop window's place, size and scale (quests/drop.lua)
    questPagePlace = false, -- a quest's page's, the same (quests/page.lua)
    lfgWindow = true,       -- the LFG / Who window on the chat box, instead of the game's (social/lfg.lua)
    tray = true,            -- the left-edge tray: a rail of tabs for the left windows (strips/tray.lua)
    trayCharacter = true, trayQuests = true,    -- its tabs: the character window, the quest tracker,
    trayLFG = false, trayChatLog = false,       -- the group finder, the chat's log,
    trayCdm = false, trayCc = false,            -- the Cooldown Manager, Click Casting
    -- (2026-12-12, the user's) each edge's draw on its own tick; the top's
    -- tabs the quick-settings windows (strips/traytop.lua, options/quick.lua)
    trayLeft = true, trayTop = true,
    trayTopGroups = true, trayTopOverhead = true, trayTopResource = true,
    trayDelay = 0.15,       -- how long the pointer rests at the edge before the rail comes (0: at once)
    lfgPage = "browse",     -- its page: browse, list or who (not on the page)
    lfgCategory = false,    -- Browse's category, the game's id (not on the page)
    lfgListed = false,      -- List me's picks: { [activity id] = true } (not on the page)
    lfgListCategory = false, -- List me's category, the game's id (not on the page)
    lfgPlaystyle = false,   -- List me's playstyle (the game's Enum.LFGEntryGeneralPlaystyle; not on the page)
    lfgVoice = false,       -- List me's voice chat (Enum.LFGEntryVoiceMode; not on the page)
    lfgNewPlayers = false,  -- List me: new players welcome (not on the page)
    lfgWhoSort = false,     -- Who's order: name, level or class (not on the page)
    lfgRoles = false,       -- the roles you list as, where the game keeps none: { tank, healer, dps }
    cdmWindow = true,       -- the game's Cooldown Manager dressed, on the chat box (cooldowns/window.lua)
    cdmDisplay = true,      -- its cooldown and buff icons as medallions over the console (cooldowns/display.lua)
    ccWindow = true,        -- the game's Click Casting window dressed, on the chat box (spells/clickcast.lua)
    professionsArt = "engraved", -- the professions Overview's art: "engraved", "painted" or "poster"
    medaluiFace = "marcellus", -- MedalUI's font on Latin clients: "marcellus" or "forum" (core.lua)
    theme = "golden",       -- the gold accents' colour: "golden", "class" (yours) or "class:MAGE" (theme.lua)
    gameMenu = "docked",    -- the game menu (Escape): "docked", "medallion" or the game's, "game" (window/gamemenu.lua)
    gameMenuFriends = "online", -- its friends shown: "online", "all" or "bnet"
    gameMenuGuild = "officers", -- its guild shown: "officers" (the top ranks), "all", or "ranks" (those picked)
    gameMenuGuildRanks = false, -- the ranks picked, by name (a table once one is); the top ranks until then
    gameMenuFriendsSort = "name", -- the friends' order: name, level or zone (offline last)
    gameMenuGuildSort = "name", -- the guild's order: name, level, rank or zone (offline last)
    gameMenuGuildName = true, -- the guild's name as its window's title (else "Guild")
    gameMenuMotd = true, -- the guild's message of the day over its list
    dashboard = false,      -- the /mui Dashboard's trays (options/dashboard.lua; a table once changed)
    gameMenuHidden = false, -- the docked game menu's hidden sections, by key (a table once one is)
    gameMenuTab = "friends", -- the people window's tab shown: "friends" or "guild"
    gameMenuClock24 = true, -- the menu's clock in 24 hours (else 12, with am and pm)
    gameMenuClockRealm = false, -- the clock on the realm's time (else this computer's)
    gameMenuSession = true, -- gold, the session and latency under the clock
    gameMenuClockFade = true, -- the clock fades a while after the menu opens
    gameMenuFoldIdle = true, -- the docked panel folds to a rail when left alone
    gameMenuSpin = true, -- the camera turns around you while it is folded
    gameMenuFilter = true, -- the world behind the menu dimmed and tinted
    gameMenuFilterStrength = 0.5, -- how strongly (0.2 to 0.8)
    gameMenuFilterTint = "black", -- its tint (window/gamemenu.lua TINTS)
    gameMenuFilterShape = "vignette", -- a vignette, or "even" (the old flat shade)
    npcWindows = true,      -- gossip, the quest pages and the vendor in a box on the chat box (npc/window.lua)
    merchantAutoRepair = false, -- a repair vendor opened repairs everything (Alt-click its Repair, npc/merchant.lua)
    -- (2026-12-14) Overview > General > Blizzard tweaks (tweaks.lua): all off
    tweakRepairGuild = false,   -- auto repair from the guild's bank first
    tweakSellJunk = false,      -- a vendor opened sells every grey
    tweakQuestSpace = false,    -- Space accepts, hands in, takes the only reward
    tweakCameraFar = false,     -- the camera's farthest distance
    tweakDragWindows = false,   -- the game's windows dragged with the left button
    -- (2026-12-14) the vendor's and trainer's lists' order (npc/window.lua's
    -- Sort key): "vendor" / "trainer" (theirs), "name", "price" ("level")
    merchantSort = "vendor",
    trainerSort = "trainer",
    -- (2026-12-14) and their cog's filters: all off
    merchantUsable = false, merchantAfford = false, merchantReverse = false,
    trainerLevel = false, trainerAfford = false, trainerReverse = false,
    npcSpace = true,        -- Space presses a quest page's Accept, Continue or Complete Quest
    npcQuestItems = true,   -- an item that begins a quest, got, opens the box on it (npc/questitem.lua)
    trainerFilter = false,  -- the trainer's type shown: "available", "unavailable" or "used"; Available if unset
    questsTitleFont = "marcellus", questsTitleSize = 12,         -- ns.Fonts()'s keys, and points
    questsObjectiveFont = "marcellus", questsObjectiveSize = 12,
    optionsPoint = false,   -- where the settings window was dragged to, the same way (options/window.lua)
    optionsScale = 1,       -- the settings window's scale (Overview > General; options/window.lua)
    textSize = "normal",    -- the UI font scale: "normal", "large" or "larger" (core.lua's ns.TextSize)
    optionsHeight = false,  -- its height, by the grip in its corner (false: the usual)
    optionsOpen = false,    -- the settings sections open, by page and title; the rest folded (options/window.lua)
    optionsTabs = false,    -- the tab held in a tabbed settings section, by its fold key (options/window.lua)
    editorPoint = false,    -- and the unit-frame editor's (options/editor.lua)
    xpCast = false,         -- the player's casts over the experience bar
    repCast = false,        -- the target's casts over the reputation bar
    simParty = false,       -- simulate party frames and show the group art layer
    simRolls = false,       -- simulate rolls in the Roll window (strips/rolls_sim.lua)
    simCdm = false,         -- simulate the Cooldown Manager's viewers in their options (cooldowns/simulate.lua)
    overhead = true,        -- top-of-screen cascading trapezoid structure
    -- where each group frame was dragged to: { point, relativePoint, x, y } (group frames/; not on the
    -- page), shared by every profile
    partyPoint = false, raidPoint = false, bossPoint = false, arenaPoint = false,
    topPet = true,          -- player pet unit frame, its deck under focus and target of target
    topPetMood = true,      -- (2026-12-10) a hunter's pet's mood on its frame (Forever)
    topFocus = true,        -- focus unit frame on the top deck
    topToT = true,          -- target of target frame on the top deck
    topPetBar = true,       -- pet action bar on the bottom tier
    -- an overhead unit frame alt+dragged off it, where it was left: its
    -- holder's top-left from the screen's bottom-left, in the holder's units
    -- (console/overhead.lua; false: not placed yet)
    detachPet = false, detachFocus = false, detachToT = false,
    detachPetX = false, detachPetY = false, detachFocusX = false, detachFocusY = false,
    detachToTX = false, detachToTY = false,
    -- (2026-11-27) a detached cell's extras, off the overhead only: its icon
    -- ("glyph" as docked, "face" the unit's portrait, "class" a player's
    -- class circle and anyone else's face), a cast bar under it, its buffs
    -- and debuffs (console/overhead.lua, console/auras.lua)
    undockedIcon = "class", undockedCast = true, undockedBuffs = true, undockedDebuffs = true,
    topStances = true,      -- stance bar on the bottom tier
    topTotems = true,       -- totem bar on the bottom tier (Forever's)
    overheadFlyoutTips = "right",   -- a totem flyout's tooltips: beside it, "right" or "left"
    auraGlow = true,        -- border glow for dispellable debuffs
    auraThreat = true,      -- border glow while the unit has aggro
    auraCC = true,          -- large center icon for crowd control
    auraBuffs = true,       -- row of buffs on outer health corner (yours; the editor's From)
    auraDebuffs = true,     -- row of debuffs on inner health corner (all; the editor's From)
    auraBoss = true,        -- boss debuffs on inner health corner
    -- (the aura* are the player's and the target's; the party has its own)
    -- The group frames' (Unit Frames' Party, Raid, Battleground, Boss and
    -- Arena tabs; console/auras.lua), shared by every profile: the party's
    -- range and auras, the raid's out of battlegrounds and in one, the boss
    -- frames' and the arena's
    -- (2026-12-10, the user's) the group frames' members by role, top to
    -- bottom (groups/box.lua ns.GroupRoleOrder): the party's and the raid's
    groupRoleOrder = "TANK,HEALER,DAMAGER",
    -- (2026-12-10) group cells veiled at or above this health (off by default)
    groupHealthFade = false, groupHealthFadeAt = 100,
    -- (2026-12-11) group cells' power strips: "all", "mana" or "healers";
    -- mana in full colour; red under this percent (0: never)
    groupPowerShow = "mana", groupManaBright = true, groupManaLow = 25,
    -- (2026-12-10, the user's: "timer sweep type ... in Unit frames > [its
    -- tab] > Auras ... By default horizontal") each frame set's aura icons'
    -- sweep: "line" (across, going down) or "radial" (console/auras.lua)
    partySweep = "line", raidSweep = "line", bgSweep = "line", bossSweep = "line", arenaSweep = "line",
    -- (2026-12-10) a debuff's icon outlined from this many stacks (0: never)
    partyStackAt = 3, raidStackAt = 3, bgStackAt = 3,
    partyPlayer = true, partyRange = 40, partyGlow = true, partyCC = true,
    partyBuffs = true, partyBoss = true, partyThreat = true, partyDebuffs = true,
    raidRange = 40, raidGlow = true, raidCC = true, raidBoss = true, raidThreat = true, raidDebuffs = true,
    -- (2026-12-09, the user's) your buffs on the raid's members, as the party's
    raidBuffs = true, bgBuffs = true,
    bgRange = 40, bgGlow = true, bgCC = true, bgThreat = true, bgDebuffs = true,
    -- the dispel glow, type by type (console/auras.lua): on, and its colour;
    -- the aggro glow's colour. Shared by every profile.
    dispelMagic = true, dispelCurse = true, dispelPoison = true, dispelDisease = true, dispelBleed = true,
    dispelColorMagic = "ff3399ff", dispelColorCurse = "ffb200ff", dispelColorPoison = "ff00d11f",
    dispelColorDisease = "ffd16100", dispelColorBleed = "ffcc0f0f",
    dispelStyle = "health", -- a dispel shown as "health": the health bar in its colour (the default since
                            -- 2026-11-21), or "glow": the border's glow
    threatColor = "ffe63c28",
    bossMine = true,
    arenaCC = true, arenaMine = true,
    -- each box's movers (its tabs) only on mouseover (groups/box.lua)
    partyMoverHover = false, raidMoverHover = false, bgMoverHover = false, bossMoverHover = false,
    arenaMoverHover = false,
    -- what the unit-frame editor (editor.lua) changed on each frame, piece
    -- by piece: false until something is; the console's per profile, the
    -- group frames' shared. (2026-11-27) The party's debuffs start outside
    -- its box on the right, running rightward (its Outside: right).
    -- (2026-11-27) The player's and target's auras start outside the
    -- window's outer end, running away from the screen's centre: buffs at
    -- 35, the debuffs under them at the buffs' size.
    editUnit = { buffs = { out = true, size = 35 }, mine = { out = true, match = true } },
    -- (2026-11-30) Unbound's player and target: a cast strip under each
    -- window (console/unbound_units.lua)
    unitCast = true,
    editParty = { mine = { out = "right" } }, editRaid = false, editBoss = false, editArena = false,
        editOverhead = false,
    editUndocked = false,
    blizzardAuras = false,  -- Blizzard's own buff and debuff rows, top right (blizzard.lua)
    consoleProfile = "reticule", -- "reticule": the slim console, square minimap & bar 7; "arena": the medallion
    -- which page each bar shows (bars/paging.lua): "default", "stances", "page1".."page10" or
    -- "custom", with the custom conditional beside it
    bar1Paging = "default", bar1PagingCustom = "",
    row2Paging = "default", row2PagingCustom = "",
    row3Paging = "default", row3PagingCustom = "",
    bar4Paging = "default", bar4PagingCustom = "", bar5Paging = "default", bar5PagingCustom = "",
    bar6Paging = "default", bar6PagingCustom = "", bar7Paging = "default", bar7PagingCustom = "",
    bar8Paging = "default", bar8PagingCustom = "",
    gridPaging = "default", gridPagingCustom = "",
    -- the grid's Forms, stealth, flying, condition by condition (bars/paging.lua's GRID_PARTS)
    gridPageFlying = true, gridPageForm1 = true, gridPageForm2 = true, gridPageForm3 = true, gridPageStealth = true,
    -- Settings > Shared: one value for an option many frames have, which
    -- each frame's own choice overrides (SHARED below)
    moverHover = false, rangeFade = 40,
    sharedGlow = true, sharedThreat = true, sharedCC = true, sharedBuffs = true, sharedDebuffs = true,
    sharedBoss = true,
}
ns.VISIBILITY = { ALWAYS = 1, COMBAT = 2, MOUSEOVER = 3, COMBAT_OR_MOUSEOVER = 4 }
-- The Cooldown Manager's three icon viewers over the screen (cooldowns/display.lua):
-- each one's letter in its options' keys (cdmE..., cdmU..., cdmB...), its
-- display's key, and the size its icons are drawn at.
ns.CDM_VIEWERS = {
    { "E", "essential", Tr["Essential cooldowns"], 44 },
    { "U", "utility", Tr["Utility cooldowns"], 32 },
    { "B", "buffs", Tr["Tracked buffs"], 30 },
}
-- each one's options, the same set: their names after cdm<letter>, and what
-- they are untouched
local CDM_FIELDS = {
    Layout = "bar",         -- "bar" or "arch" (cooldowns/layout.lua)
    Orient = "across",      -- a bar's rows: "across" or "down"
    -- (2026-12-05, the user's) a bar's growth: "middle" (centred on its
    -- place), "right" (its left end held) or "left" (its right end held)
    Grows = "middle",
    PerRow = 0,             -- a bar's icons a row; 0, one row
    Span = 120,             -- an arch's sweep, in degrees
    Opens = "up",           -- an arch: "up" (its ends low) or "down"
    Order = "middle",       -- where its first spell stands: "middle", "start" or "finish"
    Gaps = false,           -- close ranks over a hidden icon (true for the buffs)
    Shape = "round",        -- "round", "rounded", "square" or "bare"
    Spacing = 4,            -- between icons
    CdSize = 1, CdPos = "center",               -- the cooldown's number: a scale (0, hidden), and where
    CountSize = 1, CountPos = "bottomright",    -- charges and stacks: the same
    -- (2026-12-05, the user's) the texts' colours (AARRGGBB), their outline
    -- ("OUTLINE", "THICKOUTLINE" or "SHADOW") and nudges in px
    CdColour = "ffffffff", CountColour = "ffffffff", Outline = "OUTLINE",
    CdX = 0, CdY = 0, CountX = 0, CountY = 0,
    -- (2026-12-05, the user's defaults: the line sweep, inverted, its edge,
    -- the flash, red and the throb at the end, no greying; Essential and
    -- Utility there only while cooling, below)
    Swipe = true, Desat = false, Range = true, Tips = true,
    -- (2026-12-05, the user's) a spell's icon there only while it cools down
    -- (Essential and Utility: the buffs' come and go already)
    OnlyCooling = false,
    -- (2026-12-05, the user's: the auras' Look) the sweep round ("radial")
    -- or a line down ("line"), over the time gone (Invert), its darkness,
    -- its edge, the flash as it ends; the number red and the icon throbbing
    -- in the last seconds
    Sweep = "line", Invert = true, Shade = 0.7, Edge = true, Flash = true, CdColor = true, Pulse = true,
    -- (its Visibility and Faded opacity gone, 2026-12-05, the user's: only
    -- Shared > Immersion Mode's Minimal OoC Mode fades it, at this pace)
    FadeTime = 0.25,
    X = 0, Y = 0,           -- moved from where it is drawn (movers.lua)
}
ns.CDM_FIELDS = CDM_FIELDS
for _, v in ipairs(ns.CDM_VIEWERS) do
    for field, value in pairs(CDM_FIELDS) do DEFAULTS["cdm" .. v[1] .. field] = value end
    DEFAULTS["cdm" .. v[1] .. "Size"] = v[4]
end
DEFAULTS.cdmBGaps = true
DEFAULTS.cdmEOnlyCooling = true
DEFAULTS.cdmUOnlyCooling = true
-- Minimal OoC Mode for the whole Cooldown Manager (Shared > Immersion Mode):
-- out of combat every viewer at cdmMinimalAlpha, back for what is ticked;
-- while on, it takes over from each viewer's Visibility (cooldowns/display.lua)
DEFAULTS.cdmMinimal, DEFAULTS.cdmMinimalAlpha = false, 0
DEFAULTS.cdmMinimalTarget, DEFAULTS.cdmMinimalHurt = false, false
DEFAULTS.cdmMinimalGroup, DEFAULTS.cdmMinimalMouse = false, true
-- Minimal OoC Mode for the party and raid boxes (Shared > Immersion Mode,
-- groups/box.lua): out of combat at groupMinimalAlpha, back for what is ticked
DEFAULTS.groupMinimal, DEFAULTS.groupMinimalAlpha = false, 0
-- (2026-11-27) the boxes' title strips in the mode: whole under the
-- pointer, else at this (the words always whole)
DEFAULTS.groupMinimalTitleAlpha = 0
DEFAULTS.groupMinimalHurt, DEFAULTS.groupMinimalMouse = true, true
-- The fourth viewer, the tracked bars (BuffBarCooldownViewer): a bar each,
-- so options of their own, keyed cdmT<field>. Size is a bar's height.
ns.CDM_BARS = { "T", "bars", Tr["Tracked bars"], 24 }
local CDM_BAR_FIELDS = {
    Grow = "up",            -- the next bar above the first ("up") or below ("down")
    Gaps = true,            -- close ranks over a bar not up
    Width = 220,            -- a bar's width, its icon in it
    Spacing = 4,            -- between bars
    Icon = "left",          -- the spell's icon: "left", "right" or "none"
    Shape = "round",        -- the icon's, as the other viewers': "round", "rounded", "square", "bare"
    NameSize = 1, TimeSize = 1, CountSize = 1,  -- the texts: a scale (0, hidden)
    -- (2026-12-05) their colours, outline and nudges, as the icons'
    NameColour = "fff2ead2", TimeColour = "fff2ead2", CountColour = "ffffffff", Outline = "OUTLINE",
    NameX = 0, NameY = 0, TimeX = 0, TimeY = 0,
    Tips = true,
    FadeTime = 0.25,
    X = 0, Y = 0,
}
ns.CDM_BAR_FIELDS = CDM_BAR_FIELDS
for field, value in pairs(CDM_BAR_FIELDS) do DEFAULTS["cdmT" .. field] = value end
DEFAULTS.cdmTSize = ns.CDM_BARS[4]
-- Utility at Essential's right: its default place, so Across reads from the
-- screen's middle for all three, as the mover shows it
DEFAULTS.cdmUX = 280
ns.DRAWER = { LEFT = 1, UP = 2 }
ns.METER_SESSION = { OVERALL = 0, CURRENT = 1 }     -- Enum.DamageMeterSessionType's values
ns.LOOT_WHO = { GROUP = 1, MINE = 2 }
-- What a meter list can show: the key saved, the name on the page. The
-- client's types for each are in meter.lua.
ns.METER_METRICS = {
    { "damage", Tr["Damage"] },
    { "healing", Tr["Healing"] },
    { "absorbs", Tr["Absorbs"] },
    { "interrupts", Tr["Interrupts"] },
    { "dispels", Tr["Dispels"] },
    { "taken", Tr["Damage taken"] },
    { "avoidable", Tr["Avoidable damage taken"] },
}
-- Item qualities, as the loot log's least-quality option offers them.
ns.LOOT_QUALITIES = { { 0, Tr["Poor"] }, { 1, Tr["Common"] }, { 2, Tr["Uncommon"] }, { 3, Tr["Rare"] }, { 4,
    Tr["Epic"] } }

-- Unbound's bars' shapes and places (bars/free.lua, movers.lua)
for n = 1, 8 do
    -- bars 4 to 8 upright, on the screen's edges (console/unbound.lua)
    DEFAULTS["bar" .. n .. "Slots"], DEFAULTS["bar" .. n .. "Rows"] = 12, n >= 4 and 12 or 1
    -- bar 1's buttons each in a socket on its plate, plate between them
    -- (2026-11-29, the user's "engraved")
    DEFAULTS["bar" .. n .. "Size"], DEFAULTS["bar" .. n .. "Gap"] = 36, n == 1 and 4 or 2
    DEFAULTS["bar" .. n .. "Scale"], DEFAULTS["bar" .. n .. "X"], DEFAULTS["bar" .. n .. "Y"] = 1, 0, 0
end
-- bar 1's gryphons at its ends (bars/free.lua)
DEFAULTS.bar1Gryphons = true

-- The built-in profiles. Each is a look the console starts from: what it
-- changes from DEFAULTS. The art the Reticule draws is
-- console/light_profile.lua; this is only what it means for the options.
-- Reticule is the default; Arena is the round medallion console. Their ids
-- were "light" and "default" until 0.44 (Migrate renames them).
local PROFILES = {
    arena = {},
    reticule = { rows = 3 },
    -- (2026-11-27) nothing docked: the frames and bars each on their own,
    -- moved in Edit Mode (console/unbound.lua); the minimap in its corner
    -- (2026-11-30, the user's) its player and target with the buffs on top,
    -- from the outer end inward, and the debuffs large outside, as tall as
    -- the window, running outward (editor.lua)
    unbound = {
        editUnit = { buffs = { h = "outer", v = "top", ph = "outer", pv = "bottom", y = 5, grow = "inner", size = 24 },
            mine = { out = true, size = 38 } } },
}
-- Arena is set aside (2026-11-17): not chosen, and an install on it moved to
-- the Reticule once (Migrate), each character's bars with it at its next
-- login (bars/skills.lua). MedalUI_ArenaOpen (the harness's, testing the
-- console as it stands) lets it through.
local WIP = { arena = true }
local function Open(profile) return not WIP[profile] or MedalUI_ArenaOpen == true end
ns.ProfileOpen = Open
ns.PROFILE_NAMES = {
    { "reticule", Tr["Reticule (default)"], Tr["Flush-top player/target wings, dynamic square minimap / 2x5 Bar 7 bay, "
        .. "split Action Bars 2 & 3, and party frames in a row under the console."] },
    -- set aside till its redesign after 1.0: shown, dimmed, not chosen (WIP)
    { "arena", Tr["Arena (WIP)"], Tr["The classic round medallion console with integrated party wings, and a large "
        .. "player and target. Out of date, and to be redesigned after 1.0, so it cannot be chosen."],
        wip = not Open("arena") or nil },
    { "unbound", Tr["Unbound"], Tr["No console: the player and target frames, up to eight action bars, the cast "
        .. "bar, the class resource and the experience bar each stand on their own, moved in Edit Mode. The "
        .. "minimap stays in its corner."] },
}
-- the ids the profiles had, and what they are now
local OLD_IDS = { default = "arena", light = "reticule" }

-- The options are layered: DEFAULTS, then the chosen profile, then the
-- player's own choices on top. Only a choice that differs from the profile
-- is saved.
--
-- What shapes the console (every page under Console but the Overhead; under
-- Unit Frames the player's and target's auras; the editor's player and
-- target) is remembered per profile, in MedalUIDB.profiles[name]:
-- each profile keeps its own choices, so a switch brings back the ones made
-- on the profile switched to. Everything else (the overhead and its bosses,
-- the group frames, the chat, the side panel, the bags, where windows were
-- left, the party preview) has nothing to do with the console and is one
-- set, MedalUIDB.global.
-- Reset profile clears the current profile's choices and nothing else.
local PER_PROFILE = {}
-- the overhead's: shared by every profile since 2026-11-15 (Migrate moves
-- what a profile held)
local OVERHEAD_KEYS = {
    "overhead", "overheadScale", "overheadX", "overheadY", "overheadEdge", "overheadAlpha", "overheadFadeIn",
        "overheadFadeOut",
    "topPet", "topPetMood", "topFocus", "topToT", "topPetBar", "topStances", "topTotems", "overheadFlyoutTips",
    "detachPet", "detachFocus", "detachToT", "detachPetX", "detachPetY", "detachFocusX", "detachFocusY",
    "detachToTX", "detachToTY",
}
ns.OVERHEAD_KEYS = OVERHEAD_KEYS
for _, key in ipairs({
    "actionBar", "rows", "bareIcons", "artColor", "hideEmpty", "barLowRow", "barCastOver", "barCastTint",
        "barCastSpent",
    "barStackBuffs", "barStackCustom", "barStackCustomMax", "barSwingUnder", "barKeepInInstance", "barEmptySweep",
        "barStackHideCdm", "barStackMuted", "barSpareFood", "barSpareQuest",
    "barSpareFlight", "barSpareWeapon", "barSparePet", "barSpareAmmo", "visibility", "barFade", "barFadeAlpha",
        "extraVisibility", "drawer",
    "hotkeySize", "cooldownText", "cooldownTextSize", "cooldownSwipe", "cooldownSweep", "cooldownEdge",
    "cooldownBling", "consoleScale", "consoleX", "consoleY",
    "playerScale", "playerX", "playerY", "targetScale", "targetX", "targetY", "castScale", "castX", "castY",
    "powerScale", "powerX", "powerY", "xpScale", "xpX", "xpY",
    "minimapScale", "minimapX", "minimapY", "minimapAreaTime", "minimapMoverHover",
    "consoleFade", "consoleShowCombat", "consoleShowTarget", "consoleShowHurt", "consoleShowGroup",
    "consoleShowMouse", "consoleAlpha", "consoleFadedAlpha", "consoleFadeIn", "consoleFadeOut",
    "consoleMinimal", "consoleMinimalUnits", "consoleMinimalRest", "consoleMinimalRegen", "consoleMinimalTarget",
    "consoleMinimalHurt", "consoleMinimalGroup", "consoleMinimalMouse",
    "auraGlow", "auraThreat", "auraCC", "auraBuffs", "auraBoss",
    "auraDebuffs",
    "editUnit", "unitCast",
    "xpCast", "repCast",
    "cdmMinimal", "cdmMinimalAlpha", "cdmMinimalTarget", "cdmMinimalHurt", "cdmMinimalGroup", "cdmMinimalMouse",
    "groupMinimal", "groupMinimalAlpha", "groupMinimalTitleAlpha", "groupMinimalHurt", "groupMinimalMouse",
}) do PER_PROFILE[key] = true end
-- the Cooldown Manager's viewers: placed and dressed per profile, as the console is
for key in pairs(DEFAULTS) do
    if key:match("^cdm[EUBT]%u") then PER_PROFILE[key] = true end
    -- Unbound's bars
    if key:match("^bar%d%u") and not key:match("Paging") then PER_PROFILE[key] = true end
end
ns.PER_PROFILE = PER_PROFILE
-- (2026-12-07, the user's) Console > Cast Bars: one set for every profile
-- (MedalUIDB.global), unless the profile in use keeps its own (castOwn, per
-- profile: then its own, MedalUIDB.profiles[name]). A profile's own stay
-- in it while it follows the shared ones, and come back as it opts in; a
-- profile with none starts from the shared ones (SetOption's castOwn).
local CAST_KEYS = {
    "barLowRow", "barCastOver", "barCastTint", "barCastSpent", "barStackBuffs", "barStackCustom",
    "barStackCustomMax", "barSwingUnder", "barKeepInInstance", "barEmptySweep", "barStackHideCdm", "barStackMuted",
        "barSpareFood", "barSpareQuest", "barSpareFlight",
    "barSpareWeapon", "barSparePet", "barSpareAmmo", "xpCast", "repCast", "unitCast",
}
local CAST = {}
for _, key in ipairs(CAST_KEYS) do CAST[key] = true end
ns.CAST_KEYS = CAST_KEYS
PER_PROFILE.castOwn = true

-- Paging (bars/paging.lua) is the class's: its forms, stances and stealth
-- are, so every character of a class shares it, still per profile, in
-- MedalUIDB.classes[class][profile]. A class's first look at a profile
-- starts from what the profile held, where paging was kept until 2026-11-19.
local PER_CLASS = {}
for _, key in ipairs({ "bar1Paging", "bar1PagingCustom", "row2Paging", "row2PagingCustom", "row3Paging",
    "row3PagingCustom", "bar4Paging", "bar4PagingCustom", "bar5Paging", "bar5PagingCustom", "bar6Paging",
    "bar6PagingCustom", "bar7Paging", "bar7PagingCustom", "bar8Paging", "bar8PagingCustom", "gridPaging",
        "gridPagingCustom", "gridPageFlying", "gridPageForm1", "gridPageForm2",
    "gridPageForm3", "gridPageStealth" }) do PER_CLASS[key] = true end
ns.PER_CLASS = PER_CLASS

-- Options many frames have, one value for them all (Settings > Shared):
-- a frame's option the player has not set is the shared one; one set is
-- the frame's own, and wins. Set back to the shared value, it follows it
-- again (a choice equal to its base is not saved). Each family's defaults
-- are the same, so the shared value changes nothing until it is changed
-- (but a loose family's, below: its pieces' own defaults until it is set).
local SHARED = {
    moverHover = { "minimapMoverHover", "partyMoverHover", "raidMoverHover", "bgMoverHover",
        "bossMoverHover", "arenaMoverHover" },
    rangeFade = { "partyRange", "raidRange", "bgRange" },
    sharedGlow = { "auraGlow", "partyGlow", "raidGlow", "bgGlow" },
    sharedThreat = { "auraThreat", "partyThreat", "raidThreat", "bgThreat" },
    sharedCC = { "auraCC", "partyCC", "raidCC", "bgCC", "arenaCC" },
    sharedBuffs = { "auraBuffs", "partyBuffs", "raidBuffs", "bgBuffs" },
    sharedDebuffs = { "auraDebuffs", "partyDebuffs", "raidDebuffs", "bgDebuffs", "bossMine", "arenaMine" },
    sharedBoss = { "auraBoss", "partyBoss", "raidBoss" },
}
-- (2026-11-30) Settings > Shared > Auras, Look: how an aura icon on the
-- unit frames looks, piece by piece (console/auras.lua's StyleIcon): the
-- rows' icons, the crowd control and the boss debuff in the middle. Each
-- part has a shared value (look<Part>) and a piece's own (look<Piece><Part>).
-- A loose family (SHARED_LOOSE): its pieces start apart, each as it was
-- drawn before, and follow the shared value only once it is set.
ns.LOOK_PIECES = { { "row", "Row" }, { "cc", "CC" }, { "boss", "Boss" } }
-- part, the shared default, the pieces' own (nil: the shared one's), the
-- piece that has none
ns.LOOK_PARTS = {
    -- (the countdown, whether it shows, its place and size, is each
    -- frame's, in the unit-frame editor; 2026-12-01, the user's)
    { "CdColor", false },                           -- red in the last seconds
    { "Sweep", "radial" },                          -- the shade's sweep: round, or a line down
    { "Invert", false },                            -- the shade over the time gone
    { "Shade", 0.75, { 0.6, 0.75, 0.75 } },         -- the shade's darkness
    { "Edge", true, { false, true, true } },        -- the sweep's bright edge
    { "Flash", true },                              -- the flash as it ends
    { "Pulse", false, nil, "row" },                 -- throbs in the last seconds
}
local SHARED_LOOSE = {}
for _, part in ipairs(ns.LOOK_PARTS) do
    local shared = "look" .. part[1]
    DEFAULTS[shared] = part[2]
    SHARED_LOOSE[shared] = true
    local keys = {}
    for i, piece in ipairs(ns.LOOK_PIECES) do
        if piece[1] ~= part[4] then
            local key = "look" .. piece[2] .. part[1]
            local own = part[3] and part[3][i]
            if own == nil then own = part[2] end
            DEFAULTS[key] = own
            table.insert(keys, key)
        end
    end
    SHARED[shared] = keys
end
ns.SHARED_LOOSE = SHARED_LOOSE

local SHARED_OF = {}
for shared, keys in pairs(SHARED) do
    for _, key in ipairs(keys) do SHARED_OF[key] = shared end
end
ns.SHARED = SHARED
-- The shared option a frame's option follows, or nil.
function ns.SharedOf(key) return SHARED_OF[key] end

local function Profile()
    local p = MedalUIDB and MedalUIDB.consoleProfile
    return PROFILES[p] and Open(p) and p or "reticule"
end

-- The class's own options for the profile in use (PER_CLASS), made from
-- the profile's the first time.
local function ClassStore(profile)
    local class = UnitClass and select(2, UnitClass("player"))
    if not class then return nil end
    MedalUIDB.classes = MedalUIDB.classes or {}
    local byClass = MedalUIDB.classes[class] or {}
    MedalUIDB.classes[class] = byClass
    profile = profile or Profile()
    local t = byClass[profile]
    if not t then
        t = {}
        local old = MedalUIDB.profiles[profile] or {}
        for key in pairs(PER_CLASS) do t[key] = old[key] end
        byClass[profile] = t
    end
    return t
end

-- Where the player's choice for an option is kept.
local function Store(key)
    if CAST[key] then
        local mine = MedalUIDB.profiles[Profile()]
        if mine.castOwn then return mine end
        return MedalUIDB.global
    end
    if PER_CLASS[key] then
        local t = ClassStore()
        if t then return t end
    end
    if PER_PROFILE[key] or PER_CLASS[key] then return MedalUIDB.profiles[Profile()] end
    return MedalUIDB.global
end

-- What an option is when the player has not chosen: the profile's, else
-- the shared option's it follows (as chosen), else DEFAULTS.
local function Base(key)
    local v = PROFILES[Profile()][key]
    local shared = v == nil and SHARED_OF[key]
    if shared then
        v = MedalUIDB and MedalUIDB.global and MedalUIDB.global[shared]
        -- (a loose family's piece: its own default, until the shared is set)
        if v == nil and not SHARED_LOOSE[shared] then v = Base(shared) end
    end
    if v == nil then v = DEFAULTS[key] end
    return v
end

-- Whether the player chose this option (a frame's own, over a shared one).
function ns.OptionOwn(key)
    return MedalUIDB ~= nil and MedalUIDB.global ~= nil and Store(key)[key] ~= nil
end

-- ns.db reads through the layers and writes the player's choices; it holds
-- nothing itself. Defaults only until ADDON_LOADED, before the saved table.
ns.db = {}
for k, v in pairs(DEFAULTS) do ns.db[k] = v end
local layered = setmetatable({}, {
    __index = function(_, key)
        if key == "consoleProfile" then return Profile() end
        local v = Store(key)[key]
        if v == nil then v = Base(key) end
        return v
    end,
    __newindex = function(_, key, value)
        if key == "consoleProfile" then
            MedalUIDB.consoleProfile = value
        elseif value == Base(key) and not SHARED_LOOSE[key] then
            -- (a loose family's shared value, once set, stays set: its
            -- pieces follow it, not their own defaults, from then on)
            Store(key)[key] = nil
        else
            Store(key)[key] = value
        end
    end,
})

-- ns.OnSetting(key, fn): fn(value) whenever the player changes that option.
-- ns.OnAnySetting(fn): fn(key, value) after any option changes (the
-- settings window, to show it).
local watchers, anyWatchers = {}, {}
function ns.OnSetting(key, fn)
    watchers[key] = watchers[key] or {}
    table.insert(watchers[key], fn)
end
function ns.OnAnySetting(fn)
    table.insert(anyWatchers, fn)
end
local function Changed(key, value)
    ns.db[key] = value
    for _, fn in ipairs(watchers[key] or {}) do fn(value) end
    for _, fn in ipairs(anyWatchers) do fn(key, value) end
end

-- What an option is when the player has not chosen one (the window's tips).
ns.OptionBase = Base
-- What an option is before any profile or choice (the harness's check that
-- a shared option starts where its frames' did).
function ns.OptionDefault(key) return DEFAULTS[key] end

local SwitchProfile
local Relayer                   -- (below; SetOption's castOwn moves a layer)
local reloadAsked               -- a switch in combat: its reload asked for when combat ends

-- ns.SetOption(key, value): an option changed, by the settings window or by
-- MedalUI's own controls (the side panel's column buttons). Choosing the
-- profile switches to it.
function ns.SetOption(key, value)
    if key == "consoleProfile" then
        if not Open(value) then return end      -- set aside: not chosen, nothing told
        SwitchProfile(value)
    end
    -- the Cast Bars options' layer moved: every one that changed told
    if key == "castOwn" then
        Relayer(function()
            local mine = MedalUIDB.profiles[Profile()]
            if value and not mine.castOwn then
                -- none of its own yet (never kept, nor any left from before
                -- they were shared): it starts from every profile's; once
                -- kept, its own stay its own (a default among them unsaved)
                local any = mine.castKept == true
                for _, k in ipairs(CAST_KEYS) do if mine[k] ~= nil then any = true end end
                if not any then
                    for _, k in ipairs(CAST_KEYS) do mine[k] = MedalUIDB.global[k] end
                end
                mine.castKept = true
            end
            mine.castOwn = value and true or nil
        end)
        return
    end
    -- a shared option: the frames that follow it hear their change too
    local followers, before = SHARED[key], {}
    for _, k in ipairs(followers or {}) do before[k] = ns.db[k] end
    Changed(key, value)
    for _, k in ipairs(followers or {}) do
        local now = ns.db[k]
        if now ~= before[k] then Changed(k, now) end
    end
end

-- Run change(), which moves layers under the options, then tell the modules
-- (and the window) about every option whose value it moved.
function Relayer(change)
    local before = {}
    for key in pairs(DEFAULTS) do before[key] = ns.db[key] end
    change()
    for key in pairs(DEFAULTS) do
        local now = ns.db[key]
        -- the profile's own setting reports itself, as any setting does
        if now ~= before[key] and key ~= "consoleProfile" then Changed(key, now) end
    end
end

-- Switching profile brings back that profile's own choices; the global
-- options stay as they are.
function SwitchProfile(profile)
    if not PROFILES[profile] or not Open(profile) or profile == Profile() then return end
    -- and its own skills on the bars (bars/skills.lua), and keys on them
    -- (keybind.lua)
    if ns.SwitchSkills then ns.SwitchSkills(Profile(), profile) end
    if ns.SwitchKeys then ns.SwitchKeys(Profile(), profile) end
    Relayer(function() MedalUIDB.consoleProfile = profile end)
    -- a console is built at load (ns.ApplyLightProfile): the switch ends by
    -- asking for a reload, once its skills and keys are on the bars. It asks,
    -- never reloads: ReloadUI from the option's own click is blocked as a
    -- protected call (ADDON_ACTION_BLOCKED, seen in game), while the dialog's
    -- Reload button is a click of its own. In combat the skills and keys
    -- wait for it to end, and the asking waits with them.
    if not InCombatLockdown() then
        StaticPopup_Show("MEDALUI_PROFILE_RELOAD")
        return
    end
    if reloadAsked then return end      -- asked once, after the last of them
    reloadAsked = true
    ns.OutOfCombat(function()
        reloadAsked = nil
        StaticPopup_Show("MEDALUI_PROFILE_RELOAD")
    end)
end

-- Reset profile: the current profile's options back to its own.
function ns.ResetProfile()
    Relayer(function()
        wipe(MedalUIDB.profiles[Profile()])
        -- this class's paging on it too
        local t = ClassStore()
        if t then wipe(t) end
    end)
end

-- The setup wizard's answers (options/setup.lua), written in one go: the
-- console first, so what is kept per profile lands in the profile chosen
-- (Store reads the one saved, and a switch saves it at once, then asks for
-- the reload); then each other answer through SetOption, so the parts hear
-- it. A console that cannot be chosen is refused as on Profiles, and the
-- console's Minimal OoC Mode is the Reticule's only.
--   answers = { console = id, immersion = { [key] = on } }
ns.SETUP_IMMERSION = { "consoleMinimal", "chatImmersion", "sideImmersion", "groupMinimal", "cdmMinimal" }
function ns.ApplySetup(answers)
    if answers.console and answers.console ~= Profile() then ns.SetOption("consoleProfile", answers.console) end
    for _, key in ipairs(ns.SETUP_IMMERSION) do
        local on = answers.immersion and answers.immersion[key]
        if on ~= nil and (key ~= "consoleMinimal" or Profile() == "reticule") then ns.SetOption(key, on) end
    end
    ns.SetupDone()
end
-- This character has been through setup (finished, skipped or closed): it
-- is not offered again at login; /mui setup still opens it.
function ns.SetupDone()
    MedalUICharDB = MedalUICharDB or {}
    MedalUICharDB.setup = "done"
end
-- Whether the wizard is owed at this login: a character new to MedalUI
-- (no saved table of its own when the addon loaded), not yet through it.
-- One that existed before the wizard counts as set up.
function ns.SetupOwed()
    return ns.setupFresh == true and not (MedalUICharDB and MedalUICharDB.setup)
end

-- A saved table from before profiles is flat, every option at the top with
-- the defaults filled in. Its console options become the choices of the
-- profile it was on (the other profile starts as it is drawn), the rest the
-- global ones; only what differs from the profile is kept, and anything
-- unknown is left where it is.
-- A table keyed by profile id, its old ids renamed: an entry already under
-- the new id wins; the old one goes either way.
local function RenameIds(t)
    if type(t) ~= "table" then return end
    for old, new in pairs(OLD_IDS) do
        if t[old] ~= nil then
            if t[new] == nil then t[new] = t[old] end
            t[old] = nil
        end
    end
end

-- The group frames' options by their names before 2026-11-24 (Migrate's
-- groupKeys): the Party, Raid, boss and arena frames became group frames.
local GROUP_KEYS = {
    partyWidgetRange = "partyRange", partyWidgetGlow = "partyGlow", partyWidgetThreat = "partyThreat",
    partyWidgetCC = "partyCC", partyWidgetBuffs = "partyBuffs", partyWidgetDebuffs = "partyDebuffs",
    partyWidgetBoss = "partyBoss", partyWidgetPlayer = "partyPlayer", partyWidgetMoverHover = "partyMoverHover",
    partyWidgetPoint = "partyPoint", raidWidgetPoint = "raidPoint", bossWidgetPoint = "bossPoint",
    arenaWidgetPoint = "arenaPoint", bossWidgetMine = "bossMine", editPartyWidget = "editParty",
}

local function Migrate(fresh)
    local db = MedalUIDB
    db.global = db.global or {}
    db.profiles = db.profiles or {}
    -- the profiles' ids, renamed wherever they key something: the options
    -- per profile, the keys (the account's binding set here, a character's
    -- in MedalUICharDB, with the character's skills on the bars, migrated
    -- as each character logs in), and the profile chosen
    RenameIds(db.profiles)
    RenameIds(db.keys)
    if type(MedalUICharDB) == "table" then
        RenameIds(MedalUICharDB.layouts)
        RenameIds(MedalUICharDB.keys)
    end
    db.consoleProfile = OLD_IDS[db.consoleProfile] or db.consoleProfile
    -- an install that never chose was on the medallion, the default until
    -- 0.44: it stays there; a new one starts on the Reticule
    if not fresh and db.consoleProfile == nil then db.consoleProfile = "arena" end
    -- one set aside: the Reticule (its options, skills and keys, as a switch
    -- brings them); each character's bars follow at its login (arenaLeft)
    if db.consoleProfile and not Open(db.consoleProfile) then
        db.consoleProfile = "reticule"
        db.arenaLeft = true
    end
    for name in pairs(PROFILES) do db.profiles[name] = db.profiles[name] or {} end
    local stores = { db }
    for name in pairs(PROFILES) do table.insert(stores, db.profiles[name]) end
    -- (the party layout, Vertical, Horizontal or Widget, then Console or
    -- Widget, is gone: see groupKeys at the end)
    -- the overhead's Boss frames checkbox (topBoss), then its Boss frames
    -- choice, are gone with its boss deck: see the end
    for _, store in ipairs(stores) do store.topBoss = nil end
    -- the windows' details are always open now: their folds forgotten; and
    -- the spellbook lists a spell's ranks under it, folded, not all at once;
    -- (2026-12-08) the settings sections fold by default, the open ones kept
    -- (optionsOpen): the old list of folded ones says nothing of them
    -- (2026-12-11) the Roll window's Close when decided, gone with it: its cards leave as they are chosen
    local gone = { "bankDetails", "characterDetails", "spellbookDetails", "spellbookAllRanks", "optionsFolded",
        "rollsAutoClose", "rollsCloseAfter", "rollsFolded" }
    for _, store in ipairs(stores) do
        for _, key in ipairs(gone) do store[key] = nil end
    end
    if db.global then
        for _, key in ipairs(gone) do db.global[key] = nil end
    end
    -- Keep every spell on its highest rank (a checkbox) became Top rank:
    -- Every spell, Only those marked or None
    for _, store in ipairs({ db, db.global }) do
        if store.spellbookUpRankAll == true and store.spellbookUpRank == nil then store.spellbookUpRank = "all" end
        store.spellbookUpRankAll = nil
    end
    for name in pairs(PROFILES) do db.profiles[name].spellbookUpRankAll = nil end
    for key in pairs(DEFAULTS) do
        local v = db[key]
        if key ~= "consoleProfile" and v ~= nil then
            if v ~= Base(key) then Store(key)[key] = v end
            db[key] = nil
        end
    end
    -- the docked game menu's This session became the clock's line: hidden,
    -- the clock is
    local hid = db.global.gameMenuHidden
    if type(hid) == "table" and hid.session ~= nil then
        if hid.clock == nil then hid.clock = hid.session end
        hid.session = nil
    end
    -- The group frames became shared by every profile, the console's party staying
    -- per profile. A group frame's place, kept per profile until then, comes from
    -- the profile in use; the group frames' own options start from what the party
    -- (and Your debuffs, the boss's) had there, which was theirs until then.
    -- Once: an option set back to its default is not saved, and must not be
    -- copied again. (The names then: groupKeys, below, renames them.)
    if not db.widgetsShared then
        local here = db.profiles[Profile()]
        for _, key in ipairs({ "partyWidgetPoint", "raidWidgetPoint", "bossWidgetPoint", "arenaWidgetPoint" }) do
            if db.global[key] == nil then db.global[key] = here[key] end
            for name in pairs(PROFILES) do db.profiles[name][key] = nil end
        end
        local from = {
            partyWidgetRange = "partyRange", partyWidgetGlow = "auraGlow",
            partyWidgetCC = "auraCC", partyWidgetBuffs = "auraBuffs", partyWidgetBoss = "auraBoss",
            raidRange = "partyRange", bgRange = "partyRange", bossWidgetMine = "bossMine",
        }
        for key, src in pairs(from) do
            if db.global[key] == nil then db.global[key] = here[src] end
        end
        db.widgetsShared = true
    end
    -- The overhead became shared by every profile (2026-11-15): its options,
    -- its frames' places and its bosses', kept per profile until then, come
    -- from the profile in use. Once, as the group frames' move was.
    if not db.overheadShared then
        local here = db.profiles[Profile()]
        for _, key in ipairs(OVERHEAD_KEYS) do
            if db.global[key] == nil then db.global[key] = here[key] end
            for name in pairs(PROFILES) do db.profiles[name][key] = nil end
        end
        db.overheadShared = true
    end
    -- The overhead's boss deck is gone (2026-11-23): bosses are the Boss
    -- frames' alone, so where they showed (bossFrames) and your debuffs on
    -- the overhead's (bossMine) go; after the moves above read them. Once:
    -- bossMine is the Boss frames' own since groupKeys, below.
    if not db.bossDeckGone then
        for _, store in ipairs({ db, db.global }) do store.bossFrames, store.bossMine = nil, nil end
        for name in pairs(PROFILES) do db.profiles[name].bossFrames, db.profiles[name].bossMine = nil, nil end
        db.bossDeckGone = true
    end
    -- The party is always in its box (2026-11-24): the console's party, its
    -- layout choice and its pets are gone, and the group frames' options
    -- lose "Widget" from their names. Once, after the moves above, which
    -- write the old names: the console's party options go from every
    -- profile (and from the global store, where a stray would pass for the
    -- new one), then each old name's value moves to its new one.
    if not db.groupKeys then
        local console = { "partyLayout", "partyPets", "partyRange", "editParty" }
        for _, store in ipairs(stores) do
            for _, key in ipairs(console) do store[key] = nil end
        end
        for _, key in ipairs(console) do db.global[key] = nil end
        for old, new in pairs(GROUP_KEYS) do
            if db.global[old] ~= nil then db.global[new] = db.global[old] end
            db.global[old] = nil
        end
        db.groupKeys = true
    end
    -- (2026-12-12) the overhead's default edge became the bottom: an
    -- install that moved it keeps it hanging from the top (its offset is
    -- from there), once; an unmoved one takes the new default
    if not db.overheadEdgeSet then
        if db.global.overheadEdge == nil and ((tonumber(db.global.overheadY) or 0) ~= 0
            or (tonumber(db.global.overheadX) or 0) ~= 0) then
            db.global.overheadEdge = "top"
        end
        db.overheadEdgeSet = true
    end
    -- (2026-12-01) the minimap no longer moves: its key's keys let go, once
    -- (keybind.lua), and its switching's options gone from each profile
    if not db.minimapFixed then
        for _, p in pairs(db.profiles or {}) do
            if type(p) == "table" then
                for _, k in ipairs({ "minimapAuto", "minimapAutoCombat", "minimapAutoTarget", "minimapAutoSkyriding",
                    "minimapStart" }) do p[k] = nil end
            end
        end
        db.minimapCornerStart, db.minimapFixed = nil, true
    end
    -- (2026-12-07) Cast Bars became every profile's: the profile in use's
    -- choices are the shared ones, once; the others' stay in them, theirs
    -- again should they keep their own (castOwn)
    if not db.castShared then
        local here = db.profiles[Profile()] or {}
        for _, key in ipairs(CAST_KEYS) do
            if db.global[key] == nil then db.global[key] = here[key] end
        end
        db.castShared = true
    end
end

-- "ffRRGGBB" -> r, g, b in 0..1, white for anything unreadable.
function ns.HexColor(hex)
    local r, g, b = tostring(hex):match("^%x%x(%x%x)(%x%x)(%x%x)$")
    if not r then return 1, 1, 1 end
    return tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255
end

-- Only a key is added: assigning StaticPopupDialogs itself would taint it.
StaticPopupDialogs.MEDALUI_PROFILE_RELOAD = {
    text = Tr["Reload to finish switching console profile?\n\n"
        .. "Its skills and keys are on the bars; its console is built as the interface loads."],
    button1 = Tr["Reload"],
    button2 = Tr["Later"],
    OnAccept = function() ReloadUI() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}
StaticPopupDialogs.MEDALUI_RESET_PROFILE = {
    text = Tr["Put this console profile's options back to its own?\n\n"
        .. "Options that take effect after a reload need one."],
    button1 = OKAY or Tr["Okay"],
    button2 = CANCEL or Tr["Cancel"],
    OnAccept = function() ns.ResetProfile() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

-- The conditional editor: the bar's conditional in use, in a text box.
-- Saving one picks Custom; saving it empty, or cancelling a Custom that has
-- none, goes back to the bar's default.
local function PagingBox(dialog)
    return dialog.editBox or dialog.EditBox or (dialog.GetEditBox and dialog:GetEditBox())
end
local function SavePaging(dialog, bar)
    local text = (PagingBox(dialog):GetText() or ""):match("^%s*(.-)%s*$")
    ns.SetOption(bar.key .. "Custom", text)
    ns.SetOption(bar.key, text ~= "" and "custom" or "default")
end
StaticPopupDialogs.MEDALUI_PAGING = {
    text = Tr["%s: the page, by macro conditional"],
    button1 = SAVE or Tr["Save"],
    button2 = CANCEL or Tr["Cancel"],
    hasEditBox = true,
    editBoxWidth = 420,
    OnShow = function(self, bar)
        local box = PagingBox(self)
        box:SetText(ns.PagingStart(bar.key))
        box:HighlightText()
    end,
    OnAccept = function(self, bar) SavePaging(self, bar) end,
    OnCancel = function(_, bar)
        if ns.db[bar.key] == "custom" and not tostring(ns.db[bar.key .. "Custom"]):match("%S") then
            ns.SetOption(bar.key, "default")
        end
    end,
    EditBoxOnEnterPressed = function(self, bar)
        local dialog = self:GetParent()
        SavePaging(dialog, bar)
        dialog:Hide()
    end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}
function ns.EditPaging(bar)
    StaticPopup_Show("MEDALUI_PAGING", bar.name, nil, bar)
end

ns.On("ADDON_LOADED", function(_, name)
    if name ~= addonName then return end
    local fresh = MedalUIDB == nil
    -- a character with nothing saved yet: new, so the setup wizard is owed
    ns.setupFresh = MedalUICharDB == nil
    MedalUIDB = MedalUIDB or {}
    Migrate(fresh)
    ns.db = layered
    ns.SettleFace(ns.db.medaluiFace)
    ns.SettleTextScale()
    ns.ApplyTheme()
    -- the console built, until the next reload: a switch asks for one, and
    -- the settings window describes this one until it is
    ns.consoleBuilt = ns.db.consoleProfile
    -- Unbound is the Reticule's frames and bars, each taken off the console
    -- (console/unbound.lua)
    ns.unbound = ns.consoleBuilt == "unbound"
    if (ns.consoleBuilt == "reticule" or ns.unbound) and ns.ApplyLightProfile then
        ns.ApplyLightProfile()
        if ns.unbound and ns.Unbind then ns.Unbind() end
    end
end)

SLASH_MEDALUI1 = "/medalui"
SLASH_MEDALUI2 = "/mui"
SLASH_MDLUI1 = "/mdlui"

local KEYBIND = { kb = true, keybind = true, keybinds = true, bind = true, binds = true }
local EDITOR = { edit = true, editor = true, frames = true }
local MOVE = { move = true, movers = true, unlock = true }
-- fixes.lua: the known-issues dialog again
local FIX = { ["fix-issues"] = true, ["fix-issue"] = true, fix = true, fixes = true, issues = true }
local SETUP = { setup = true, wizard = true }

-- /mdlui <word>: the window on that page.
local PAGES = {
    [""] = "dashboard", dashboard = "dashboard", home = "dashboard", dash = "dashboard",
    modules = "modules", module = "modules", mods = "modules",
    console = "console/general", profile = "console/general", profiles = "console/general",
    position = "console/general", scale = "console/general", place = "console/general",
    layout = "console/general", unitlayout = "console/general",
    cast = "console/general", castbars = "console/general", casting = "console/general",
    minimap = "shared/minimap", map = "shared/minimap",
    paging = "console/paging", page = "console/paging", pages = "console/paging",
    bar = "console/bar", actionbar = "console/bar", bars = "console/bar",
    unit = "units/general", units = "units/general", unitframe = "units/general", unitframes = "units/general",
    uf = "units/general", party = "units/party", raid = "units/raid", bg = "units/battleground",
    battleground = "units/battleground", pvp = "units/battleground", boss = "units/boss", bosses = "units/boss",
    arena = "units/arena",
    overhead = "console/overhead", top = "console/overhead",
    chat = "chat",
    side = "side", meter = "side#side/meter", loot = "side#side/loot", auras = "side#side/auras",
    windows = "windows", window = "windows",
    bags = "windows#bags", bag = "windows#bags", inventory = "windows#bags", bank = "windows#bank",
    character = "windows#character", char = "windows#character",
    inspect = "windows#inspect",
    spellbook = "windows#spellbook", spells = "windows#spellbook", book = "windows#spellbook",
    talents = "windows#talents", talent = "windows#talents",
    professions = "windows#professions", profession = "windows#professions", prof = "windows#professions",
    craft = "windows#professions",
    quests = "quests", quest = "quests", tracker = "quests",
    tray = "tray", edge = "tray",
    questlog = "windows#questlog", log = "windows#questlog",
    lfg = "windows#lfg", who = "windows#lfg", group = "windows#lfg", finder = "windows#lfg",
    npc = "windows#npc", gossip = "windows#npc", vendor = "windows#npc", merchant = "windows#npc",
    tooltip = "tooltips", tooltips = "tooltips",
}

local function OpenSettings(arg)
    local raw = arg
    arg = tostring(arg or ""):lower():match("^%s*(%S*)")
    if (arg == "taint" or arg == "debug") and ns.TaintReport then
        ns.TaintReport()
        if arg == "debug" and ns.f1skin then ns.f1skin.Report() end
        return
    end
    -- /mdlui gather: what dual gathering sees (strips/gather.lua)
    if arg == "gather" and ns.gather then
        ns.gather.Report(tostring(raw or ""):lower():match("^%s*%S+%s+(%S+)"))
        return
    end
    -- /mdlui mouse: what holds a frame's clicks (diag.lua)
    if arg == "mouse" and ns.TouchReport then
        ns.TouchReport()
        return
    end
    -- /mdlui sweep: the long resource bar's empty sweep and sounds, traced
    if arg == "sweep" then
        ns.sweepTrace = not ns.sweepTrace
        print("|cffe0b84aMedalUI|r empty sweep trace " .. (ns.sweepTrace and "on" or "off"))
        return
    end
    -- /mdlui mapclick: what an Alt-click on the world map found (quests/source.lua)
    -- /mdlui cdtrace: the bar buttons' cooldown calls and the line (bars/buttons.lua)
    if arg == "cdtrace" then
        ns.cdTrace = not ns.cdTrace
        print("|cffe0b84aMedalUI|r cooldown trace " .. (ns.cdTrace and "on: cast a spell with a cooldown, in and "
            .. "out of combat, then /mdlui cdtrace again" or "off"))
        return
    end
    -- /mdlui dragtrace: why a game window will not move (tweaks.lua)
    if arg == "dragtrace" and ns.tweaks and ns.tweaks.Trace then
        ns.tweaks.Trace()
        return
    end
    if arg == "mapclick" then
        ns.mapClickTrace = not ns.mapClickTrace
        print("|cffe0b84aMedalUI|r map alt-click trace " .. (ns.mapClickTrace and "on" or "off"))
        return
    end
    -- /mdlui probe: what the client hands this addon of the auras
    if arg == "probe" and ns.AuraProbe then
        ns.AuraProbe()
        return
    end
    -- /mdlui questwhy <id or name>: why a quest is (not) one to take (quests/guide.lua)
    if arg == "questwhy" and ns.questGuide and ns.questGuide.Report then
        ns.questGuide.Report(tostring(raw or ""):match("^%s*%S+%s+(.-)%s*$"))
        return
    end
    -- /mdlui maptrace: what happens to the map's quest markers (quests/available.lua)
    if arg == "maptrace" and ns.mapQuests then
        ns.mapQuests.Trace()
        return
    end
    if arg == "lfgdump" and ns.lfgData then
        ns.lfgData.Dump()
        return
    end
    if FIX[arg] then
        if ns.FixIssues then ns.FixIssues() end
        return
    end
    -- options/setup.lua: the setup wizard again
    if SETUP[arg] then
        if ns.OpenSetup then ns.OpenSetup() end
        return
    end
    if KEYBIND[arg] then
        if ns.KeybindMode then ns.KeybindMode() end
        return
    end
    if EDITOR[arg] then
        if ns.OpenEditor then ns.OpenEditor() end
        return
    end
    -- the consoles' movers, as Edit Mode shows them (movers.lua); again hides them
    if MOVE[arg] then
        if ns.ShowConsoleMovers then ns.ShowConsoleMovers(not ns.ConsoleMoversShown()) end
        return
    end
    if ns.OpenOptions then ns.OpenOptions(PAGES[arg]) end
end

SlashCmdList.MEDALUI = OpenSettings
SlashCmdList.MDLUI = OpenSettings
