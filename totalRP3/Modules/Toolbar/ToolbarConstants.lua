-- Copyright The Total RP 3 Authors
-- SPDX-License-Identifier: Apache-2.0

TRP3_ToolbarConfigKeys = {
	AnchorOffsetX = "CONFIG_TOOLBAR_POS_X",
	AnchorOffsetY = "CONFIG_TOOLBAR_POS_Y",
	AnchorPoint = "CONFIG_TOOLBAR_POS_A",
	ButtonExtent = "toolbar_icon_size",
	ButtonStride = "toolbar_max_per_line",
	HideTitle = "toolbar_hide_title",
	Visibility = "toolbar_visibility",
};

TRP3_ToolbarVisibilityOption = {
	AlwaysShow = 1,
	OnlyShowInCharacter = 2,
	AlwaysHidden = 3,
	OnlyShowOutOfCombat = 4,
};

TRP3_ToolbarConstants = {
	-- Additional internal padding added to each button to accomodate borders.
	ButtonExtraExtent = 8,
};
