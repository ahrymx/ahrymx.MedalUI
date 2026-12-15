-- luacheck config for the WoW addons under WoW/Interface/AddOns.
std = "lua51"
max_line_length = 120
exclude_files = {
    -- third-party addons kept for reference only
    "WoW/Interface/AddOns/DynamicCam-2.21.5",
    "WoW/Interface/AddOns/FrameAnchorUIBuilder",
    "WoW/Interface/AddOns/WeakTextures",
    -- the offline harness defines the WoW globals it stubs
    "tools",
}
-- the generated ns.windows table and the event-handler signatures
unused_args = false
-- a local named as one further out (a row's own `list`, a loop's `w`) is
-- the house style; a second local of one name in one function is not
ignore = { "431", "432", "433" }

read_globals = {
    -- heal prediction's calculator (console/predict.lua)
    "CreateUnitHealPredictionCalculator", "UnitGetDetailedHealPrediction",
    -- an item's Ctrl-click (core.lua ns.ItemClick); a quest reward's link
    "DressUpLink", "GetQuestItemLink",
    -- the addon list's older globals, where C_AddOns lacks them (fixes.lua)
    "GetAddOnInfo", "GetAddOnEnableState", "IsAddOnLoaded", "DisableAddOn",
    -- the trainer's kind (Forever: a hunter's pet trainer, npc/trainer.lua)
    "C_Trainer",
    -- the professions book's toggle (its key, the micro button), hooked
    "ToggleProfessionsBook",
    "GetInspectSpecialization", "GetSpecializationInfoByID", "InspectFrame", "InspectUnit", "GetInspectHonorData",
    "InspectPaperDollFrame", "UnitHonorLevel", "GetNumTalentTabs", "GetTalentTabInfo", "UnitPVPRank", "GetPVPRankInfo",
    "C_PaperDollInfo", "GetInspectArenaData",
    -- the NPC windows (npc/): gossip, the quest pages, the vendor
    "AcceptQuest", "AcknowledgeAutoAcceptQuest", "BuyMerchantItem", "BuybackItem", "C_MerchantFrame",
    "CanGuildBankRepair", "CanMerchantRepair", "ChatEdit_GetActiveWindow", "CloseMerchant", "CloseQuest",
    "CompleteQuest", "DeclineQuest", "DressUpItemLink", "GetActiveQuestID", "GetActiveTitle", "GetAvailableQuestInfo",
    "GetAvailableTitle", "GetBuybackItemInfo", "GetBuybackItemLink", "GetGreetingText", "GetMerchantItemCostInfo",
    "GetMerchantItemCostItem", "GetMerchantItemInfo", "GetMerchantItemLink", "GetMerchantItemMaxStack",
    "GetMerchantNumItems", "GetNumActiveQuests", "GetNumAvailableQuests", "GetNumBuybackItems", "GetNumQuestChoices",
    "GetNumQuestItems", "GetNumQuestRewards", "GetObjectiveText", "GetProgressText", "GetQuestItemInfo",
    "GetQuestMoneyToGet", "GetQuestReward", "GetQuestText", "GetRepairAllCost", "GetRewardMoney", "GetRewardText",
    "GetQuestID", "ALT_KEY_TEXT", "CTRL_KEY_TEXT", "SHIFT_KEY_TEXT",
    "GetRewardXP", "GetTitleText", "IsQuestCompletable", "MERCHANT_HIGH_PRICE_COST", "RETRIEVING_ITEM_INFO", "QuestGetAutoAccept", "QuestInfoFrame",
    "QuestInfo_ShowRewards", "GetNumTrainerServices", "GetTrainerServiceInfo", "GetTrainerServiceCost",
    "NumTaxiNodes", "TaxiNodeName", "TaxiNodeGetType", "TaxiNodePosition", "TaxiNodeCost", "GetNumRoutes",
    "TaxiGetNodeSlot", "TaxiIsDirectFlight", "TakeTaxiNode", "CloseTaxiMap", "SetTaxiMap", "TaxiFrame",
    "ERR_TAXINOPATHS", "TAXINODEYOUAREHERE", "FLIGHT_MAP", "UIErrorsFrame",
    "SetTrainerServiceTypeFilter", "GetTrainerServiceLevelReq", "GetTrainerServiceSkillReq", "GetTrainerServiceItemLink",
    "GetTrainerServiceTypeFilter", "IsTradeskillTrainer", "GetTrainerServiceSkillLine", "GetMacroSpell",
    "GetMaxLevelForPlayerExpansion",
    "BankFrame", "C_Bank", "MerchantFrame",
    "MailFrame", "C_Mail", "GetInboxNumItems", "GetInboxHeaderInfo", "GetInboxText", "GetInboxItem",
    "TakeInboxItem", "TakeInboxMoney", "AutoLootMailItem", "ReturnInboxItem", "DeleteInboxItem",
    "InboxItemCanDelete", "GetSendMailItem", "GetSendMailPrice", "ClickSendMailItemButton", "ClearSendMail",
    "SetSendMailCOD", "SetSendMailMoney", "SendMail", "SetSendMailShowing", "CloseMail", "MAIL_REPLY_PREFIX",
    "ATTACHMENTS_MAX_RECEIVE", "ATTACHMENTS_MAX_SEND", "GetRealmName", "time", "CLASS_ICON_TCOORDS", "UnitRace", "GetGuildInfo", "UNKNOWN", "GetAutoCompleteResults", "AUTOCOMPLETE_LIST", "AUTOCOMPLETE_FLAG_ALL",
    "GetTrainerServiceNumAbilityReq", "GetTrainerServiceAbilityReq", "GetTrainerGreetingText", "GetTrainerServiceIcon",
    "GetTrainerServiceDescription", "CloseTrainer", "BuyTrainerService", "ExpandTrainerSkillLine",
    "RepairAllItems", "SelectActiveQuest", "SelectAvailableQuest",
    -- frames
    "UIParent", "Minimap", "MinimapCluster", "GameTooltip", "PaperDollItemsFrame", "PlayerFrame", "TargetFrame",
    "PartyFrame", "CompactPartyFrame", "MainMenuBar", "CastingBarFrame", "PlayerCastingBarFrame",
    "PetFrame", "FocusFrame", "BuffFrame", "DebuffFrame", "TemporaryEnchantFrame", "TargetFrameToT", "ShapeshiftBarFrame", "PetActionBarFrame",
    "MicroButtonAndBagsBar", "CharacterMicroButton", "MicroButtonPortrait", "MainMenuBarPerformanceBar",
    "MainMenuBarDownload", "MainMenuBarBackpackButton", "KeyRingButton",
    "MainMenuMicroButton_SetAlertsEnabled", "MainMenuMicroButton_ShowAlert", "MainMenuMicroButton_HideAlert",
    "MicroButtonPulse", "MicroButtonPulseStop", "HelpTip",
    "TalentMicroButtonAlert", "CollectionsMicroButtonAlert", "EJMicroButtonAlert",
    -- frames of the Edit Mode clients (Forever, retail)
    "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "StanceBar", "PetActionBar",
    "MicroMenu", "MicroMenuContainer", "BagsBar", "CharacterReagentBag0Slot", "ChatAlertFrame", "StatusTrackingBarManager",
    "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer", "IconIntroTracker",
    "EditModeManagerFrame", "C_EditMode", "EditModePresetLayoutManager", "EventRegistry", "nop",
    -- API
    "CreateFrame", "InCombatLockdown", "RegisterUnitWatch", "UnregisterUnitWatch", "RegisterStateDriver", "UnregisterStateDriver", "IsInGroup", "UnitAffectingCombat", "UnitThreatSituation",
    "UnitExists", "GetNumShapeshiftForms", "PetHasActionBar", "UnitName", "UnitClass", "UnitIsPlayer", "UnitIsConnected", "UnitIsDeadOrGhost", "UnitGUID", "UnitIsFriend", "UnitIsUnit",
    "UnitIsTapDenied", "UnitReaction", "UnitHealth", "UnitHealthMax", "UnitPower", "UnitPowerMax",
    "UnitPowerType", "UnitLevel", "UnitXP", "UnitXPMax", "GetXPExhaustion", "GetMaxPlayerLevel",
    "GetWatchedFactionInfo", "C_Reputation", "BreakUpLargeNumbers", "GameTooltip_Hide",
    "UnitFrame_OnEnter", "UnitFrame_OnLeave", "hooksecurefunc", "GetTime",
    "UnitHasIncomingResurrection", "UnitGroupRolesAssigned", "UnitIsGroupLeader", "C_TooltipInfo", "TOOLTIP_TALENT_NEXT_RANK", "NEXT_RANK_COLON", "CheckInteractDistance", "UnitInRange", "UnitIsVisible", "GetReadyCheckStatus",
    "GetActionCooldown", "HasAction", "IsUsableAction", "IsActionInRange", "UnitCanAttack", "MultiCastActionBarFrame", "MultiCastSummonSpellButton", "MultiCastRecallSpellButton",
    "MultiCastFlyoutFrame", "MultiCastFlyoutFrameCloseButton", "MultiCastFlyoutFrame_ToggleFlyout",
    "MultiCastFlyoutFrameOpenButton_Show", "MultiCastRecallSpellButton_Update", "ChangeMultiCastActionPage",
    "NUM_MULTI_CAST_BUTTONS_PER_PAGE", "NUM_MULTI_CAST_PAGES",
    "ActionButton_UpdateRangeIndicator", "UnitClassification", "GetCreatureDifficultyColor", "GetQuestDifficultyColor",
    "UnitCastingInfo", "CastingInfo", "GetTradeskillRepeatCount", "UnitChannelInfo", "ChannelInfo", "GetComboPoints",
    "SetPortraitTexture", "C_Container", "GetContainerNumSlots", "GetContainerNumFreeSlots",
    "ToggleAllBags", "OpenAllBags", "GetInventoryItemDurability", "GetInventoryItemLink", "ToggleCharacter",
    "GameTime_GetTime", "GameTime_GetLocalTime", "GameTime_GetGameTime", "LoadAddOn", "TimeManager_Toggle",
    "date", "LibStub", "C_Timer", "C_Spell", "GetSpellCharges", "GetSpellCooldown", "UnitInVehicle", "HasVehicleActionBar", "HasOverrideActionBar", "C_PlayerInfo", "IsMounted",
    "QueueStatusButton", "QueueStatusMinimapButton", "MiniMapLFGFrame", "MainMenuBarVehicleLeaveButton", "MainMenuBarVehicleLeaveButton_Update", "CanExitVehicle", "IsMouseButtonDown", "IsPossessBarVisible", "CancelPetPossess", "UnitOnTaxi", "PossessActionBar",
    -- the side panel's Zone tab (strips/zone.lua)
    "C_Minimap", "Menu", "MenuUtil", "MiniMapTrackingDropDown", "ToggleDropDownMenu", "DropDownList1", "ToggleWorldMap", "GetSubZoneText",
    -- the spells that dispel (console/auras.lua)
    "IsPlayerSpell", "IsSpellKnown", "ITEM_STARTS_QUEST",
    -- the player's role, the editor's canvas shows (options/canvas.lua)
    "GetSpecializationRole", "GetTalentGroupRole",
    "issecurevariable", "debugstack", "KEYRING", "KEYRING_CONTAINER", "GetKeyRingSize", "PutKeyInKeyRing", "GetMouseFoci", "GetMouseFocus", "GetNumBindings", "GetBinding", "C_CVar", "C_AddOns",
    -- the Edit Mode clients' API: secret values, curves, duration objects
    "issecretvalue", "AnchorUtil", "issecrettable", "canaccesstable", "geterrorhandler", "GetBuildInfo", "C_ActionBar", "C_CurveUtil", "CurveConstants", "Enum", "UnitHealthPercent", "UnitPowerPercent",
    "UnitCastingDuration", "UnitChannelDuration", "ActionButton_UpdateCooldownNumberHidden",
    -- the chat (strips/chat.lua) and the player's buffs (strips/buffs.lua)
    "ChatFrame1", "ChatFrame2", "ItemRefTooltip", "SetItemRef", "IsVoiceTranscription", "GetChatWindowInfo", "CHAT_FRAMES", "CHAT_FRAME_TEXTURES", "NUM_CHAT_WINDOWS", "GENERAL_CHAT_DOCK",
    "FCFDock_GetSelectedWindow", "FCFDock_UpdateTabs", "FCFTab_UpdateAlpha", "FCFTab_UpdateColors", "FCF_DockFrame", "FCF_UnDockFrame",
    "C_UnitAuras", "C_LossOfControl",
    -- the side panel (strips/side.lua): the meter and the loot log
    "C_DamageMeter", "C_StringUtil", "C_DurationUtil", "AbbreviateLargeNumbers", "SecondsToClock", "GetClassAtlas", "STANDARD_TEXT_FONT",
    "C_LootHistory", "C_Item", "C_CurrencyInfo", "GetItemInfo", "GetItemIcon", "GetItemSpell", "IsUsableItem", "ITEM_QUALITY_COLORS",
    "HandleModifiedItemClick", "Ambiguate", "GetRealZoneText", "GetMinimapZoneText", "C_SwingTimer",
    "LOOT_ITEM", "LOOT_ITEM_MULTIPLE", "LOOT_ITEM_SELF", "LOOT_ITEM_SELF_MULTIPLE", "CURRENCY_GAINED",
    "CURRENCY_GAINED_MULTIPLE", "YOU_LOOT_MONEY", "YOU_LOOT_MONEY_GUILD", "LOOT_MONEY_SPLIT",
    "LOOT_MONEY_SPLIT_GUILD", "GOLD_AMOUNT", "SILVER_AMOUNT", "COPPER_AMOUNT",
    -- the bags window (inventory/bags.lua)
    "ContainerFrameCombinedBags", "NUM_CONTAINER_FRAMES", "NUM_BAG_SLOTS", "C_NewItems", "ItemLocation",
    "ClearItemButtonOverlay", "SetItemButtonQuality", "SetItemButtonCount", "SetItemButtonDesaturated",
    "GetMoney", "GetMoneyString", "CloseAllBags", "GetCursorPosition", "CreateColor", "PlaySound", "PlaySoundFile", "SOUNDKIT",
    -- the settings page and the atlas sizes
    -- paging (bars/paging.lua)
    "SAVE",
    -- key binding on hover (keybind.lua)
    "ToggleQuestLog", "GetBindingKey", "GetBindingAction", "GetBindingText", "SetBinding", "SaveBindings", "GetCurrentBindingSet",
    "GetConvertedKeyOrButton", "IsKeyPressIgnoredForBinding", "CreateKeyChordStringUsingMetaKeyState",
    "IsAltKeyDown", "IsControlKeyDown", "IsShiftKeyDown", "HideUIPanel", "DONE",
    "Settings", "SettingsPanel", "CreateSettingsButtonInitializer", "CreateSettingsListSectionHeaderInitializer",
    "ReloadUI", "C_Texture", "GetCursorInfo", "GetActionBarPage", "GetSpecialization",
    -- tables and strings
    "RAID_CLASS_COLORS", "FACTION_BAR_COLORS", "PowerBarColor", "MAX_PLAYER_LEVEL",
    "PLAYER_OFFLINE", "DEAD", "LEVEL", "XP", "REPUTATION", "FAILED", "INTERRUPTED",
    "BAGSLOTTEXT", "NUM_BAG_SLOTS", "DURABILITY", "TIMEMANAGER_TITLE", "TIMEMANAGER_TOOLTIP_LOCALTIME",
    "TIMEMANAGER_TOOLTIP_REALMTIME", "OKAY", "CANCEL", "StaticPopup_Show", "StaticPopup_Hide", "StaticPopup_Visible", "GetLootRollTimeLeft", "GetLootRollItemInfo", "GetLootRollItemLink", "RollOnLoot",
    "GetActiveLootRollIDs", "GetItemInfoInstant", "GetFramesRegisteredForEvent", "GroupLootContainer", "NUM_GROUP_LOOT_FRAMES",
    -- Lua extras WoW provides
    "wipe", "format", "unpack", "CopyTable",
    -- the raid (widgets/raid.lua)
    "IsInRaid", "ColorPickerFrame", "GetAddOnMetadata", "UISpecialFrames", "IsInInstance", "GetNumGroupMembers", "GetRaidRosterInfo",
    -- the action slots (bars/skills.lua)
    "GetActionInfo", "GetActionText", "GetMacroInfo", "GetMacroIndexByName", "PickupMacro", "PickupAction",
    "PlaceAction", "SELECTED_CHAT_FRAME", "ChatFontNormal", "GetNormalizedRealmName", "UnitFullName", "C_ChatInfo", "GetPlayerInfoByGUID", "GetGuildRosterInfo", "GetNumGuildMembers", "C_FriendList", "TooltipDataProcessor", "SetOverrideBindingClick", "ClearOverrideBindings", "ClearCursor", "CursorHasItem", "GetCursorInfo", "PickupSpell", "PickupItem", "C_Item", "C_MountJournal",
    "C_PetJournal", "C_SpellBook", "C_EquipmentSet", "C_SpecializationInfo", "GetSpecialization",
    "GetActiveTalentGroup", "Enum",
    -- the client's language (core.lua's face; the translation)
    "GetLocale",
    -- the character window (character/)
    "CharacterFrame", "SkillsFrame", "UnitPVPName", "UnitStat", "UnitArmor", "UnitAttackPower", "UnitResistance",
    "UnitSpellHaste", "UnitDefenseSkill", "UnitFactionGroup", "UnitSex", "GetAverageItemLevel", "GetAvoidance",
    "GetBlockChance", "GetCombatRatingBonus", "GetCritChance", "GetDodgeChance", "GetHaste", "GetHitModifier",
    "GetLifesteal", "GetMasteryEffect", "GetMeleeHaste", "GetParryChance", "GetRangedCritChance", "GetRangedHaste",
    "GetSpellBonusDamage", "GetSpellBonusHealing", "GetSpellCritChance", "GetSpellHitModifier", "GetUnitSpeed",
    "GetVersatilityBonus", "BASE_MOVEMENT_SPEED", "CR_HIT_MELEE", "CR_HIT_SPELL", "CR_VERSATILITY_DAMAGE_DONE",
    -- (the stats' tooltips)
    "GetAttackPowerForStat", "GetCritChanceFromAgility", "GetSpellCritChanceFromIntellect",
    "GetUnitHealthRegenRateFromSpirit", "GetUnitManaRegenRateFromSpirit", "GetManaRegen", "ATTACK_POWER_MAGIC_NUMBER",
    "UnitRangedAttackPower", "GetShieldBlock", "PaperDollFrame_GetArmorReduction", "GetCombatRating",
    "CR_CRIT_MELEE", "CR_HASTE_MELEE", "CR_MASTERY", "CR_DODGE", "CR_PARRY", "CR_LIFESTEAL", "CR_AVOIDANCE", "CR_SPEED",
    "GetInventoryItemQuality", "GetInventoryItemTexture", "GetDetailedItemLevelInfo", "GetSpecializationInfo", "GetSpecializationRoleByID",
    "C_GossipInfo", "C_MajorFactions", "C_SkillInfo", "GetText", "IsModifiedClick", "ChatEdit_InsertLink",
    "GetCurrentArenaSeason", "C_SeasonInfo", "GetPVPSessionStats", "GetPVPYesterdayStats",
    "GetPVPLifetimeStats", "GetStatisticsCategoryList", "GetCategoryInfo", "GetCategoryNumAchievements",
    "GetStatistic", "GetAchievementInfo", "GetNumTitles", "IsTitleKnown", "GetTitleName", "GetCurrentTitle",
    "SetCurrentTitle", "PLAYER_TITLE_NONE", "EquipmentManager_EquipSet", "MAX_EQUIPMENT_SETS_PER_PLAYER", "REMOVE",
    -- the game's macro window (spells/macros.lua); its "text changed" mark is
    -- held back in combat, when the game's save would be blocked
    MacroFrame = { other_fields = true, fields = { textChanged = { read_only = false } } },
    "MacroPopupFrame", "MacroFrame_Show", "MacroFrameText", "MacroFrameScrollFrame",
    "MacroFrameTextButton", "MacroFrameTextBackground", "MacroFrameTab1", "MacroFrameTab2", "MacroSaveButton",
    "MacroCancelButton", "MacroDeleteButton", "MacroNewButton", "MacroExitButton", "MacroEditButton",
    "GetNumMacros", "PanelTemplates_GetSelectedTab", "IconSelectorPopupFrameModes", "Constants", "GetSpellInfo",
    -- the spellbook, talents and professions (spells/, talents/, professions/)
    "PlayerSpellsFrame", "PlayerSpellsUtil", "SpellbookMicroButton", "GetPetIcon", "C_Traits", "C_ClassTalents",
    "GetNumSpecGroups", "GetProfessions", "GetProfessionInfo", "ProfessionsFrame", "C_TradeSkillUI", "Professions", "SecondsToTime",
    -- the quest tracker (quests/); Questie is read, never written
    "GetQuestLink", "GetQuestLogSpecialItemInfo", "GetQuestTagInfo", "QuestMapFrame_OpenToQuestDetails", "QuestLogFrame",
    "GetDifficultyColor", "GetQuestDifficultyColor", "QuestieLoader", "C_QuestLog", "ShowUIPanel", "GetQuestUiMapID", "OpenWorldMap", "C_Club",
    "ObjectiveTrackerFrame", "QuestWatchFrame", "WatchFrame",
    -- the quest log (quests/log.lua, drop.lua, page.lua): the log's rewards,
    -- text, watches and abandon, Classic's by selection; retail's map
    "AbandonQuest", "AddQuestWatch", "GetNumQuestLogChoices", "GetNumQuestLogRewards", "GetNumQuestWatches",
    "GetQuestGreenRange", "GetQuestLogChoiceInfo", "GetQuestLogItemLink", "GetQuestLogPushable",
    "GetQuestLogQuestText", "GetQuestLogRewardInfo", "GetQuestLogRewardMoney", "GetQuestLogRewardXP",
    "GetQuestLogSelection", "MAX_QUESTLOG_QUESTS", "MAX_WATCHABLE_QUESTS", "QuestLogPushQuest", "QuestMapFrame",
    "QuestMapFrame_Hide", "SelectQuestLogEntry", "SetAbandonQuest", "SetCVar", "SetOverrideBinding", "WorldMapFrame",
    -- the LFG / Who window (social/)
    "C_LFGList", "PVEFrame", "GroupFinderFrame", "LFGParentFrame", "WhoFrame", "FriendsFrame", "ChatFrame_SendTell",
    -- the game menu's friends, guild and session (window/gamemenu.lua)
    "LOCALIZED_CLASS_NAMES_MALE", "LOCALIZED_CLASS_NAMES_FEMALE", "ChatFrame_SendBNetTell", "BNGetNumFriends",
    "C_BattleNet", "BNET_CLIENT_WOW", "GetNetStats", "GetGameTime", "MoveViewLeftStart", "MoveViewLeftStop", "ToggleClickBindingFrame", "BACKPACK_TOOLTIP", "CHARACTER_BUTTON", "FRIENDS", "ToggleFriendsFrame",
    "GUILD", "ToggleGuildFrame", "IsInGuild", "GetGuildRosterMOTD", "C_GuildInfo", "GuildRoster",
    "Ambiguate",
    "C_PartyInfo", "InviteUnit", "GetQuestDifficultyColor", "GetZoneText",
    -- the Cooldown Manager (cooldowns/)
    "ClickBindingFrame", "InClickBindingMode", "C_ClickBindings", "ScrollUtil", "EventRegistry",
    "GetStringFromModifiers", "CLICK_BINDING_NOT_AVAILABLE",
    "CooldownViewerSettings", "EssentialCooldownViewer", "UtilityCooldownViewer", "BuffIconCooldownViewer",
    "C_LFGListRoles", "GameMenuFrame", "EnumerateFrames", "GAMEMENU_OPTIONS", "BLIZZARD_STORE", "ADDONS", "HUD_EDIT_MODE_MENU",
    "GAMEMENU_SUPPORT", "MACROS", "LOG_OUT", "EXIT_GAME", "GAMEMENU_EXTERNALEVENT", "GAME_MENU_SHOW_REWARDS",
    "GAMEMENU_NEW_BUTTON", "RATINGS_MENU", "MAINMENU_BUTTON", "RETURN_TO_GAME", "C_Map", "MapUtil", "C_SuperTrack", "C_QuestLine", "C_Navigation", "UiMapPoint", "CreateVector2D", "ChatFrame_OpenChat", "GetSpellLink", "GetInboxItemLink", "BANK_CONTAINER", "NUM_BANKBAGSLOTS",
    "GetCoinTextureString", "ChatFrameUtil", "GetCVarBool", "GetCVar", "GetClassInfo", "GetNumClasses",
    "GetGeneralPlaystyleString", "LFGUtil_GetFilteredActivities", "MAX_WHOS_FROM_SERVER", "UnitIsGroupAssistant",
    "UnitSetRole", "VOICE_CHAT_MODE_NONE", "VOICE_CHAT_MODE_LEGACY", "VOICE_CHAT_MODE_DISCORD",
    "VOICE_CHAT_MODE_CUSTOM",
    -- the world and the player's state
    "WorldFrame", "IsResting", "IsFlying", "IsSwimming", "IsIndoors", "IsStealthed", "GetPlayerFacing",
    "GetShapeshiftForm", "GetBindLocation", "GetPhysicalScreenSize", "MouseIsOver", "C_MapExplorationInfo",
    "UnitTokenFromGUID", "GetCVarDefault", "C_Secrets",
    -- spells, items, auras and the bars
    "GetSpellTexture", "GetSpellPowerCost", "IsPassiveSpell", "GetActionTexture", "GetItemCount",
    "GetInventoryItemID", "GetInventoryItemCount", "GetWeaponEnchantInfo", "GetPetHappiness", "UnitBuff",
    "UnitDebuff", "GetNumSpecializations", "GetActiveSpecGroup", "C_CooldownViewer", "SecureHandlerWrapScript",
    "MultiBarLeft", "MultiBarRight", "MultiBar5", "MultiBar6", "MultiBar7",
    -- quests, factions, the guild, the party
    "GetQuestLogTitle", "GetQuestTimers", "GetQuestIndexForTimer", "QuestObjectiveTracker", "GetFactionInfoByID",
    "GetGuildBankWithdrawMoney", "LE_PARTY_CATEGORY_HOME", "LE_PARTY_CATEGORY_INSTANCE",
    -- the alert toasts, mixins, fonts and the game's own words
    "AlertFrame", "AchievementAlertSystem", "LootAlertSystem", "MoneyWonAlertSystem", "NewRecipeLearnedAlertSystem",
    "CreateFromMixins", "GameFontNormalSmall", "CUSTOM_CLASS_COLORS", "CLOSE", "DELETE", "WHO_LIST_FORMAT",
    "WHO_LIST_GUILD_FORMAT",
}
-- the saved variables, the slash command, the reset popup's key and the
-- tooltip spec, the locked line and the beside test the tooltips read (core.lua,
-- inventory/locks.lua, window/shell.lua)
globals = { "_G",
    -- the minimap's shape (asked by other addons), the key binding header, /way
    "GetMinimapShape", "BINDING_HEADER_MEDALUI", "SLASH_MEDALUI_WAY1",
    "MedalUI_TooltipSpec", "MedalUI_MapQuestPage", "MedalUI_LockedLine", "MedalUI_TooltipBeside", "MedalUI_TooltipFacing", "MedalUI_ArenaOpen", "MedalUIDB", "MedalUICharDB", "MedalUIFontFace", "SLASH_MEDALUI1", "SLASH_MEDALUI2", "SLASH_MDLUI1", "SlashCmdList",
    "StaticPopupDialogs",
    -- the quest log key's binding (Bindings.xml, quests/log.lua)
    "MedalUIToggleQuestLog", "BINDING_NAME_MEDALUI_QUESTLOG",
    -- the LFG / Who window's binding (Bindings.xml, social/lfg.lua)
    "MedalUIToggleLFG", "BINDING_NAME_MEDALUI_LFG" }

