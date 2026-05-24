import {
  ACTION_WEIGHTS,
  GENRE_MATCH_WEIGHT,
  POPULARITY_BLEND_WEIGHT,
  TRENDING_BLEND_WEIGHT,
} from "@/constants/recommendation";
import { GENRE_KEY_MAP } from "@/constants/genres";
import type {
  GenrePreferences,
  Movie,
  SwipeAction,
  TMDBMovie,
} from "@/types/movie";

export function genreIdsToKeys(genreIds: number[]): string[] {
  return genreIds
    .map((id) => GENRE_KEY_MAP[id])
    .filter((key): key is string => Boolean(key));
}

export function updatePreferences(
  preferences: GenrePreferences,
  genreIds: number[],
  action: SwipeAction
): GenrePreferences {
  const delta = ACTION_WEIGHTS[action];
  const keys = genreIdsToKeys(genreIds);
  const next = { ...preferences };

  for (const key of keys) {
    next[key] = (next[key] ?? 0) + delta;
  }

  return next;
}

export function scoreMovie(
  movie: TMDBMovie,
  preferences: GenrePreferences,
  trendingIds: Set<number> = new Set()
): number {
  const keys = genreIdsToKeys(movie.genre_ids);
  let genreScore = 0;

  for (const key of keys) {
    genreScore += (preferences[key] ?? 0) * GENRE_MATCH_WEIGHT;
  }

  if (keys.length > 0) {
    genreScore /= keys.length;
  }

  const popularityBoost = Math.min(movie.popularity / 100, 5) * POPULARITY_BLEND_WEIGHT;
  const trendingBoost = trendingIds.has(movie.id) ? TRENDING_BLEND_WEIGHT * 10 : 0;

  return genreScore + popularityBoost + trendingBoost;
}

export function rankMovies(
  movies: TMDBMovie[],
  preferences: GenrePreferences,
  seenIds: Set<number>,
  trendingIds: Set<number> = new Set()
): Movie[] {
  return movies
    .filter((m) => !seenIds.has(m.id))
    .map((movie) => ({
      ...movie,
      recommendationScore: scoreMovie(movie, preferences, trendingIds),
    }))
    .sort((a, b) => (b.recommendationScore ?? 0) - (a.recommendationScore ?? 0));
}

export function getTopGenres(
  preferences: GenrePreferences,
  limit = 5
): { key: string; score: number }[] {
  return Object.entries(preferences)
    .sort(([, a], [, b]) => b - a)
    .slice(0, limit)
    .map(([key, score]) => ({ key, score }));
}
