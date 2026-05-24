export interface TMDBMovie {
  id: number;
  title: string;
  original_title: string;
  overview: string;
  poster_path: string | null;
  backdrop_path: string | null;
  release_date: string;
  vote_average: number;
  vote_count: number;
  genre_ids: number[];
  popularity: number;
  adult: boolean;
  original_language: string;
}

export interface TMDBGenre {
  id: number;
  name: string;
}

export interface TMDBMovieDetails extends TMDBMovie {
  runtime: number | null;
  genres: TMDBGenre[];
  tagline?: string;
  status: string;
  budget: number;
  revenue: number;
  homepage: string | null;
  production_companies: { id: number; name: string; logo_path: string | null }[];
}

export interface TMDBCastMember {
  id: number;
  name: string;
  character: string;
  profile_path: string | null;
  order: number;
}

export interface TMDBVideo {
  id: string;
  key: string;
  name: string;
  site: string;
  type: string;
  official: boolean;
}

export interface TMDBWatchProvider {
  provider_id: number;
  provider_name: string;
  logo_path: string;
}

export interface Movie extends TMDBMovie {
  genres?: TMDBGenre[];
  recommendationScore?: number;
}

export type SwipeAction = "dislike" | "interested" | "watched" | "favorite";

export interface SwipeRecord {
  movieId: number;
  action: SwipeAction;
  timestamp: number;
}

export type GenrePreferences = Record<string, number>;
