import { create } from "zustand";
import { persist, createJSONStorage } from "zustand/middleware";
import AsyncStorage from "@react-native-async-storage/async-storage";
import type {
  GenrePreferences,
  Movie,
  SwipeAction,
  SwipeRecord,
  TMDBMovie,
} from "@/types/movie";
import { tmdb } from "@/services/tmdb";
import { rankMovies, updatePreferences } from "@/utils/recommendation";
import { GENRE_KEY_MAP } from "@/constants/genres";

interface MovieState {
  feed: Movie[];
  favorites: TMDBMovie[];
  watched: number[];
  disliked: number[];
  interested: number[];
  swipeHistory: SwipeRecord[];
  genrePreferences: GenrePreferences;
  trendingIds: number[];
  currentPage: number;
  isLoading: boolean;
  isRefreshing: boolean;
  error: string | null;

  loadFeed: (refresh?: boolean) => Promise<void>;
  loadMore: () => Promise<void>;
  swipe: (movie: TMDBMovie, action: SwipeAction) => void;
  toggleFavorite: (movie: TMDBMovie) => void;
  isFavorite: (movieId: number) => boolean;
  seedOnboardingGenres: (genreIds: number[]) => void;
  getSeenIds: () => Set<number>;
}

export const useMovieStore = create<MovieState>()(
  persist(
    (set, get) => ({
      feed: [],
      favorites: [],
      watched: [],
      disliked: [],
      interested: [],
      swipeHistory: [],
      genrePreferences: {},
      trendingIds: [],
      currentPage: 1,
      isLoading: false,
      isRefreshing: false,
      error: null,

      getSeenIds: () => {
        const { watched, disliked, interested, favorites } = get();
        const ids = new Set<number>([
          ...watched,
          ...disliked,
          ...interested,
          ...favorites.map((f) => f.id),
        ]);
        return ids;
      },

      seedOnboardingGenres: (genreIds) => {
        const prefs: GenrePreferences = { ...get().genrePreferences };
        for (const id of genreIds) {
          const key = GENRE_KEY_MAP[id];
          if (key) prefs[key] = (prefs[key] ?? 0) + 5;
        }
        set({ genrePreferences: prefs });
      },

      loadFeed: async (refresh = false) => {
        const state = get();
        if (state.isLoading && !refresh) return;

        set({
          isLoading: !refresh,
          isRefreshing: refresh,
          error: null,
          ...(refresh ? { currentPage: 1 } : {}),
        });

        try {
          const page = refresh ? 1 : state.currentPage;
          const [popular, trending, discover] = await Promise.all([
            tmdb.getPopularMovies({ page }),
            page === 1 ? tmdb.getTrendingMovies("week") : Promise.resolve([]),
            tmdb.discoverMovies(page),
          ]);

          const trendingIds =
            page === 1 ? trending.map((m) => m.id) : state.trendingIds;
          const merged = [...popular, ...trending, ...discover];
          const uniqueMap = new Map<number, TMDBMovie>();
          for (const m of merged) {
            if (!uniqueMap.has(m.id)) uniqueMap.set(m.id, m);
          }

          const ranked = rankMovies(
            Array.from(uniqueMap.values()),
            get().genrePreferences,
            get().getSeenIds(),
            new Set(trendingIds)
          );

          set({
            feed: refresh ? ranked : [...state.feed, ...ranked],
            trendingIds,
            currentPage: page + 1,
          });
        } catch (e) {
          set({
            error: e instanceof Error ? e.message : "Failed to load movies",
          });
        } finally {
          set({ isLoading: false, isRefreshing: false });
        }
      },

      loadMore: async () => {
        await get().loadFeed(false);
      },

      swipe: (movie, action) => {
        const prefs = updatePreferences(
          get().genrePreferences,
          movie.genre_ids,
          action
        );

        const record: SwipeRecord = {
          movieId: movie.id,
          action,
          timestamp: Date.now(),
        };

        set((state) => {
          const removeFromFeed = state.feed.filter((m) => m.id !== movie.id);
          const updates: Partial<MovieState> = {
            feed: removeFromFeed,
            genrePreferences: prefs,
            swipeHistory: [...state.swipeHistory, record],
          };

          switch (action) {
            case "dislike":
              updates.disliked = [...state.disliked, movie.id];
              break;
            case "interested":
              updates.interested = [...state.interested, movie.id];
              break;
            case "watched":
              updates.watched = [...state.watched, movie.id];
              break;
            case "favorite":
              updates.favorites = state.favorites.some((f) => f.id === movie.id)
                ? state.favorites
                : [...state.favorites, movie];
              break;
          }

          return updates;
        });

        if (get().feed.length < 5) {
          void get().loadMore();
        }
      },

      toggleFavorite: (movie) => {
        set((state) => {
          const exists = state.favorites.some((f) => f.id === movie.id);
          if (exists) {
            return {
              favorites: state.favorites.filter((f) => f.id !== movie.id),
            };
          }
          const prefs = updatePreferences(
            state.genrePreferences,
            movie.genre_ids,
            "favorite"
          );
          return {
            favorites: [...state.favorites, movie],
            genrePreferences: prefs,
          };
        });
      },

      isFavorite: (movieId) => get().favorites.some((f) => f.id === movieId),
    }),
    {
      name: "flick-movies",
      storage: createJSONStorage(() => AsyncStorage),
      partialize: (state) => ({
        favorites: state.favorites,
        watched: state.watched,
        disliked: state.disliked,
        interested: state.interested,
        swipeHistory: state.swipeHistory,
        genrePreferences: state.genrePreferences,
      }),
    }
  )
);
