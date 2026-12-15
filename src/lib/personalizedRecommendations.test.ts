import { describe, expect, it } from 'vitest';
import {
  buildPersonalizedRecommendations,
  type RecEpisodeInput,
  type RecHostInput,
  type RecUserSignals,
} from './personalizedRecommendations';

const baseSignals = (overrides: Partial<RecUserSignals> = {}): RecUserSignals => ({
  userLevel: 4,
  interests: [],
  completedEpisodeIds: new Set<string>(),
  inProgressEpisodeIds: new Set<string>(),
  bookmarkedEpisodeIds: new Set<string>(),
  bookmarkedCategoryNames: new Set<string>(),
  lowReviewEpisodeIds: new Set<string>(),
  dismissedEpisodeIds: new Set<string>(),
  dismissedHostIds: new Set<string>(),
  completedCategoryCounts: new Map<string, number>(),
  completedHostKeys: new Map<string, number>(),
  favoritePodcastIds: new Set<string>(),
  favoriteCategoryNames: new Set<string>(),
  followedHostIds: new Set<string>(),
  favoriteHostKeys: new Set<string>(),
  activePaths: [],
  availableMinutes: 'all',
  ...overrides,
});

const makeEp = (overrides: Partial<RecEpisodeInput> = {}): RecEpisodeInput => ({
  id: 'ep-1',
  podcastId: 'pod-1',
  title: 'حلقة فن التواصل',
  audioUrl: 'https://example.com/a.mp3',
  durationSeconds: 14 * 60,
  podcastTitle: 'بودكاست التواصل',
  categoryId: 'cat-1',
  categoryName: 'العلاقات والأسرة',
  podcastType: 'communication',
  audienceLevel: 'intermediate',
  hostId: 'host-1',
  hostName: 'أحمد العربي',
  ...overrides,
});

const makeHost = (overrides: Partial<RecHostInput> = {}): RecHostInput => ({
  id: 'host-1',
  nameAr: 'أحمد العربي',
  slug: 'ahmed-arabi',
  categoryId: 'cat-1',
  categoryName: 'العلاقات والأسرة',
  podcastCategories: ['العلاقات والأسرة'],
  episodesCount: 12,
  totalPlays: 500,
  ...overrides,
});

describe('personalizedRecommendations', () => {
  it('excludes already completed episodes and explains interest + learning path stage', () => {
    const completedEp = makeEp({ id: 'ep-done', title: 'حلقة مكتملة' });
    const targetEp = makeEp({ id: 'ep-target', title: 'مهارات الإنصات الفعّال', podcastId: 'pod-2' });

    const signals = baseSignals({
      interests: ['relationships'],
      completedEpisodeIds: new Set(['ep-done']),
      activePaths: [
        {
          pathId: 'path-comm',
          pathTitle: 'فن التواصل',
          categoryName: 'العلاقات والأسرة',
          stageNumber: 2,
          nextEpisodeIds: new Set(['ep-target']),
        },
      ],
    });

    const result = buildPersonalizedRecommendations(
      [completedEp, targetEp],
      [makeHost()],
      signals,
    );

    expect(result.episodes).toHaveLength(1);
    expect(result.episodes[0].episode.id).toBe('ep-target');
    expect(result.episodes[0].reasonText).toContain('تبني مساراً في [التطبيق العملي]');
    expect(result.episodes[0].reasonText).toContain('مهتم بـ[');
    expect(result.hosts[0].reasonText).toContain('مقترح لأنك');
  });

  it('filters episodes by available listening time', () => {
    const shortEp = makeEp({ id: 'ep-short', durationSeconds: 12 * 60, podcastId: 'pod-1' });
    const longEp = makeEp({ id: 'ep-long', durationSeconds: 45 * 60, podcastId: 'pod-2' });

    const signals = baseSignals({
      interests: ['relationships'],
      availableMinutes: 15,
    });

    const result = buildPersonalizedRecommendations([shortEp, longEp], [], signals);

    expect(result.episodes.map((r) => r.episode.id)).toEqual(['ep-short']);
    expect(result.episodes[0].reasonText).toContain('تناسب وقتك المتاح (12 دقيقة)');
  });

  it('uses followed hosts, favorite categories, and completed episode affinity', () => {
    const favEp = makeEp({
      id: 'ep-fav',
      podcastId: 'pod-fav',
      categoryName: 'الصحة النفسية',
      podcastType: 'psychology',
      hostId: 'host-fav',
      hostName: 'د. سارة',
    });
    const otherEp = makeEp({
      id: 'ep-other',
      podcastId: 'pod-other',
      categoryName: 'التاريخ',
      podcastType: 'history',
      hostId: 'host-other',
      hostName: 'مقدم آخر',
    });

    const signals = baseSignals({
      followedHostIds: new Set(['host-fav']),
      favoriteCategoryNames: new Set(['الصحة النفسية']),
      completedCategoryCounts: new Map([['الصحة النفسية', 3]]),
    });

    const result = buildPersonalizedRecommendations(
      [otherEp, favEp],
      [makeHost({ id: 'host-fav', nameAr: 'د. سارة', categoryName: 'الصحة النفسية', podcastCategories: ['الصحة النفسية'] })],
      signals,
    );

    expect(result.episodes.map((e) => e.episode.id)).toEqual(['ep-fav']);
    expect(result.episodes[0].reasonText).toContain('تتابع [د. سارة]');
    expect(result.hosts[0].host.id).toBe('host-fav');
  });

  it('explains bookmark and review reasons and excludes dismissed episodes', () => {
    const target = makeEp({ id: 'ep-review', title: 'فكرة تحتاج مراجعة' });
    const dismissed = makeEp({ id: 'ep-dismissed', title: 'حلقة غير مهتم بها' });
    const signals = baseSignals({
      lowReviewEpisodeIds: new Set(['ep-review']),
      dismissedEpisodeIds: new Set(['ep-dismissed']),
      interests: ['relationships'],
    });

    const result = buildPersonalizedRecommendations([target, dismissed], [], signals);

    expect(result.episodes.map((item) => item.episode.id)).toEqual(['ep-review']);
    expect(result.episodes[0].reasonText).toContain('تحتاج مراجعة');
  });

  it('caps recommendations to at most 2 episodes per podcast for variety', () => {
    const episodes = [1, 2, 3, 4].map((n) =>
      makeEp({ id: `ep-${n}`, podcastId: 'same-podcast', title: `حلقة ${n}` }),
    );
    const signals = baseSignals({ interests: ['relationships'] });

    const result = buildPersonalizedRecommendations(episodes, [], signals, { episodeLimit: 6 });

    expect(result.episodes).toHaveLength(2);
  });
});
