import * as admin from "firebase-admin";

admin.initializeApp();

// --- Pack Functions ---
export { openPack } from "./open-pack";

// --- Card Functions ---
export { upgradeCard } from "./upgrade-card";
export { sellCard } from "./sell-card";
export { createCard } from "./create-card";
export { reviewCard } from "./review-card";
export { fuseCards } from "./fuse-cards";
export { purchaseFrame, applyFrame } from "./card-frames";

// --- Economy Functions ---
export { claimDailyReward } from "./claim-daily-reward";
export { verifyPurchase } from "./verify-purchase";

// --- Marketplace Functions ---
export { listCard, buyCard, cancelListing } from "./marketplace";

// --- Social Functions ---
export { findMatch, resolveBattle } from "./battle";
export { createTradeOffer, respondToTrade, cancelTrade } from "./trading";
export { createGuild, joinGuild, leaveGuild, sendGuildMessage, kickMember } from "./guilds";
export { getLeaderboard, updateLeaderboard } from "./leaderboard";
export { joinEvent, claimEventReward, updateEventProgress } from "./events";

// --- Notifications ---
export {
  registerFcmToken,
  updateNotificationSettings,
  scheduleDailyReminder,
} from "./notifications";

// --- Progression Functions ---
export { checkAchievements, claimAchievementReward } from "./achievements";
export { claimBattlePassTier, purchaseBattlePass } from "./battle-pass";
export { applyReferral, generateUserReferralCode } from "./referrals";

// --- Admin Functions ---
export { banUser, unbanUser } from "./admin-actions";
export { recordDailyAnalytics, getAnalytics } from "./analytics";
