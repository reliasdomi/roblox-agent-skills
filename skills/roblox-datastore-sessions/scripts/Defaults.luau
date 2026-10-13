-- Example schema; replace with game-specific defaults and an explicit migration.
local Contract = {}
Contract.STORE = "ExampleProfiles_v1"
Contract.DEFAULT_PROFILE = {
    v = 1, coins = 0, tokens = 0, rebirths = 0, actions = 0,
    bestScore = 0, totalCoins = 0, tool = "basic", inventory = { basic = true },
    tutorialStep = 0, sessions = 0, lastSeen = 0, boostUntil = 0,
    funnel = {}, receipts = {},
}
return Contract
