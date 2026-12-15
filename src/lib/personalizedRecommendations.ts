import { normalizeLearningStage, type LearningStageNumber } from '@/lib/learningStages';
import { normalizePodcastLevel, type PodcastLevel } from '@/lib/podcastLevels';
import { interestLabels } from '@/lib/interests';
import { interestToCategoryMap, type Episode, type Podcast } from '@/types/podcast';

export type ListeningTimeFilter = 'all' | 10 | 15 | 30 | 45;

export interface RecEpisodeInput {
  id: string;
  podcastId: string;
  title: string;
  audioUrl: string;
  durationSeconds: number;
  publishedAt?: string;
  playsCount?: number;
  imageUrl?: string | null;
  podcastTitle: string;
  podcastCoverUrl?: string | null;
  categoryId: string | null;
  categoryName: string | null;
  podcastType?: string | null;
  audienceLevel?: string | null;
  hostId: string | null;
  hostName: string | null;
  hostSlug?: string | null;
  hostPhotoUrl?: string | null;
  rawEpisode?: Episode;
  rawPodcast?: Podcast;
}

export interface RecHostInput {
  id: string;
  nameAr: string;
  slug: string;
  titleAr?: string;
  specialtyAr?: string;
  photoUrl?: string;
  isVerified?: boolean;
  categoryId: string | null;
  categoryName: string | null;
  podcastCategories: string[];
  episodesCount: number;
  totalPlays: number;
}

export interface RecLearningPathInput {
  pathId: string;
  pathTitle: string;
  categoryName: string | null;
  stageNumber: LearningStageNumber;
  nextEpisodeIds: Set<string>;
}

export interface RecUserSignals {
  userLevel: number;
  interests: string[];
  completedEpisodeIds: Set<string>;
  inProgressEpisodeIds: Set<string>;
  bookmarkedEpisodeIds: Set<string>;
  bookmarkedCategoryNames: Set<string>;
  lowReviewEpisodeIds: Set<string>;
  dismissedEpisodeIds: Set<string>;
  dismissedHostIds: Set<string>;
  completedCategoryCounts: Map<string, number>;
  completedHostKeys: Map<string, number>;
  favoritePodcastIds: Set<string>;
  favoriteCategoryNames: Set<string>;
  followedHostIds: Set<string>;
  favoriteHostKeys: Set<string>;
  activePaths: RecLearningPathInput[];
  availableMinutes: ListeningTimeFilter;
}

export interface RecommendedEpisode {
  episode: RecEpisodeInput;
  durationMinutes: number;
  score: number;
  reasonText: string;
  tags: string[];
}

export interface RecommendedHost {
  host: RecHostInput;
  score: number;
  reasonText: string;
  tags: string[];
}

export interface PersonalizedRecommendationsResult {
  episodes: RecommendedEpisode[];
  hosts: RecommendedHost[];
}

const STAGE_PHRASE: Record<LearningStageNumber, string> = {
  1: 'التأسيس',
  2: 'التطبيق العملي',
  3: 'الإتقان',
};

const TYPE_TO_INTEREST: Record<string, string> = {
  religious: 'spiritual',
  scientific: 'science',
  cultural: 'culture',
  health: 'health',
  professional: 'career',
  leadership: 'leadership',
  communication: 'relationships',
  relationships: 'relationships',
  psychology: 'mental',
  technology: 'technology',
  sports: 'sports',
  comedy: 'comedy',
  history: 'history',
  philosophy: 'philosophy',
  kids: 'kids',
  news: 'news',
  travel: 'travel',
};

function targetPodcastLevel(userLevel: number): PodcastLevel {
  if (userLevel <= 3) return 'beginner';
  if (userLevel <= 8) return 'intermediate';
  return 'expert';
}

export function normalizeHostKey(nameOrId: string | null | undefined): string {
  return String(nameOrId || '').trim().toLocaleLowerCase('ar');
}

function matchingInterestLabel(
  interests: string[],
  categoryName: string | null,
  podcastType?: string | null,
): string | null {
  for (const key of interests) {
    const mappedCategory = interestToCategoryMap[key];
    if (categoryName && mappedCategory === categoryName) {
      return interestLabels[key] || mappedCategory;
    }
    if (podcastType && TYPE_TO_INTEREST[podcastType] === key) {
      return interestLabels[key] || mappedCategory || key;
    }
    if (key === 'relationships' && categoryName?.includes('التواصل')) {
      return 'التواصل';
    }
  }
  return null;
}

