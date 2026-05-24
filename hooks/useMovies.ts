import { useCallback, useEffect } from "react";
import { useMovieStore } from "@/store/movieStore";

export function useMovies() {
  const feed = useMovieStore((s) => s.feed);
  const isLoading = useMovieStore((s) => s.isLoading);
  const isRefreshing = useMovieStore((s) => s.isRefreshing);
  const error = useMovieStore((s) => s.error);
  const loadFeed = useMovieStore((s) => s.loadFeed);
  const loadMore = useMovieStore((s) => s.loadMore);
  const swipe = useMovieStore((s) => s.swipe);

  useEffect(() => {
    if (feed.length === 0 && !isLoading) {
      void loadFeed(true);
    }
  }, []);

  const refresh = useCallback(() => loadFeed(true), [loadFeed]);

  return {
    feed,
    isLoading,
    isRefreshing,
    error,
    refresh,
    loadMore,
    swipe,
  };
}
