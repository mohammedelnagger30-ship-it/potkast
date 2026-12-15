import { describe, expect, it } from 'vitest';
import type { PlayableVideo } from '@/context/VideoPlayerContext';
import { buildRandomReelsFeed } from '@/lib/reelsFeed';

function video(id: string, topic: string): PlayableVideo {
  return {
    id,
    title: id,
    channelName: `channel-${id}`,
    channelSlug: `channel-${id}`,
    channelUrl: '',
    topic,
  };
}

describe('buildRandomReelsFeed', () => {
  it('shuffles lanes while preserving every unique reel', () => {
    let seed = 17;
    const random = () => {
      seed = (seed * 48271) % 2147483647;
      return (seed - 1) / 2147483646;
    };
    const lanes = [
      [video('a', 'faith'), video('b', 'faith')],
      [video('c', 'self'), video('d', 'science')],
      [video('e', 'culture')],
    ];

    const feed = buildRandomReelsFeed(lanes, random);

    expect(feed).toHaveLength(5);
    expect(new Set(feed.map((item) => item.id)).size).toBe(5);
  });

  it('returns a different varied order for a second random build', () => {
    const lanes = [
      [video('a', 'faith'), video('b', 'faith'), video('c', 'faith')],
      [video('d', 'self'), video('e', 'self'), video('f', 'self')],
      [video('g', 'science'), video('h', 'science'), video('i', 'science')],
    ];
    const pseudoRandom = (seed: number) => {
      let value = seed;
      return () => {
        value = (value * 48271) % 2147483647;
        return (value - 1) / 2147483646;
      };
    };

    const first = buildRandomReelsFeed(lanes, pseudoRandom(11));
    const second = buildRandomReelsFeed(lanes, pseudoRandom(29));

    expect(first.map((item) => item.id)).not.toEqual(second.map((item) => item.id));
  });
});
