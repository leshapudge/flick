import axios, { type AxiosInstance } from "axios";
import type {
  TMDBCastMember,
  TMDBMovie,
  TMDBMovieDetails,
  TMDBVideo,
  TMDBWatchProvider,
} from "@/types/movie";

const API_KEY = process.env.EXPO_PUBLIC_TMDB_API_KEY;
const BASE_URL = "https://api.themoviedb.org/3";

interface TMDBResponse<T> {
  page: number;
  results: T[];
  total_pages: number;
  total_results: number;
}

interface MovieListParams {
  page?: number;
  language?: string;
}

class TMDBService {
  private client: AxiosInstance;

  constructor() {
    this.client = axios.create({
      baseURL: BASE_URL,
      params: {
        api_key: API_KEY,
        language: "en-US",
      },
      timeout: 15000,
    });
  }

  private ensureKey(): void {
    if (!API_KEY) {
      console.warn(
        "EXPO_PUBLIC_TMDB_API_KEY is missing. Add it to your .env file."
      );
    }
  }

  async getPopularMovies(params: MovieListParams = {}): Promise<TMDBMovie[]> {
    this.ensureKey();
    const { data } = await this.client.get<TMDBResponse<TMDBMovie>>(
      "/movie/popular",
      { params: { page: params.page ?? 1 } }
    );
    return data.results;
  }

  async getTrendingMovies(
    timeWindow: "day" | "week" = "week",
    page = 1
  ): Promise<TMDBMovie[]> {
    this.ensureKey();
    const { data } = await this.client.get<TMDBResponse<TMDBMovie>>(
      `/trending/movie/${timeWindow}`,
      { params: { page } }
    );
    return data.results;
  }

  async discoverMovies(page = 1, genreIds?: number[]): Promise<TMDBMovie[]> {
    this.ensureKey();
    const { data } = await this.client.get<TMDBResponse<TMDBMovie>>(
      "/discover/movie",
      {
        params: {
          page,
          sort_by: "popularity.desc",
          ...(genreIds?.length ? { with_genres: genreIds.join(",") } : {}),
        },
      }
    );
    return data.results;
  }

  async getMovieDetails(movieId: number): Promise<TMDBMovieDetails> {
    this.ensureKey();
    const { data } = await this.client.get<TMDBMovieDetails>(
      `/movie/${movieId}`
    );
    return data;
  }

  async getMovieRecommendations(movieId: number): Promise<TMDBMovie[]> {
    this.ensureKey();
    const { data } = await this.client.get<TMDBResponse<TMDBMovie>>(
      `/movie/${movieId}/recommendations`
    );
    return data.results;
  }

  async getSimilarMovies(movieId: number): Promise<TMDBMovie[]> {
    this.ensureKey();
    const { data } = await this.client.get<TMDBResponse<TMDBMovie>>(
      `/movie/${movieId}/similar`
    );
    return data.results;
  }

  async getMovieVideos(movieId: number): Promise<TMDBVideo[]> {
    this.ensureKey();
    const { data } = await this.client.get<{ results: TMDBVideo[] }>(
      `/movie/${movieId}/videos`
    );
    return data.results.filter(
      (v) => v.site === "YouTube" && v.type === "Trailer"
    );
  }

  async getMovieCredits(movieId: number): Promise<TMDBCastMember[]> {
    this.ensureKey();
    const { data } = await this.client.get<{ cast: TMDBCastMember[] }>(
      `/movie/${movieId}/credits`
    );
    return data.cast.slice(0, 12);
  }

  async getWatchProviders(
    movieId: number
  ): Promise<TMDBWatchProvider[]> {
    this.ensureKey();
    const { data } = await this.client.get<{
      results: Record<
        string,
        { flatrate?: TMDBWatchProvider[]; rent?: TMDBWatchProvider[] }
      >;
    }>(`/movie/${movieId}/watch/providers`);
    const us = data.results.US ?? data.results.GB ?? Object.values(data.results)[0];
    if (!us) return [];
    return [...(us.flatrate ?? []), ...(us.rent ?? [])].slice(0, 6);
  }

  async searchMovies(query: string, page = 1): Promise<TMDBMovie[]> {
    this.ensureKey();
    const { data } = await this.client.get<TMDBResponse<TMDBMovie>>(
      "/search/movie",
      { params: { query, page } }
    );
    return data.results;
  }
}

export const tmdb = new TMDBService();