-- the tooltips (MedalUI/tooltips, once the mdlui_Tooltips companion)
files["WoW/Interface/AddOns/MedalUI/tooltips/**/*.lua"] = {
    max_line_length = false,
    ignore = { "542" },
    globals = {
        "mdlui_TooltipsDB",
        "mdlui_TooltipsCaptures",
        "SLASH_MDLUI_TOOLTIPS1",
        "SLASH_MDLUI_TOOLTIPS2",
        SlashCmdList = { other_fields = true },
        ColorPickerFrame = { other_fields = true },
    },
    read_globals = {
        "GetInboxItem", "PlaySound", "SOUNDKIT", "GameFontNormal", "GetInboxItemLink", "ATTACHMENTS_MAX_RECEIVE",
        "date", "tinsert", "issecretvalue", "canaccesstable", "debugprofilestop", "hooksecurefunc", "geterrorhandler", "debugstack",
        "CreateFrame", "CreateFont", "CreateColor", "UIParent", "GameTooltip", "GameTooltipStatusBar", "ItemRefTooltip", "GameTooltipText",
        "GameTooltipHeaderText", "QuestScrollFrame", "GameFontHighlightSmall", "UISpecialFrames", "ShowUIPanel", "HideUIPanel",
        "SetPortraitTexture", "ChatEdit_InsertLink", "GetCursorPosition", "GetMouseFoci", "GetMouseFocus", "NUM_CHAT_WINDOWS",
        "Settings", "SettingsPanel", "InterfaceOptions_AddCategory", "InterfaceOptionsFrame_OpenToCategory",
        "GetMinimapShape",
        "STANDARD_TEXT_FONT", "RAID_CLASS_COLORS", "CUSTOM_CLASS_COLORS", "LOCALIZED_CLASS_NAMES_MALE", "NineSliceUtil",
        "ITEM_DELTA_DESCRIPTION", "ITEM_SPELL_TRIGGER_ONUSE", "ITEM_SPELL_TRIGGER_ONEQUIP", "ITEM_SPELL_TRIGGER_ONPROC",
        "ITEM_CREATED_BY", "ENCHANTED_TOOLTIP_LINE", "ITEM_MIN_LEVEL", "ITEM_MIN_SKILL", "ITEM_REQ_SKILL",
        "ITEM_STARTS_QUEST", "ITEM_BIND_QUEST", "ITEM_BIND_ON_PICKUP", "ITEM_BIND_ON_EQUIP", "ITEM_BIND_ON_USE",
        "ITEM_BIND_TO_ACCOUNT", "ITEM_BIND_TO_BNETACCOUNT", "ITEM_BIND_TO_ACCOUNT_UNTIL_EQUIP", "ITEM_SOULBOUND",
        "ITEM_UNIQUE", "ITEM_UNIQUE_EQUIPPABLE", "ITEM_UNIQUE_MULTIPLE", "ITEM_LIMIT_CATEGORY", "ITEM_LIMIT_CATEGORY_MULTIPLE",
        "CONTAINER_SLOTS", "ITEM_SET_NAME", "ITEM_SET_BONUS_GRAY", "DURABILITY_TEMPLATE", "ITEM_CLASSES_ALLOWED",
        "ITEM_RACES_ALLOWED", "TRANSMOGRIFY_TOOLTIP_APPEARANCE_UNKNOWN", "TRANSMOGRIFY_STYLE_UNCOLLECTED",
        "DAMAGE_TEMPLATE", "DAMAGE_TEMPLATE_WITH_SCHOOL", "PLUS_DAMAGE_TEMPLATE_WITH_SCHOOL", "DPS_TEMPLATE",
        "ARMOR_TEMPLATE", "SELL_PRICE", "PROFESSIONS_USED_IN_COOKING", "LARGE_NUMBER_SEPERATOR", "DECIMAL_SEPERATOR",
        "SHIELD_BLOCK_TEMPLATE",
        "MANA", "RAGE", "ENERGY", "FOCUS", "RUNIC_POWER", "MANA_COST", "MANA_COST_LARGE", "RAGE_COST", "ENERGY_COST",
        "FOCUS_COST", "RUNIC_POWER_COST", "SPELL_CAST_TIME_SEC", "SPELL_CAST_TIME_MIN", "SPELL_CAST_TIME_INSTANT",
        "SPELL_CAST_TIME_INSTANT_NO_MANA", "SPELL_CAST_CHANNELED", "SPELL_ON_NEXT_SWING", "SPELL_RECAST_TIME_SEC",
        "SPELL_RECAST_TIME_MIN", "SPELL_RECAST_TIME_HOURS", "SPELL_RECAST_TIME_DAYS", "SPELL_DURATION_SEC",
        "SPELL_DURATION_MIN", "SPELL_DURATION_HOURS", "SPELL_DURATION_DAYS", "SPELL_RANGE", "MELEE_RANGE", "SPELL_PASSIVE",
        "SPELL_REAGENTS", "SPELL_TOTEMS", "ITEM_COOLDOWN_TIME", "SPELL_EQUIPPED_ITEM", "SPELL_REQUIRED_FORM",
        "TOOLTIP_TALENT_RANK", "TOOLTIP_TALENT_NEXT_RANK", "NEXT_RANK_COLON", "TOOLTIP_TALENT_PREREQ",
        "TOOLTIP_TALENT_TIER_POINTS", "TOOLTIP_UNIT_LEVEL", "TOOLTIP_UNIT_LEVEL_TYPE", "TOOLTIP_UNIT_LEVEL_RACE",
        "TOOLTIP_UNIT_LEVEL_RACE_TYPE", "PLAYER", "BOSS", "ELITE", "FACTION_ALLIANCE", "FACTION_HORDE", "PVP_ENABLED",
        "DEAD", "CORPSE", "UNIT_SKINNABLE_LEATHER", "QUEST_TOOLTIP_ACTIVE", "OBJECTIVES_LABEL", "QUEST_TOOLTIP_REQUIREMENTS",
        "UNIT_LEVEL_TEMPLATE", "LOCKED", "LOCKED_WITH_SPELL", "LOCKED_WITH_ITEM", "SPELL_TIME_REMAINING_SEC",
        "SPELL_TIME_REMAINING_MIN", "SPELL_TIME_REMAINING_HOURS", "SPELL_TIME_REMAINING_DAYS", "SLASH_CAST1", "SLASH_CAST2",
        "SLASH_CAST3", "SLASH_CAST4", "SLASH_USE1", "SLASH_USE2", "TOOLTIP_ITEM_STAT_FORMAT", "ITEM_RESIST_ALL",
        "ITEM_RESIST_SINGLE", "DAMAGE_SCHOOL2", "DAMAGE_SCHOOL3", "DAMAGE_SCHOOL4", "DAMAGE_SCHOOL5", "DAMAGE_SCHOOL6",
        "DAMAGE_SCHOOL7", "RESISTANCE0_NAME", "RESISTANCE1_NAME", "RESISTANCE2_NAME", "RESISTANCE3_NAME",
        "RESISTANCE4_NAME", "RESISTANCE5_NAME", "RESISTANCE6_NAME",
        "MELEE", "ROLL_DISENCHANT", "DAMAGE_PER_SECOND", "ARMOR", "RAID", "LFG_TYPE_DUNGEON", "FAILED",
        "QUEST_CLASSIFICATION_RECURRING", "TARGET", "YOU", "CLOSE",
        "INVTYPE_2HWEAPON", "INVTYPE_CHEST", "INVTYPE_HAND", "ITEM_REQ_REPUTATION", "FACTION_STANDING_LABEL7",
        "ITEM_COOLDOWN_TOTAL_MIN", "ITEM_COOLDOWN_TIME_SEC", "ITEM_LEVEL",
        "INVTYPE_WEAPONMAINHAND", "INVTYPE_WEAPONOFFHAND", "INVTYPE_RANGED", "ITEM_SPELL_CHARGES",
        "ITEM_ENCHANT_TIME_LEFT_DAYS", "ITEM_ENCHANT_TIME_LEFT_HOURS", "ITEM_ENCHANT_TIME_LEFT_MIN", "ITEM_ENCHANT_TIME_LEFT_SEC",
        "TooltipDataProcessor", "TooltipComparisonManager", "Enum",
        "C_Item", "C_Spell", "C_Texture", "C_AddOns", "C_QuestLog", "C_UnitAuras", "C_Timer", "C_CurrencyInfo",
        "C_PaperDollInfo", "GetWeaponEnchantInfo", "GetInventoryItemTexture", "WOW_PROJECT_ID", "WOW_PROJECT_MAINLINE",
        "GetLocale", "GetBuildInfo", "GetAddOnMetadata", "GetTime", "IsAltKeyDown", "IsControlKeyDown", "IsShiftKeyDown", "InCombatLockdown",
        "GetSpellInfo", "GetSpellDescription", "GetSpellTexture", "GetSpellBonusDamage", "GetSpellBonusHealing", "GetMacroInfo", "GetMacroIndexByName",
        "GetNumMacros", "GetMacroSpell", "GetMacroItem", "MAX_ACCOUNT_MACROS", "GetPetActionInfo",
        "NumTaxiNodes", "TaxiNodeName", "TaxiNodeCost", "TaxiNodeGetType", "TaxiNodeOnButtonEnter",
        "TAXINODEYOUAREHERE", "UpdateAddOnMemoryUsage", "GetAddOnMemoryUsage", "GetPhysicalScreenSize", "PixelUtil",
        "NUM_PET_ACTION_SLOTS",
        "GetSkillLineInfo", "GetNumSkillLines", "GetProfessions", "GetProfessionInfo",
        "GetQuestDifficultyColor", "GetGuildInfo", "GetCoinTextureString", "BreakUpLargeNumbers",
        "UnitName", "UnitExists", "UnitGUID", "UnitTokenFromGUID", "UnitLevel", "UnitEffectiveLevel",
        "UnitClass", "UnitRace", "UnitFactionGroup", "UnitReaction", "UnitIsUnit", "UnitIsPlayer",
        "UnitHealth", "UnitHealthMax", "UnitIsTapDenied", "UnitIsPVP", "UnitIsDeadOrGhost", "UnitIsDND",
        "UnitIsAFK", "UnitCreatureType", "UnitClassification",
        "LibStub", "Auctionator", "QuestieLoader", "PARTY_QUEST_STATUS_ON", "PARTY_QUEST_STATUS_NONE", "PARTY", "UNKNOWNOBJECT",
        "GetFactionInfoByID", "REPUTATION", "ITEM_MIN_LEVEL",
    },
}

