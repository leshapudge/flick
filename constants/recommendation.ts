import type { SwipeAction } from "@/types/movie";

export const ACTION_WEIGHTS: Record<SwipeAction, number> = {
  dislike: -3,
  interested: 2,
  watched: 1,
  favorite: 4,
};

export const TRENDING_BLEND_WEIGHT = 0.25;
export const POPULARITY_BLEND_WEIGHT = 0.15;
export const GENRE_MATCH_WEIGHT = 1.0;
