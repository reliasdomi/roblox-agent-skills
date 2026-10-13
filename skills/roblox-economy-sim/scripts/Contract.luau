-- Generic incremental example; all pacing constants are design choices.
local Contract = {}
Contract.DEFAULT_PROFILE = {
	v = 1,
	coins = 0,
	tokens = 0,
	rebirths = 0,
	actions = 0,
	bestScore = 0,
	totalCoins = 0,
	tool = "basic",
	inventory = { basic = true },
	tutorialStep = 0,
	sessions = 0,
	lastSeen = 0,
	boostUntil = 0,
	funnel = {},
	receipts = {},
}
Contract.Pass = {
	offline3x = "offline3x",
	autoAction = "autoAction",
	starterPack = "starterPack",
	coins2x = "coins2x",
	tokens2x = "tokens2x",
	premiumArea = "premiumArea",
}
Contract.Product = {
	boost15 = "boost15",
	boost60 = "boost60",
	skipRebirth = "skipRebirth",
}

Contract.Limits = { tapsPerAction = 12 }
return Contract
