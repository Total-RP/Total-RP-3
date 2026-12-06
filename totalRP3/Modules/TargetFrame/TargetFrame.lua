-- Copyright The Total RP 3 Authors
-- SPDX-License-Identifier: Apache-2.0

local ui_TargetFrame;

local CONFIG_TARGET_POS_X = "CONFIG_TARGET_POS_X";
local CONFIG_TARGET_POS_Y = "CONFIG_TARGET_POS_Y";
local CONFIG_TARGET_POS_A = "CONFIG_TARGET_POS_A";

-- Always build UI on init. Because maybe other modules would like to anchor it on start.
local function onInit()
	ui_TargetFrame = CreateFrame("Frame", "TRP3_TargetFrame", UIParent, "TRP3_TargetFrameTemplate");
end

local function onStart()
	-- Public accessor
	TRP3_API.target = {};

	-- imports
	local Utils, Events, Globals = TRP3_API.utils, TRP3_Addon.Events, TRP3_API.globals;
	local EMPTY = Globals.empty;
	local loc = TRP3_API.loc;
	local isPlayerIC, isUnitIDKnown, getUnitIDCurrentProfile, hasProfile, isIDIgnored;
	local getConfigValue, registerConfigKey, registerConfigHandler, setConfigValue = TRP3_API.configuration.getValue, TRP3_API.configuration.registerConfigKey, TRP3_API.configuration.registerHandler, TRP3_API.configuration.setValue;
	local getUnitID, companionIDToInfo = Utils.str.getUnitID, Utils.str.companionIDToInfo;
	local setTooltipForSameFrame, mainTooltip, refreshTooltip = TRP3_API.ui.tooltip.setTooltipForSameFrame, TRP3_MainTooltip, TRP3_API.ui.tooltip.refresh;
	local get = TRP3_API.profile.getData;

	local originalGetTargetType, getCompanionFullID = TRP3_API.ui.misc.getTargetType, TRP3_API.ui.misc.getCompanionFullID;
	local getCompanionRegisterProfile, getCompanionProfile, companionHasProfile, isCurrentMine;
	local TRP3_Enums = AddOn_TotalRP3.Enums;

	local CONFIG_TARGET_USE = "target_use";
	local CONFIG_TARGET_ICON_SIZE = "target_icon_size";
	local CONFIG_CONTENT_PREFIX = "target_content_";

	local currentTargetID, currentTargetType;

	--*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
	-- Buttons logic
	--*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*

	local targetButtons = {};
	local uiButtons = {};
	local marginLeft = 10;
	local loaded = false;

	--- getTooltipTitleWithIcon creates a tooltip title string with icon in front of it by its atlas or icon.
	---@param buttonStructure table Contains all the button data.
	---@return string # The tooltip title with an icon in front.
	local function getTooltipTitleWithIcon(buttonStructure)
		local icon = "";
		if buttonStructure.icon then
			icon = TRP3_MarkupUtil.GenerateIconMarkup(buttonStructure.icon, { size = 32 }) .. " ";
		elseif buttonStructure.iconAtlas and C_Texture.GetAtlasInfo(buttonStructure.iconAtlas) then
			icon = TRP3_MarkupUtil.GenerateAtlasMarkup(buttonStructure.iconAtlas, { size = 32 }) .. " ";
		elseif buttonStructure.iconFile then
			icon = TRP3_MarkupUtil.GenerateFileMarkup(buttonStructure.iconFile, { size = 32 }) .. " ";
		end
		return icon .. (buttonStructure.tooltip or buttonStructure.configText);
	end

	local function updateTargetFrameButtonTooltip(targetButton)
		-- Refreshing the tooltip
		local tooltipAnchor = "TOP";
		local anchorMargin = 5;
		if getConfigValue(CONFIG_TARGET_POS_A):find("TOP") then
			tooltipAnchor = "BOTTOM";
			anchorMargin = -5;
		end
		TRP3_API.ui.tooltip.setTooltipAnchorForFrame(targetButton, tooltipAnchor, 0, anchorMargin);
	end

	local function createButton(index)
		local uiButton = CreateFrame("Button", "TRP3_TargetFrameButton"..index, ui_TargetFrame, "TRP3_TargetFrameButtonTemplate");
		uiButton:ClearAllPoints();
		uiButton:RegisterForClicks("LeftButtonUp", "RightButtonUp");
		uiButton:SetScript("OnEnter", function(self)
			refreshTooltip(self);
		end);
		uiButton:SetScript("OnLeave", function()
			mainTooltip:Hide();
		end);
		uiButton:SetScript("OnClick", function(self, button)
			if self.onClick then
				self.onClick(self.unitID, self.targetType, button, self);
			end
		end);
		uiButton:SetScript("OnMouseDown", function(self, button)
			if self.onMouseDown then
				self.onMouseDown(self.unitID, self.targetType, button, self);
			end
		end);
		return uiButton;
	end

	local function displayButtonsPanel()
		local buttonSize = getConfigValue(CONFIG_TARGET_ICON_SIZE) + 8; -- Adding 8 to offset the borders making the icon look smaller

		--Hide all
		for _,uiButton in pairs(uiButtons) do
			uiButton:Hide();
		end

		-- Test which buttons to show
		local ids = {};
		for id, buttonStructure in pairs(targetButtons) do
			if buttonStructure.visible and
			(not buttonStructure.condition or buttonStructure.condition(currentTargetType, currentTargetID)) and
			(not buttonStructure.onlyForType or buttonStructure.onlyForType == currentTargetType) then
				tinsert(ids, id);
			end
		end
		table.sort(ids);

		local index = 0;
		local x = marginLeft;

		for _, id in pairs(ids) do
			local buttonStructure = targetButtons[id];
			local uiButton = uiButtons[index+1];
			-- Create the button
			if uiButton == nil then
				uiButton = createButton(index);
				tinsert(uiButtons, uiButton);
			end

			if buttonStructure.adapter then
				buttonStructure.adapter(buttonStructure, currentTargetID, currentTargetType);
			end

			-- icon > iconAtlas > iconFile so sayeth the Meorawr.
			if buttonStructure.icon then
				uiButton:SetIconTexture(buttonStructure.icon);
			elseif buttonStructure.iconAtlas and C_Texture.GetAtlasInfo(buttonStructure.iconAtlas) then
				uiButton:SetIconTextureToAtlas(buttonStructure.iconAtlas);
			elseif buttonStructure.iconFile then
				uiButton:SetIconTextureToFile(buttonStructure.iconFile);
			end


			if uiButton:GetPushedTexture() then
				uiButton:GetPushedTexture():SetDesaturated(1);
			end
			uiButton:SetPoint("TOPLEFT", x, -12);
			uiButton:SetWidth(buttonSize);
			uiButton:SetHeight(buttonSize);
			uiButton:Show();
			uiButton.buttonId = id;
			uiButton.onClick = buttonStructure.onClick;
			uiButton.onMouseDown = buttonStructure.onMouseDown;
			uiButton.unitID = currentTargetID;
			uiButton.targetType = currentTargetType;
			if buttonStructure.tooltip then
				setTooltipForSameFrame(uiButton, "TOP", 0, 5, getTooltipTitleWithIcon(buttonStructure), buttonStructure.tooltipSub);
				updateTargetFrameButtonTooltip(uiButton);
			else
				setTooltipForSameFrame(uiButton);
			end

			local uiAlert = _G[uiButton:GetName() .. "Alert"];
			uiAlert:Hide();
			if buttonStructure.alert and buttonStructure.alertIcon then
				uiAlert:Show();
				uiAlert:SetWidth(buttonSize / 2);
				uiAlert:SetHeight(buttonSize / 2);
				if C_Texture.GetAtlasInfo(buttonStructure.alertIcon) then
					local useAtlasSize = false;
					uiAlert:SetAtlas(buttonStructure.alertIcon, useAtlasSize);
				else
					uiAlert:SetTexture(buttonStructure.alertIcon);
				end
			end

			index = index + 1;
			x = x + buttonSize - 2;
		end

		local oldWidth = ui_TargetFrame:GetWidth();
		ui_TargetFrame:SetWidth(math.max(22 + index * (buttonSize - 2), 200));
		-- Updating anchors so the toolbar expands from the center
		local anchor, _, _, tfX, tfY = ui_TargetFrame:GetPoint(1);
		if anchor == "LEFT" then
			tfX = tfX - (ui_TargetFrame:GetWidth() - oldWidth) / 2;
		elseif anchor == "RIGHT" then
			tfX = tfX + (ui_TargetFrame:GetWidth() - oldWidth) / 2;
		end
		ui_TargetFrame:ClearAllPoints();
		ui_TargetFrame:SetPoint(anchor, tfX, tfY);
		ui_TargetFrame:SetHeight(buttonSize + 23);
	end

	local function registerButton(targetButton)
		assert(not loaded, "All button must be registered on addon load. You're too late !");
		assert(targetButton and targetButton.id, "Usage: button structure containing 'id' field");
		assert(not targetButtons[targetButton.id], "Already registered button id: " .. targetButton.id);
		targetButtons[targetButton.id] = targetButton;
	end
	TRP3_API.target.registerButton = registerButton;

	--*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
	-- Display logic
	--*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*

	local function getCharacterInfo()
		if currentTargetID == Globals.player_id then
			return get("player") or EMPTY;
		elseif isUnitIDKnown(currentTargetID) and hasProfile(currentTargetID) then
			return getUnitIDCurrentProfile(currentTargetID) or EMPTY;
		end
		return EMPTY;
	end

	local function getCompanionInfo(owner, companionID, currentTargetId)
		local profile;
		if owner == Globals.player_id then
			profile = getCompanionProfile(companionID) or EMPTY;
		else
			profile = getCompanionRegisterProfile(currentTargetId);
		end
		return profile;
	end

	local function displayTargetName()
		if currentTargetType == TRP3_Enums.UNIT_TYPE.CHARACTER then
			local info = getCharacterInfo(currentTargetID);
			local name = TRP3_NameUtil.DecomposeQualifiedName(currentTargetID);
			if info.characteristics then
				ui_TargetFrame:SetTitleText(TRP3_NameUtil.ComposeFullName(info.characteristics.FN or name, info.characteristics.LN));
			else
				ui_TargetFrame:SetTitleText(name);
			end
		elseif currentTargetType == TRP3_Enums.UNIT_TYPE.PET or currentTargetType == TRP3_Enums.UNIT_TYPE.BATTLE_PET then
			local owner, companionID = companionIDToInfo(currentTargetID);
			local companionInfo = getCompanionInfo(owner, companionID, currentTargetID);
			local info = companionInfo and companionInfo.data or EMPTY;
			ui_TargetFrame:SetTitleText(info.NA or companionID);
		elseif currentTargetType == TRP3_Enums.UNIT_TYPE.NPC then
			ui_TargetFrame:SetTitleText(TRP3_NameUtil.GetDisplayName("target"));
		end
	end

	local function displayTargetFrame()
		ui_TargetFrame:Show();

		displayTargetName();
		displayButtonsPanel();
	end

	local function getTargetType()
		return originalGetTargetType("target");
	end

	local function shouldShowTargetFrame(config)
		if ui_TargetFrame:GetAttribute("state-forcehide") == 1 then
			return false;
		elseif currentTargetID == nil or (getConfigValue(config) ~= 1 and (getConfigValue(config) ~= 2 or not isPlayerIC()) and (getConfigValue(config) ~= 4 or InCombatLockdown())) then
			return false;
		elseif currentTargetType == TRP3_Enums.UNIT_TYPE.CHARACTER and (currentTargetID == Globals.player_id or (not isIDIgnored(currentTargetID) and isUnitIDKnown(currentTargetID) and hasProfile(currentTargetID))) then
			return true;
		elseif currentTargetType == TRP3_Enums.UNIT_TYPE.PET or currentTargetType == TRP3_Enums.UNIT_TYPE.BATTLE_PET then
			local owner = companionIDToInfo(currentTargetID);
			return not isIDIgnored(owner) and (isCurrentMine or companionHasProfile(currentTargetID));
		end
	end

	local function onTargetChanged()
		ui_TargetFrame:Hide();
		currentTargetType, isCurrentMine = getTargetType();
		if currentTargetType == TRP3_Enums.UNIT_TYPE.CHARACTER then
			currentTargetID = getUnitID("target");
		elseif currentTargetType == TRP3_Enums.UNIT_TYPE.NPC then
			currentTargetID = TRP3_API.utils.str.getUnitNPCID("target");
		else
			currentTargetID = getCompanionFullID("target", currentTargetType);
		end
		if shouldShowTargetFrame(CONFIG_TARGET_USE) then
			displayTargetFrame();
		end
	end

	--*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
	-- Position
	--*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*

	registerConfigKey(CONFIG_TARGET_POS_A, "BOTTOM");
	registerConfigKey(CONFIG_TARGET_POS_X, 0);
	registerConfigKey(CONFIG_TARGET_POS_Y, 200);

	local function reposition()
		ui_TargetFrame:ClearAllPoints();
		ui_TargetFrame:SetPoint(getConfigValue(CONFIG_TARGET_POS_A), UIParent, getConfigValue(CONFIG_TARGET_POS_A),
			getConfigValue(CONFIG_TARGET_POS_X), getConfigValue(CONFIG_TARGET_POS_Y));
	end
	reposition();

	function TRP3_API.target.reset()
		setConfigValue(CONFIG_TARGET_POS_A, "BOTTOM");
		setConfigValue(CONFIG_TARGET_POS_X, 0);
		setConfigValue(CONFIG_TARGET_POS_Y, 200);
		reposition();
	end

	ui_TargetFrame:RegisterForDrag("LeftButton");
	ui_TargetFrame:SetMovable(true);
	ui_TargetFrame:SetScript("OnDragStart", function(self)
		self:StartMoving();
	end);
	ui_TargetFrame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing();
		local anchor, _, _, x, y = ui_TargetFrame:GetPoint(1);
		setConfigValue(CONFIG_TARGET_POS_A, anchor);
		setConfigValue(CONFIG_TARGET_POS_X, x);
		setConfigValue(CONFIG_TARGET_POS_Y, y);

		-- Update tooltip anchors
		for _,uiButton in pairs(uiButtons) do
			updateTargetFrameButtonTooltip(uiButton);
		end
	end);

	ui_TargetFrame:SetScript("OnAttributeChanged", function(self, attr)
		if attr == "state-forcehide" then
			if shouldShowTargetFrame(CONFIG_TARGET_USE) then
				displayTargetFrame();
			else
				ui_TargetFrame:Hide();
			end
		end
	end);

	ui_TargetFrame.Header:ClearAllPoints();
	ui_TargetFrame.Header:SetPoint("TOP", 0, 15);
	ui_TargetFrame.Header:EnableMouse(true);
	ui_TargetFrame.Header:RegisterForDrag("LeftButton");
	ui_TargetFrame.Header:SetScript("OnDragStart", function(self)
		ui_TargetFrame:GetScript("OnDragStart")(ui_TargetFrame);
	end);
	ui_TargetFrame.Header:SetScript("OnDragStop", function(self)
		ui_TargetFrame:GetScript("OnDragStop")(ui_TargetFrame);
	end);

	--*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
	-- Config
	--*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*

	TRP3_API.RegisterCallback(TRP3_Addon, TRP3_Addon.Events.RESET_FRAME_POSITION, function(_, target)
		if target and target ~= "targetframe" then
			return;
		end

		TRP3_API.target.reset();
	end);

	TRP3_API.RegisterCallback(TRP3_Addon, TRP3_Addon.Events.WORKFLOW_ON_FINISH, function()
		loaded = true;

		-- Config
		registerConfigKey(CONFIG_TARGET_USE, 1);
		registerConfigKey(CONFIG_TARGET_ICON_SIZE, 30);
		registerConfigHandler({CONFIG_TARGET_USE, CONFIG_TARGET_ICON_SIZE}, onTargetChanged);

		tinsert(TRP3_API.configuration.CONFIG_TARGETFRAME_PAGE.elements, {
			inherit = "TRP3_ConfigH1",
			title = loc.CO_TARGETFRAME,
		});
		tinsert(TRP3_API.configuration.CONFIG_TARGETFRAME_PAGE.elements, {
			inherit = "TRP3_ConfigDropDown",
			widgetName = "TRP3_ConfigTarget_Usage",
			title = loc.CO_TARGETFRAME_USE,
			help = loc.CO_TARGETFRAME_USE_TT,
			listContent = {
				{loc.CM_DO_NOT_SHOW, 3},
				{loc.CO_TOOLBAR_VISIBILITY_2, 2},
				{loc.CO_TOOLBAR_VISIBILITY_3, 4},
				{loc.CO_TOOLBAR_VISIBILITY_1, 1}
			},
			configKey = CONFIG_TARGET_USE,
			listWidth = nil,
			listCancel = true,
		});
		tinsert(TRP3_API.configuration.CONFIG_TARGETFRAME_PAGE.elements, {
			inherit = "TRP3_ConfigSlider",
			title = loc.CO_TARGETFRAME_ICON_SIZE,
			configKey = CONFIG_TARGET_ICON_SIZE,
			min = 15,
			max = 50,
			step = 1,
			integer = true,
		});
		tinsert(TRP3_API.configuration.CONFIG_TARGETFRAME_PAGE.elements, {
			inherit = "TRP3_ConfigButton",
			title = loc.CO_MINIMAP_BUTTON_RESET,
			text = loc.CO_MINIMAP_BUTTON_RESET_BUTTON,
			callback = function()
				setConfigValue(CONFIG_TARGET_POS_A, "CENTER");
				setConfigValue(CONFIG_TARGET_POS_X, 0);
				setConfigValue(CONFIG_TARGET_POS_Y, 0);
				ui_TargetFrame:ClearAllPoints();
				ui_TargetFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0);
			end,
		});

		tinsert(TRP3_API.configuration.CONFIG_TARGETFRAME_PAGE.elements, {
			inherit = "TRP3_ConfigH1",
			title = loc.CO_BARFRAME_BUTTONSVISIBILITY,
		});

		local ids = {};
		for buttonID, _ in pairs(targetButtons) do
			tinsert(ids, buttonID);
		end
		table.sort(ids);
		for _, buttonID in pairs(ids) do
			local button = targetButtons[buttonID];
			local configKey = CONFIG_CONTENT_PREFIX .. buttonID;
			registerConfigKey(configKey, true);
			registerConfigHandler(configKey, function()
				button.visible = getConfigValue(configKey);
				onTargetChanged();
			end);
			button.visible = getConfigValue(configKey);
			tinsert(TRP3_API.configuration.CONFIG_TARGETFRAME_PAGE.elements, {
				inherit = "TRP3_ConfigCheck",
				title = button.configText or buttonID,
				configKey = configKey,
			});
		end

		TRP3_API.configuration.registerConfigurationPage(TRP3_API.configuration.CONFIG_TARGETFRAME_PAGE);
	end);

	--*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
	-- Init
	--*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*

	isUnitIDKnown = TRP3_API.register.isUnitIDKnown;
	getUnitIDCurrentProfile = TRP3_API.register.getUnitIDCurrentProfile;
	hasProfile = TRP3_API.register.hasProfile
	isPlayerIC = TRP3_API.dashboard.isPlayerIC;
	isIDIgnored = TRP3_API.register.isIDIgnored;
	getCompanionProfile = TRP3_API.companions.player.getCompanionProfile;
	getCompanionRegisterProfile = TRP3_API.companions.register.getCompanionProfile;
	companionHasProfile = TRP3_API.companions.register.companionHasProfile;

	TRP3_API.RegisterCallback(TRP3_API.GameEvents, "PLAYER_TARGET_CHANGED", function() onTargetChanged(); end);
	TRP3_API.RegisterCallback(TRP3_API.GameEvents, "PLAYER_MOUNT_DISPLAY_CHANGED", function() onTargetChanged(); end);
	TRP3_API.RegisterCallback(TRP3_API.GameEvents, "PLAYER_ENTERING_WORLD", function() onTargetChanged(); end);
	TRP3_API.RegisterCallback(TRP3_API.GameEvents, "PLAYER_REGEN_DISABLED", function() onTargetChanged(); end);
	TRP3_API.RegisterCallback(TRP3_API.GameEvents, "PLAYER_REGEN_ENABLED", function() onTargetChanged(); end);
	TRP3_API.RegisterCallback(TRP3_Addon, Events.REGISTER_ABOUT_READ, function() onTargetChanged(); end);
	TRP3_API.RegisterCallback(TRP3_Addon, Events.REGISTER_DATA_UPDATED, function(_, unitID, _, dataType)
		if (not unitID or (currentTargetID == unitID)) and (not dataType or dataType == "characteristics" or dataType == "about") then
			onTargetChanged();
		end
	end);

	TRP3_API.RegisterCallback(TRP3_Addon, "ROLEPLAY_STATUS_CHANGED", function() onTargetChanged(); end);
	TRP3_API.RegisterCallback(TRP3_CVarCache, TRP3_CVarConstants.EnableAllSound, function() onTargetChanged(); end);
	TRP3_API.RegisterCallback(TRP3_CVarCache, TRP3_CVarConstants.EnableMusic, function() onTargetChanged(); end);
	TRP3_API.RegisterCallback(TRP3_CVarCache, TRP3_CVarConstants.MusicVolume, function() onTargetChanged(); end);

	RegisterStateDriver(ui_TargetFrame, "forcehide", "[petbattle] 1;0");
end

local MODULE_STRUCTURE = {
	["name"] = "Target bar",
	["description"] = "Add a target bar containing several handy buttons about your target !",
	["version"] = 1.000,
	["id"] = "trp3_target_bar",
	["onStart"] = onStart,
	["onInit"] = onInit,
	["minVersion"] = 3,
};

TRP3_API.module.registerModule(MODULE_STRUCTURE);
