import { useCallback, useEffect, useState } from "react";
import type {
  TMDBCastMember,
  TMDBMovie,
  TMDBMovieDetails,
  TMDBVideo,
  TMDBWatchProvider,
} from "@/types/movie";
import { tmdb } from "@/services/tmdb";

export function useMovieDetails(movieId: number) {
  const [details, setDetails] = useState<TMDBMovieDetails | null>(null);
  const [cast, setCast] = useState<TMDBCastMember[]>([]);
  const [videos, setVideos] = useState<TMDBVideo[]>([]);
  const [similar, setSimilar] = useState<TMDBMovie[]>([]);
  const [providers, setProviders] = useState<TMDBWatchProvider[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    setIsLoading(true);
    setError(null);
    try {
      const [movieDetails, credits, movieVideos, similarMovies, watchProviders] =
        await Promise.all([
          tmdb.getMovieDetails(movieId),
          tmdb.getMovieCredits(movieId),
          tmdb.getMovieVideos(movieId),
          tmdb.getSimilarMovies(movieId),
          tmdb.getWatchProviders(movieId),
        ]);
      setDetails(movieDetails);
      setCast(credits);
      setVideos(movieVideos);
      setSimilar(similarMovies.slice(0, 10));
      setProviders(watchProviders);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Failed to load details");
    } finally {
      setIsLoading(false);
    }
  }, [movieId]);

  useEffect(() => {
    void load();
  }, [load]);

  const trailer = videos.find((v) => v.type === "Trailer") ?? videos[0];

  return {
    details,
    cast,
    trailer,
    similar,
    providers,
    isLoading,
    error,
    reload: load,
  };
}