function formatEpisodeReason(clauses: string[]): string {
  if (clauses.length === 0) return 'تم ترشيحها بناءً على نشاطك واهتماماتك في صدى';
  if (clauses.length === 1) return `تم ترشيحها لأنك ${clauses[0]}`;
  return `تم ترشيحها لأنك ${clauses[0]} و${clauses[1]}`;
}

function formatHostReason(clauses: string[]): string {
  if (clauses.length === 0) return 'مقترح بناءً على اهتماماتك وتقدّمك في صدى';
  if (clauses.length === 1) return `مقترح لأنك ${clauses[0]}`;
  return `مقترح لأنك ${clauses[0]} و${clauses[1]}`;
}

export function recommendEpisodes(
  episodes: RecEpisodeInput[],
  signals: RecUserSignals,
  limit = 8,
): RecommendedEpisode[] {
  const scored: RecommendedEpisode[] = [];

  for (const ep of episodes) {
    if (!ep.audioUrl) continue;
    if (signals.dismissedEpisodeIds.has(ep.id)) continue;
    // Never recommend episodes the user already completed.
    if (signals.completedEpisodeIds.has(ep.id)) continue;

    const durationMinutes = ep.durationSeconds > 0
      ? Math.max(1, Math.round(ep.durationSeconds / 60))
      : 0;

    // Respect available listening time filter when duration is known.
    if (signals.availableMinutes !== 'all' && durationMinutes > 0) {
      if (durationMinutes > signals.availableMinutes + 2) continue;
    }

    let score = 0;
    const reasonCandidates: Array<{ priority: number; clause: string; tag: string }> = [];

    // 1. User interests
    const interestLabel = matchingInterestLabel(signals.interests, ep.categoryName, ep.podcastType);
    if (interestLabel) {
      score += 32;
      reasonCandidates.push({
        priority: 95,
        clause: `مهتم بـ[${interestLabel}]`,
        tag: interestLabel,
      });
    }

    // 2. Learning path progress (direct step or active stage/category)
    let matchedPath = signals.activePaths.find((p) => p.nextEpisodeIds.has(ep.id));
    if (matchedPath) {
      score += 48;
      const stagePhrase = STAGE_PHRASE[normalizeLearningStage(matchedPath.stageNumber)];
      reasonCandidates.push({
        priority: 100,
        clause: `تبني مساراً في [${stagePhrase}]`,
        tag: `مسار: ${stagePhrase}`,
      });
    } else if (ep.categoryName) {
      matchedPath = signals.activePaths.find(
        (p) => p.categoryName && p.categoryName === ep.categoryName,
      );
      if (matchedPath) {
        score += 30;
        const stagePhrase = STAGE_PHRASE[normalizeLearningStage(matchedPath.stageNumber)];
        reasonCandidates.push({
          priority: 90,
          clause: `تبني مساراً في [${stagePhrase}]`,
          tag: `مسار: ${stagePhrase}`,
        });
      }
    }

    // 3. Followed or favorite host
    const hostIdMatched = Boolean(ep.hostId && signals.followedHostIds.has(ep.hostId));
    const hostFavMatched = Boolean(
      (ep.hostId && signals.favoriteHostKeys.has(ep.hostId))
      || (ep.hostName && signals.favoriteHostKeys.has(normalizeHostKey(ep.hostName))),
    );
    if (hostIdMatched && ep.hostName) {
      score += 35;
      reasonCandidates.push({
        priority: 88,
        clause: `تتابع [${ep.hostName}]`,
        tag: ep.hostName,
      });
    } else if (hostFavMatched && ep.hostName) {
      score += 26;
      reasonCandidates.push({
        priority: 82,
        clause: `تفضّل برامج [${ep.hostName}]`,
        tag: ep.hostName,
      });
    }

    // 4. Favorite podcast or favorite category
    if (signals.favoritePodcastIds.has(ep.podcastId)) {
      score += 24;
      reasonCandidates.push({
        priority: 80,
        clause: `تفضّل بودكاست [${ep.podcastTitle}]`,
        tag: 'بودكاست مفضل',
      });
    } else if (ep.categoryName && signals.favoriteCategoryNames.has(ep.categoryName)) {
      score += 22;
      reasonCandidates.push({
        priority: 75,
        clause: `تفضّل تصنيف [${ep.categoryName}]`,
        tag: ep.categoryName,
      });
    }

    // 5. Completed episodes history (category & host affinity)
    const completedCatCount = ep.categoryName
      ? signals.completedCategoryCounts.get(ep.categoryName) || 0
      : 0;
    if (completedCatCount > 0 && ep.categoryName) {
      score += Math.min(24, 12 + completedCatCount * 4);
      reasonCandidates.push({
        priority: 70,
        clause: `أكملت حلقات في [${ep.categoryName}]`,
        tag: 'من سجل استماعك',
      });
    }

    const hostCompletedCount =
      (ep.hostId ? signals.completedHostKeys.get(ep.hostId) || 0 : 0)
      || (ep.hostName ? signals.completedHostKeys.get(normalizeHostKey(ep.hostName)) || 0 : 0);
    if (hostCompletedCount > 0 && ep.hostName && !hostIdMatched) {
      score += Math.min(20, 10 + hostCompletedCount * 3);
      reasonCandidates.push({
        priority: 65,
        clause: `أكملت حلقات لـ[${ep.hostName}]`,
        tag: ep.hostName,
      });
    }

    // 6. Available listening time fit bonus
    if (signals.availableMinutes !== 'all' && durationMinutes > 0) {
      score += 20;
      reasonCandidates.push({
        priority: 60,
        clause: `تناسب وقتك المتاح (${durationMinutes} دقيقة)`,
        tag: `${durationMinutes} د`,
      });
    }

    // 7. Audience level match + slight in-progress preference
    if (normalizePodcastLevel(ep.audienceLevel) === targetPodcastLevel(signals.userLevel)) {
      score += 10;
    }
    if (signals.inProgressEpisodeIds.has(ep.id)) {
      score += 6;
    }

    if (signals.bookmarkedEpisodeIds.has(ep.id)) {
      score += 42;
      reasonCandidates.push({
        priority: 99,
        clause: `حفظت مقتطفًا أو علامة عن فكرة في [${ep.title}]`,
        tag: 'مقتطفاتك',
      });
    } else if (ep.categoryName && signals.bookmarkedCategoryNames.has(ep.categoryName)) {
      score += 30;
      reasonCandidates.push({
        priority: 96,
        clause: `حفظت مقتطفًا عن موضوع [${ep.categoryName}]`,
        tag: 'مقتطف متعلق',
      });
    }

    if (signals.lowReviewEpisodeIds.has(ep.id)) {
      score += 44;
      reasonCandidates.push({
        priority: 98,
        clause: `تحتاج مراجعة الفكرة التي اختبرتها في [${ep.title}]`,
        tag: 'تحتاج مراجعة',
      });
    } else if (ep.categoryName) {
      const sameCategoryReview = signals.lowReviewEpisodeIds.size > 0;
      if (sameCategoryReview) {
        score += 8;
      }
    }

    // Small popularity tie-breaker
    score += Math.min(8, Math.log10(Math.max(1, ep.playsCount || 1)) * 2);

    // Require at least one personal signal unless we have no strong matches
    if (reasonCandidates.length === 0) continue;

    reasonCandidates.sort((a, b) => b.priority - a.priority);
    const selectedClauses = reasonCandidates.slice(0, 2).map((item) => item.clause);
    const tags = Array.from(new Set(reasonCandidates.slice(0, 3).map((item) => item.tag)));

    scored.push({
      episode: ep,
      durationMinutes,
      score,
      reasonText: formatEpisodeReason(selectedClauses),
      tags,
    });
  }

  scored.sort((a, b) => b.score - a.score);

  // Enforce diversity: max 2 episodes per podcast in the result shelf
  const perPodcastCount = new Map<string, number>();
  const diverse: RecommendedEpisode[] = [];
  for (const item of scored) {
    const count = perPodcastCount.get(item.episode.podcastId) || 0;
    if (count >= 2) continue;
    perPodcastCount.set(item.episode.podcastId, count + 1);
    diverse.push(item);
    if (diverse.length >= limit) break;
  }

  return diverse;
}

