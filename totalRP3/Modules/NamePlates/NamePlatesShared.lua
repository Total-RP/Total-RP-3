-- Copyright The Total RP 3 Authors
-- SPDX-License-Identifier: Apache-2.0

TRP3_NamePlatesUtil = {};

TRP3_NamePlatesUtil.OOC_ICON = "|TInterface\\COMMON\\Indicator-Red:15:15|t";

function TRP3_NamePlatesUtil.GenerateCroppedNameText(name, shortTitle)
	local maximumLength = TRP3_NamePlatesSettings.MaximumNameLength;
	local omitTitleFirst = TRP3_NamePlatesSettings.CropTitleFirst;
	return TRP3_NameUtil.CropNameWithTitle(name, shortTitle, maximumLength, omitTitleFirst);
end

function TRP3_NamePlatesUtil.GenerateCroppedTitleText(fullTitle)
	fullTitle = string.gsub(fullTitle, "%s+", " ");
	fullTitle = TRP3_API.utils.str.crop(fullTitle, TRP3_NamePlatesSettings.MaximumTitleLength);
	return fullTitle;
end

function TRP3_NamePlatesUtil.GenerateCroppedGuildName(guildName)
	return TRP3_API.utils.str.crop(guildName, TRP3_NamePlatesSettings.MaximumGuildNameLength);
end

function TRP3_NamePlatesUtil.GetPreferredIconSize()
	local size = TRP3_NamePlatesSettings.IconSize;
	return size, size;
end

function TRP3_NamePlatesUtil.PrependRoleplayStatusToText(text, roleplayStatus)
	if roleplayStatus ~= AddOn_TotalRP3.Enums.ROLEPLAY_STATUS.OUT_OF_CHARACTER then
		return text;
	end

	local preferredStyle = TRP3_NamePlatesSettings.PreferredOOCIndicator;

	if preferredStyle == TRP3_OOCIndicatorStyle.Icon then
		return string.join(" ", TRP3_NamePlatesUtil.OOC_ICON, text);
	else
		return string.format("|cffff0000[%1$s]|r %2$s", TRP3_API.loc.CM_OOC, text);
	end
end

function TRP3_NamePlatesUtil.PrependRoleplayStatusToFontString(fontstring, roleplayStatus)
	if roleplayStatus ~= AddOn_TotalRP3.Enums.ROLEPLAY_STATUS.OUT_OF_CHARACTER then
		return;
	end

	local preferredStyle = TRP3_NamePlatesSettings.PreferredOOCIndicator;

	if preferredStyle == TRP3_OOCIndicatorStyle.Icon then
		fontstring:SetFormattedText("%s %s", TRP3_NamePlatesUtil.OOC_ICON, fontstring:GetText());
	else
		fontstring:SetFormattedText("|cffff0000[%1$s]|r %2$s", TRP3_API.loc.CM_OOC, fontstring:GetText());
	end
end

function TRP3_NamePlatesUtil.GetUnitCharacterID(unitToken)
	local unitType = TRP3_API.ui.misc.getTargetType(unitToken);
	local characterID;

	if unitType == AddOn_TotalRP3.Enums.UNIT_TYPE.CHARACTER then
		characterID = TRP3_API.utils.str.getUnitID(unitToken);
	elseif unitType == AddOn_TotalRP3.Enums.UNIT_TYPE.PET or unitType == AddOn_TotalRP3.Enums.UNIT_TYPE.BATTLE_PET then
		characterID = TRP3_API.ui.misc.getCompanionFullID(unitToken, unitType);
	end

	if characterID and string.startswith(characterID, UNKNOWNOBJECT) then
		-- The player that owns this profile isn't yet known to the client.
		characterID = nil;
	end

	return characterID;
end

function TRP3_NamePlatesUtil.IsNameOnlyModeEnabled()
	return TRP3_CVarCache:GetCVarBool(TRP3_CVarConstants.NamePlateShowOnlyNameForFriendlyPlayerUnits);
end

function TRP3_NamePlatesUtil.SetNameOnlyModeEnabled(enabled)
	local value = enabled and "1" or "0";
	C_CVar.SetCVar(TRP3_CVarConstants.NamePlateShowOnlyNameForFriendlyPlayerUnits, value);
end

function TRP3_NamePlatesUtil.GetMSPNamePlateAddOn()
	return msp_RPNameplatesAddOn;
end

function TRP3_NamePlatesUtil.HasMSPNamePlateAddOn()
	return msp_RPNameplatesAddOn ~= nil;
end

function TRP3_NamePlatesUtil.GetNameplateUnit(nameplate)
	return nameplate.namePlateUnitToken or nameplate.unitToken;
end

function TRP3_NamePlatesUtil.IsFullTitleEnabled()
	local subTextMode = TRP3_NamePlatesSettings.CustomizeSubText;
	return subTextMode == TRP3_NamePlateSubTextDisplayMode.FullTitle or subTextMode == TRP3_NamePlateSubTextDisplayMode.FullTitleAndGuildName;
end

function TRP3_NamePlatesUtil.IsGuildNameEnabled()
	local subTextMode = TRP3_NamePlatesSettings.CustomizeSubText;
	return subTextMode == TRP3_NamePlateSubTextDisplayMode.GuildName or subTextMode == TRP3_NamePlateSubTextDisplayMode.FullTitleAndGuildName;
end

function TRP3_NamePlatesUtil.IsSubtextDisabled()
	local subTextMode = TRP3_NamePlatesSettings.CustomizeSubText;
	return subTextMode == TRP3_NamePlateSubTextDisplayMode.Nothing;
end