-- mdlui_RadialMenu companion addon. Radial/Radial.lua keeps the upstream fork's
-- line lengths and its `radial` shadowing, so FlareUI's changes can still be
-- read across line by line.
files["WoW/Interface/AddOns/mdlui_RadialMenu/**/*.lua"] = {
    globals = { "mdlui_RadialMenuDB", "SLASH_MDLUI_RADIAL1", "BINDING_HEADER_MDLUI_RADIAL",
                "BINDING_NAME_MDLUI_RADIAL_EDITOR", "mdluiRadialToggleEditor" },
    read_globals = {
        "canaccessvalue", "C_InputInterfaceStyle", "C_GamePad", "GamepadMode", "GetLocale", "SOUNDKIT", "PlaySound",
        "GAMEPAD_FACE_BOTTOM", "GAMEPAD_FACE_RIGHT", "GAMEPAD_SHOULDER_LEFT", "GAMEPAD_SHOULDER_RIGHT",
        "GetMacroItem", "MAXEMOTEINDEX", "strtrim", "C_ClassColor", "IsRaidMarkerActive",
        "SecureHandlerExecute", "SecureHandlerSetFrameRef", "SecureHandlerWrapScript",
        "MAX_ACCOUNT_MACROS", "CreateMacro", "EditMacro", "DeleteMacro", "FlareUI2_DB",
        "C_PetInfo", "PET_ATTACK_TEXTURE", "PET_FOLLOW_TEXTURE", "PET_WAIT_TEXTURE", "PET_AGGRESSIVE_TEXTURE",
        "PET_DEFENSIVE_TEXTURE", "PET_PASSIVE_TEXTURE",
        "GetBindingName", "tinsert", "NOT_BOUND", "ToggleBackpack",
        "Settings", "InterfaceOptions_AddCategory", "GetMinimapShape", "ITEM_SPELL_TRIGGER_ONUSE", "HEALTH", "MANA",
    },
}
files["WoW/Interface/AddOns/mdlui_RadialMenu/Radial/Radial.lua"] = {
    max_line_length = false,
    ignore = { "431" },
}
-- Radial/Editor.lua's model half is the upstream editor's fork, read across the same way (its long
-- lines are FlareUI's). UI/Panel.lua's copy is one string a line.
files["WoW/Interface/AddOns/mdlui_RadialMenu/Radial/Editor.lua"] = {
    max_line_length = false,
}
files["WoW/Interface/AddOns/mdlui_RadialMenu/UI/Panel.lua"] = {
    max_line_length = false,
}
-- the translations: one string a line, as the English they stand for
files["WoW/Interface/AddOns/MedalUI/locale/ruRU.lua"] = {
    max_line_length = false,
}