export function recommendHosts(
  hosts: RecHostInput[],
  episodes: RecEpisodeInput[],
  signals: RecUserSignals,
  limit = 6,
): RecommendedHost[] {
  const episodesByHostId = new Map<string, RecEpisodeInput[]>();
  const episodesByHostName = new Map<string, RecEpisodeInput[]>();
  for (const ep of episodes) {
    if (ep.hostId) {
      const list = episodesByHostId.get(ep.hostId) || [];
      list.push(ep);
      episodesByHostId.set(ep.hostId, list);
    }
    if (ep.hostName) {
      const key = normalizeHostKey(ep.hostName);
      const list = episodesByHostName.get(key) || [];
      list.push(ep);
      episodesByHostName.set(key, list);
    }
  }

  const scored: RecommendedHost[] = [];

  for (const host of hosts) {
    if (signals.dismissedHostIds.has(host.id)) continue;
    if (host.episodesCount <= 0) continue;

    const hostCategories = Array.from(
      new Set([host.categoryName, ...host.podcastCategories].filter(Boolean) as string[]),
    );
    let score = 0;
    const reasonCandidates: Array<{ priority: number; clause: string; tag: string }> = [];

    // 1. User interests
    let matchedInterest: string | null = null;
    for (const cat of hostCategories) {
      matchedInterest = matchingInterestLabel(signals.interests, cat);
      if (matchedInterest) break;
    }
    if (matchedInterest) {
      score += 32;
      reasonCandidates.push({
        priority: 95,
        clause: `مهتم بـ[${matchedInterest}]`,
        tag: matchedInterest,
      });
    }

    // 2. Learning path category alignment
    const matchedPath = signals.activePaths.find(
      (p) => p.categoryName && hostCategories.includes(p.categoryName),
    );
    if (matchedPath) {
      score += 28;
      const stagePhrase = STAGE_PHRASE[normalizeLearningStage(matchedPath.stageNumber)];
      reasonCandidates.push({
        priority: 90,
        clause: `تبني مساراً في [${stagePhrase}]`,
        tag: `مسار: ${stagePhrase}`,
      });
    }

    // 3. Favorite categories
    const matchedFavCategory = hostCategories.find((cat) => signals.favoriteCategoryNames.has(cat));
    if (matchedFavCategory) {
      score += 22;
      reasonCandidates.push({
        priority: 82,
        clause: `تفضّل تصنيف [${matchedFavCategory}]`,
        tag: matchedFavCategory,
      });
    }

    // 4. Completed episodes with this host
    const completedCount =
      (signals.completedHostKeys.get(host.id) || 0)
      || (signals.completedHostKeys.get(normalizeHostKey(host.nameAr)) || 0);
    if (completedCount > 0) {
      score += Math.min(26, 14 + completedCount * 4);
      reasonCandidates.push({
        priority: 78,
        clause: `أكملت حلقات من برامجه`,
        tag: 'من سجل استماعك',
      });
    }

    // 5. Followed or favorited show by this host
    if (signals.followedHostIds.has(host.id)) {
      score += 18;
      reasonCandidates.push({
        priority: 72,
        clause: `تتابعه وتستمع لجديده`,
        tag: 'تتابعه',
      });
    } else if (
      signals.favoriteHostKeys.has(host.id)
      || signals.favoriteHostKeys.has(normalizeHostKey(host.nameAr))
    ) {
      score += 20;
      reasonCandidates.push({
        priority: 74,
        clause: `تفضّل أحد برامجه`,
        tag: 'مقدم مفضل',
      });
    }

    // 6. Available listening time compatibility
    if (signals.availableMinutes !== 'all') {
      const hostEps =
        episodesByHostId.get(host.id)
        || episodesByHostName.get(normalizeHostKey(host.nameAr))
        || [];
      const hasFittingUncompletedEp = hostEps.some((ep) => {
        if (signals.completedEpisodeIds.has(ep.id)) return false;
        if (ep.durationSeconds <= 0) return false;
        return Math.round(ep.durationSeconds / 60) <= (signals.availableMinutes as number) + 2;
      });
      if (hasFittingUncompletedEp) {
        score += 15;
        reasonCandidates.push({
          priority: 65,
          clause: `لديه حلقات تناسب وقتك (${signals.availableMinutes} د)`,
          tag: `≤ ${signals.availableMinutes} د`,
        });
      }
    }

    if (reasonCandidates.length === 0) continue;

    if (host.isVerified) score += 4;
    score += Math.min(6, Math.log10(Math.max(1, host.totalPlays || 1)));

    reasonCandidates.sort((a, b) => b.priority - a.priority);
    const selectedClauses = reasonCandidates.slice(0, 2).map((item) => item.clause);
    const tags = Array.from(new Set(reasonCandidates.slice(0, 3).map((item) => item.tag)));

    scored.push({
      host,
      score,
      reasonText: formatHostReason(selectedClauses),
      tags,
    });
  }

  scored.sort((a, b) => b.score - a.score || b.host.totalPlays - a.host.totalPlays);
  return scored.slice(0, limit);
}

export function buildPersonalizedRecommendations(
  episodes: RecEpisodeInput[],
  hosts: RecHostInput[],
  signals: RecUserSignals,
  opts?: { episodeLimit?: number; hostLimit?: number },
): PersonalizedRecommendationsResult {
  return {
    episodes: recommendEpisodes(episodes, signals, opts?.episodeLimit ?? 8),
    hosts: recommendHosts(hosts, episodes, signals, opts?.hostLimit ?? 6),
  };
}
